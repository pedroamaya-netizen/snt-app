import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/entities/document_detail.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

part 'document_detail_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Lo que dice la pantalla cuando el core no tiene el documento.
const documentNotFoundMessage = 'No encontramos ese documento.';

/// El detalle de un documento para la cuenta de facturacion activa.
///
/// Decide si el documento es recibido (su emisor es otro RIF) y pide la
/// retencion si es una factura o una nota: su estado si lo recibi (como
/// agente) o el comprobante que me emitieron si lo emiti (como proveedor).
/// La retencion es secundaria: cualquier fallo suyo la deja en `null` y no
/// rompe la pantalla. Un 404 del documento
/// dice [documentNotFoundMessage].
@Riverpod(retry: _noAutoRetry)
class DocumentDetailNotifier extends _$DocumentDetailNotifier {
  /// Carga el documento [id].
  @override
  Future<DocumentDetail> build(String id) async {
    final account = requireInvoicingAccount(ref);
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(fiscalDocumentsRepositoryProvider);

    final document = switch (await repository.document(id)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(_forScreen(failure)),
    };

    final received = rawRif(document.issuer.taxId) != account.taxId;
    final withholding = withholdableType(document.type)
        ? await _withholdingOf(document.id, received: received)
        : null;

    return DocumentDetail(
      document: document,
      received: received,
      accountName: account.name.isNotEmpty
          ? account.name
          : profileContextLabel(profile),
      withholding: withholding?.status,
      withholdingVoucherId: withholding?.voucherId,
      withholdingVoucherNumber: withholding?.voucherNumber,
    );
  }

  /// La retencion del documento [id]: como agente si es [received] (su
  /// estado en `/retenciones/documentos`), como proveedor si no (el
  /// comprobante que me emitieron, de `/retenciones?rol=RECIBIDOS`). Es
  /// secundaria: cualquier fallo (tambien no ser agente) da `null`.
  Future<WithholdingDocumentState?> _withholdingOf(
    String id, {
    required bool received,
  }) async {
    final repository = ref.read(withholdingRepositoryProvider);
    if (received) {
      return switch (await repository.documentStates()) {
        Success(:final value) => withholdingStateOf(value, id),
        Error() => null,
      };
    }
    final voucher = switch (await repository.vouchers(
      WithholdingRole.received,
    )) {
      Success(:final value) => voucherForDocument(value, id),
      Error() => null,
    };
    if (voucher == null) return null;
    return WithholdingDocumentState(
      documentId: id,
      status: WithholdingStatus.issued,
      voucherId: voucher.id,
      voucherNumber: voucher.number,
    );
  }

  String? _convertKey;

  /// Pide la biometria del sistema para convertir la proforma en factura.
  /// `null` si se confirmo; si no, el problema a mostrar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar la factura',
  );

  /// Convierte esta proforma en factura. Si el core exige la firma del
  /// telefono, [key] se ignora y se firma con la llave del telefono la huella
  /// de la proforma (el dialogo biometrico del sistema sale al firmar); si
  /// no, con la clave [key], que no se guarda. Ver `conversionAuthorization`.
  /// Una sola llave de idempotencia por proforma, que sobrevive a los
  /// intentos fallidos.
  Future<SignResult> convert(String key) async {
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: state.value?.document.fingerprint,
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(fiscalDocumentsRepositoryProvider)
        .convertProforma(
          id,
          authorization: authorization,
          idempotencyKey: _convertKey ??= newIdempotencyKey(),
        );
    switch (result) {
      case Success(:final value):
        _convertKey = null;
        ref.invalidate(invoicingHomeProvider);
        _linkGuide(value.id);
        return SignDone(value);
      case Error(:final failure):
        // La proforma ya es factura (la firmo otro intento, o la propia web
        // se adelanto): se recupera esa factura en vez de mostrar un error.
        if (failure.code == 'PROFORMA_YA_CONVERTIDA') {
          final invoice = await _convertedInvoice();
          if (invoice != null) {
            _convertKey = null;
            ref.invalidate(invoicingHomeProvider);
            _linkGuide(invoice.id);
            return SignDone(invoice);
          }
        }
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

  /// Si la proforma convertida cita una guia de despacho, registra en ella
  /// la factura [invoiceId] (de mejor esfuerzo, sin esperar: un fallo deja
  /// la guia pendiente para registrarla a mano).
  void _linkGuide(String invoiceId) {
    final guide = state.value?.document.dispatchGuide;
    if (guide == null) return;
    unawaited(
      ref.read(guideInvoiceLinkerProvider)(
        guideId: guide.id,
        invoiceId: invoiceId,
      ),
    );
  }

  /// La factura en que se convirtio esta proforma, o `null` si no se puede
  /// saber (la proforma no esta convertida, no trae la factura o la consulta
  /// falla): quien llama cae al mensaje del core.
  Future<FiscalDocument?> _convertedInvoice() async {
    final repository = ref.read(fiscalDocumentsRepositoryProvider);
    final proforma = switch (await repository.document(id)) {
      Success(:final value) => value,
      Error() => null,
    };
    final invoiceId = proforma?.invoiceId;
    if (proforma?.status != FiscalDocumentStatus.proformaConverted ||
        invoiceId == null) {
      return null;
    }
    return switch (await repository.document(invoiceId)) {
      Success(:final value) => value,
      Error() => null,
    };
  }

  static Failure _forScreen(Failure failure) => failure is NotFoundFailure
      ? NotFoundFailure(
          message: documentNotFoundMessage,
          cause: failure.cause,
          code: failure.code,
        )
      : failure;
}
