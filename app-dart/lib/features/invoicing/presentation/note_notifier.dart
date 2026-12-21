import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/document_detail_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'note_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// El mensaje cuando el core devuelve una nota que no es la del QR (la `k`
/// ya estaba en uso por otra): no se da por emitida.
const noteQrIssuedMismatchMessage =
    'El core devolvió una nota distinta de la del código. Revisa tus '
    'documentos antes de intentarlo de nuevo.';

/// Lo que necesita el formulario de una nota sobre una factura.
class NoteFormData {
  /// Crea los datos.
  const NoteFormData({
    required this.invoice,
    required this.creditedCents,
    required this.certificateActive,
    required this.ownInvoice,
    this.deviceCertificateStatus,
    this.issuerVatCondition,
  });

  /// La factura que se ajusta.
  final FiscalDocument invoice;

  /// Lo que ya se acredito de ella con notas de credito vigentes.
  final int creditedCents;

  /// Si el certificado del servidor esta activo (el core no pide otro para
  /// las notas).
  final bool certificateActive;

  /// Si es una factura emitida por la cuenta activa: solo sobre esas se
  /// emiten notas.
  final bool ownInvoice;

  /// Estado del certificado del telefono; `null` es que la cuenta no tiene
  /// llave del telefono.
  final CertificateStatus? deviceCertificateStatus;

  /// Condicion ante el IVA que da hoy el padron (`condicionIva` del modulo):
  /// la nota toma la vigente al emitirla, no la de la factura. Para la
  /// leyenda del formal en la vista previa.
  final IssuerVatCondition? issuerVatCondition;

  /// Lo que todavia se puede acreditar: nunca negativo.
  int get availableCents {
    final left = invoice.totals.total - creditedCents;
    return left < 0 ? 0 : left;
  }
}

/// La nota de credito o de debito sobre una factura.
///
/// Carga la factura, las notas de credito ya emitidas (para el tope) y el
/// modulo (para saber si el certificado del servidor esta activo; de la
/// lectura compartida, ver `InvoicingModuleCache`). [issue]
/// firma y emite.
@Riverpod(retry: _noAutoRetry)
class NoteNotifier extends _$NoteNotifier {
  /// Una sola llave por notifier: un reintento tras una clave equivocada la
  /// reusa (el core solo repite documentos emitidos con exito) y una nota
  /// nueva, tras emitir, estrena otra. Se guarda con la huella de lo que se
  /// pidio (tipo, motivo e items): si la persona edita la nota, es otra
  /// solicitud y estrena otra llave; un reintento igual tras un fallo
  /// ambiguo la reusa.
  String? _idempotencyKey;
  String? _requestBody;

  /// Carga los datos de la factura [invoiceId].
  @override
  Future<NoteFormData> build(String invoiceId) async {
    final account = requireInvoicingAccount(ref);
    final repository = ref.watch(fiscalDocumentsRepositoryProvider);
    final (document, issued, module) = await (
      repository.document(invoiceId),
      repository.documents(
        direction: DocumentDirection.issued,
        type: FiscalDocumentType.creditNote,
      ),
      ref.watch(invoicingModuleCacheProvider).read(),
    ).wait;
    final invoice = _valueOrThrow(document);
    final notes = _valueOrThrow(issued);
    final status = _valueOrThrow(module);
    // El core solo necesita el certificado del servidor (y la llave del
    // telefono para firmar): el estado efectivo no manda.
    final certificate =
        status.serverCertificateStatus ?? status.certificateStatus;
    return NoteFormData(
      invoice: invoice,
      creditedCents: creditedCents(invoice, notes),
      certificateActive: certificate == CertificateStatus.active,
      ownInvoice:
          invoice.type == FiscalDocumentType.invoice &&
          rawRif(invoice.issuer.taxId) == account.taxId,
      deviceCertificateStatus: status.deviceCertificateStatus,
      issuerVatCondition: status.vatCondition,
    );
  }

  static T _valueOrThrow<T>(Result<T> result) => switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };

  /// Pide la biometria del sistema para firmar la nota. `null` si se
  /// confirmo; si no, el problema a mostrar. Con la llave del telefono no
  /// pide nada aqui: el dialogo del sistema sale al firmar.
  Future<String?> confirmBiometrics(NoteKind kind) =>
      confirmBiometricsBeforeSigning(
        ref,
        reason:
            'Confirma que eres tú para firmar la ${kind.title.toLowerCase()}',
      );

  /// Firma y emite la nota. Si el core exige la firma del telefono, [key] se
  /// ignora y se autoriza con la llave del telefono sobre el texto de la nota
  /// (`noteSigningIntent`, que incluye la llave de idempotencia); si no, con
  /// la clave [key], que no se guarda.
  ///
  /// [adjustmentType] es el tipo de ajuste de la nota de credito: va en el
  /// cuerpo y en el texto firmado. La de debito no lo lleva.
  ///
  /// Con [idempotencyKey] (la del QR de la web) se usa esa llave tal cual y
  /// no se maneja la propia. [pricesIncludeVat] solo es `true` al anular una
  /// factura con IVA incluido.
  ///
  /// Traduce lo que contesta el core: clave equivocada, firma bloqueada u
  /// otro fallo. Al emitir, refresca las listas de documentos.
  Future<SignResult> issue({
    required NoteKind kind,
    required String reason,
    required List<ContingencyItem> items,
    required String key,
    NoteAdjustmentType? adjustmentType,
    String? idempotencyKey,
    bool pricesIncludeVat = false,
  }) async {
    final invoiceId = this.invoiceId;
    final body = jsonEncode({
      'tipoAjuste': adjustmentType?.code,
      'motivo': reason,
      'items': [
        for (final item in items)
          [item.description, item.quantity, item.priceCents, item.vat.code],
      ],
    });
    final external = idempotencyKey != null;
    if (!external) {
      if (_requestBody != body) _idempotencyKey = null;
      _requestBody = body;
    }
    final usedKey = idempotencyKey ?? (_idempotencyKey ??= newIdempotencyKey());
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: noteSigningIntent(
        kind: kind,
        invoiceId: invoiceId,
        reason: reason,
        items: items,
        idempotencyKey: usedKey,
        adjustmentType: adjustmentType,
        pricesIncludeVat: pricesIncludeVat,
      ),
      reconfirmReason:
          'Confirma que eres tú para firmar la ${kind.title.toLowerCase()}',
      prompt: SigningKeyPrompt(
        title: 'Firmar la ${kind.title.toLowerCase()}',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(fiscalDocumentsRepositoryProvider)
        .issueNote(
          invoiceId: invoiceId,
          kind: kind,
          reason: reason,
          items: items,
          authorization: authorization,
          idempotencyKey: usedKey,
          adjustmentType: adjustmentType,
          pricesIncludeVat: pricesIncludeVat,
        );
    switch (result) {
      case Success(:final value):
        if (!external) {
          _idempotencyKey = null;
          _requestBody = null;
        }
        ref
          ..invalidate(invoicingHomeProvider)
          ..invalidate(documentDetailProvider(invoiceId));
        return SignDone(value);
      case Error(:final failure):
        onSigningFailure(ref, failure);
        final detail = signingErrorDetail(failure.cause);
        return switch (failure.code) {
          'PIN_INVALIDO' => SignWrongKey(
            message: failure.message,
            attemptsLeft: detail?.attemptsLeft,
          ),
          'PIN_BLOQUEADO' => SignLocked(
            message: failure.message,
            until: detail?.lockedUntil,
          ),
          _ => SignFailed(failure.message),
        };
    }
  }

  /// Firma y emite la nota del QR de la web ([data], ya cruzada con la
  /// factura en [review]) con la llave del telefono y la `k` del QR como
  /// `Idempotency-Key`: abrir el mismo QR dos veces devuelve la misma nota.
  ///
  /// Nunca usa la clave: el QR solo se firma con el telefono. Despues de
  /// emitir comprueba que lo emitido sea lo que se mostro (la factura, el
  /// tipo y el total); si no, avisa en vez de dar la nota por buena.
  Future<SignResult> issueFromQr({
    required NoteQrData data,
    required NoteQrItemsOk review,
  }) async {
    final result = await issue(
      kind: data.kind,
      reason: data.reason,
      items: review.items,
      key: '',
      adjustmentType: data.adjustmentType,
      idempotencyKey: data.key,
      pricesIncludeVat: review.pricesIncludeVat,
    );
    if (result is! SignDone) return result;
    final note = result.document;
    final expectedType = data.kind == NoteKind.credit
        ? FiscalDocumentType.creditNote
        : FiscalDocumentType.debitNote;
    if (note.reference?.id != data.invoiceId ||
        note.type != expectedType ||
        note.totals.total != data.totalCents) {
      return const SignFailed(noteQrIssuedMismatchMessage);
    }
    return result;
  }
}
