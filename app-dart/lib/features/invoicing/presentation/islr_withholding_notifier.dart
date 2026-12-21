import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/islr_withholding_api.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_withholding.dart';
import 'package:seniat/features/invoicing/domain/islr_withholding_repository.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'islr_withholding_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio de la retencion de ISLR.
@Riverpod(keepAlive: true)
IslrWithholdingRepository islrWithholdingRepository(Ref ref) =>
    IslrWithholdingApi(ref.watch(invoicingDioProvider));

/// Si el core ofrece la retencion de ISLR sobre el documento [documentId]:
/// responde, la cuenta retiene y el documento no esta marcado «no aplica».
/// Un fallo cuenta como que no: es solo para mostrar u ocultar el boton.
@Riverpod(retry: _noAutoRetry)
Future<bool> islrAvailable(Ref ref, String documentId) async {
  try {
    final state = await ref.watch(
      islrWithholdingProvider(documentId).future,
    );
    return state != null && state.status != IslrStatus.notApplicable;
  } on Object {
    return false;
  }
}

/// El calculo del core para un [concept] y un [percentage] del documento.
@Riverpod(retry: _noAutoRetry)
Future<IslrCalculation> islrCalculation(
  Ref ref,
  String documentId,
  String concept,
  int percentage,
) async {
  requireInvoicingAccount(ref);
  return switch (await ref
      .watch(islrWithholdingRepositoryProvider)
      .calculate(
        documentId: documentId,
        concept: concept,
        percentage: percentage,
      )) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(
      _withMessage(failure, islrWithholdingFailureMessage(failure)),
    ),
  };
}

Failure _withMessage(Failure failure, String message) => switch (failure) {
  ValidationFailure(:final fieldErrors) => ValidationFailure(
    message: message,
    fieldErrors: fieldErrors,
    cause: failure.cause,
    code: failure.code,
  ),
  _ => failure,
};

/// La retencion de ISLR de un documento recibido: lo que el core dice de
/// ella y, con [issue], la emision firmada. `null` si el core todavia no
/// publica el servicio.
@Riverpod(retry: _noAutoRetry)
class IslrWithholdingNotifier extends _$IslrWithholdingNotifier {
  /// Una llave por solicitud (concepto, porcentaje y monto): un reintento
  /// tras un fallo la reusa y otra cifra estrena otra.
  String? _idempotencyKey;
  String? _keyScope;

  @override
  Future<IslrWithholdingState?> build(String documentId) async {
    requireInvoicingAccount(ref);
    return switch (await ref
        .watch(islrWithholdingRepositoryProvider)
        .state(documentId)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(
        _withMessage(failure, islrWithholdingFailureMessage(failure)),
      ),
    };
  }

  /// Pide la biometria del sistema antes de firmar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar el comprobante de ISLR',
  );

  /// Firma y emite el comprobante con el [concept], el [percentage] y lo
  /// retenido ([withheldCents]) que se vieron. Con la llave del telefono se
  /// firma `islrWithholdingSigningIntent`; si no, autoriza la clave [key],
  /// que no se guarda.
  ///
  /// Al emitir deja el comprobante en el estado y devuelve `SignAccepted`.
  /// Si el calculo cambio o ya estaba emitido, recarga.
  Future<SignResult> issue({
    required String concept,
    required int percentage,
    required int withheldCents,
    required String key,
  }) async {
    final documentId = this.documentId;
    final scope = '$concept|$percentage|$withheldCents';
    if (_keyScope != scope) _idempotencyKey = null;
    _keyScope = scope;
    final usedKey = _idempotencyKey ??= newIdempotencyKey();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: islrWithholdingSigningIntent(
        documentId: documentId,
        concept: concept,
        percentage: percentage,
        withheldCents: withheldCents,
        idempotencyKey: usedKey,
      ),
      reconfirmReason:
          'Confirma que eres tú para firmar el comprobante de ISLR',
      prompt: const SigningKeyPrompt(
        title: 'Firmar el comprobante de ISLR',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(islrWithholdingRepositoryProvider)
        .issue(
          documentId: documentId,
          concept: concept,
          percentage: percentage,
          withheldCents: withheldCents,
          authorization: authorization,
          idempotencyKey: usedKey,
        );
    switch (result) {
      case Success(:final value):
        _idempotencyKey = null;
        _keyScope = null;
        final current = state.value;
        if (current != null) state = AsyncData(current.issued(value));
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        if (failure.code == 'RETENCION_YA_EMITIDA' ||
            failure.code == 'MONTO_DESACTUALIZADO') {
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
          _ => SignFailed(islrWithholdingFailureMessage(failure)),
        };
    }
  }
}
