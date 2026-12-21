import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/document_detail_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

part 'withholding_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Lo que muestra la pantalla del comprobante de un documento recibido.
class WithholdingData {
  /// Crea los datos.
  const WithholdingData({
    required this.document,
    required this.status,
    required this.certificateActive,
    this.voucher,
    this.justIssued = false,
  });

  /// El documento recibido.
  final FiscalDocument document;

  /// En que esta su retencion.
  final WithholdingStatus status;

  /// Si el certificado de facturacion (el del servidor) esta activo: el core
  /// firma el XML del comprobante con el.
  final bool certificateActive;

  /// El comprobante, cuando [status] es `issued`.
  final WithholdingVoucher? voucher;

  /// Si se acaba de emitir en esta pantalla.
  final bool justIssued;
}

/// El comprobante de retencion de un documento recibido por el agente.
///
/// Carga el documento, su estado de retencion, el comprobante si ya existe
/// y el modulo (para saber si el certificado esta activo). [issue] firma y
/// emite. Si la cuenta no es agente, el `build` falla con el texto de
/// `withholdingFailureMessage`.
@Riverpod(retry: _noAutoRetry)
class WithholdingNotifier extends _$WithholdingNotifier {
  /// Una llave por solicitud (documento y porcentaje): un reintento tras un
  /// fallo la reusa (el core solo repite comprobantes emitidos con exito) y
  /// otro porcentaje estrena otra.
  String? _idempotencyKey;
  int? _keyPercentage;

  @override
  Future<WithholdingData> build(String documentId) async {
    requireInvoicingAccount(ref);
    final documents = ref.watch(fiscalDocumentsRepositoryProvider);
    final withholdings = ref.watch(withholdingRepositoryProvider);
    final (document, states, module) = await (
      documents.document(documentId),
      withholdings.documentStates(),
      ref.watch(invoicingModuleCacheProvider).read(),
    ).wait;
    final doc = _valueOrThrow(document);
    final state = withholdingStateOf(_valueOrThrow(states), documentId);
    if (state == null) {
      throw const FailureException(
        ValidationFailure(
          message:
              'Este documento no está entre los que recibiste por '
              'facturación electrónica.',
        ),
      );
    }
    WithholdingVoucher? voucher;
    final voucherId = state.voucherId;
    if (state.status == WithholdingStatus.issued && voucherId != null) {
      voucher = _valueOrThrow(await withholdings.voucher(voucherId));
    }
    final status = switch (module) {
      Success(:final value) =>
        value.serverCertificateStatus ?? value.certificateStatus,
      Error() => null,
    };
    return WithholdingData(
      document: doc,
      status: state.status,
      voucher: voucher,
      certificateActive: status == CertificateStatus.active,
    );
  }

  static T _valueOrThrow<T>(Result<T> result) => switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(
      _withMessage(failure, withholdingFailureMessage(failure)),
    ),
  };

  static Failure _withMessage(Failure failure, String message) =>
      switch (failure) {
        ValidationFailure(:final fieldErrors) => ValidationFailure(
          message: message,
          fieldErrors: fieldErrors,
          cause: failure.cause,
          code: failure.code,
        ),
        _ => failure,
      };

  /// Pide la biometria del sistema antes de firmar. Con la llave del
  /// telefono no pide nada aqui: el dialogo del sistema sale al firmar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar el comprobante de retención',
  );

  /// Firma y emite el comprobante con [percentage] (`null` o `100`). Si el
  /// core exige la firma del telefono, [key] se ignora y se firma
  /// `withholdingSigningIntent`; si no, autoriza la clave [key], que no se
  /// guarda.
  ///
  /// Al emitir deja el comprobante en el estado y devuelve `SignAccepted`.
  /// Si el documento ya tenia comprobante (otro intento o la web), recarga.
  Future<SignResult> issue({
    required int? percentage,
    required String key,
  }) async {
    final documentId = this.documentId;
    if (_keyPercentage != percentage) _idempotencyKey = null;
    _keyPercentage = percentage;
    final usedKey = _idempotencyKey ??= newIdempotencyKey();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: withholdingSigningIntent(
        documentId: documentId,
        percentage: percentage,
        idempotencyKey: usedKey,
      ),
      reconfirmReason:
          'Confirma que eres tú para firmar el comprobante de retención',
      prompt: const SigningKeyPrompt(
        title: 'Firmar el comprobante de retención',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(withholdingRepositoryProvider)
        .issue(
          documentId: documentId,
          percentage: percentage,
          authorization: authorization,
          idempotencyKey: usedKey,
        );
    switch (result) {
      case Success(:final value):
        _idempotencyKey = null;
        _keyPercentage = null;
        final current = state.value;
        if (current != null) {
          state = AsyncData(
            WithholdingData(
              document: current.document,
              status: WithholdingStatus.issued,
              certificateActive: current.certificateActive,
              voucher: value,
              justIssued: true,
            ),
          );
        }
        _refreshLists();
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        if (failure.code == 'RETENCION_YA_EMITIDA') {
          _refreshLists();
          ref.invalidateSelf();
        }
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
          _ => SignFailed(withholdingFailureMessage(failure)),
        };
    }
  }

  void _refreshLists() {
    ref
      ..invalidate(withholdingStatesProvider)
      ..invalidate(withholdingBatchProvider)
      ..invalidate(invoicingHomeProvider)
      ..invalidate(documentDetailProvider(documentId));
  }
}

/// Los documentos recibidos que esperan comprobante, o `null` si la cuenta
/// no es agente de retencion. El core no emite en lote: la pantalla abre
/// cada uno en `WithholdingScreen`.
@Riverpod(retry: _noAutoRetry)
Future<List<PendingWithholding>?> withholdingBatch(Ref ref) async {
  requireInvoicingAccount(ref);
  final (states, received) = await (
    ref.watch(withholdingRepositoryProvider).documentStates(),
    ref
        .watch(fiscalDocumentsRepositoryProvider)
        .documents(direction: DocumentDirection.received),
  ).wait;
  final list = switch (states) {
    Success(:final value) => value,
    Error(:final failure) when failure.code == notWithholdingAgentCode => null,
    Error(:final failure) => throw FailureException(failure),
  };
  if (list == null) return null;
  return switch (received) {
    Success(:final value) => pendingWithholdings(list, value),
    Error(:final failure) => throw FailureException(failure),
  };
}
