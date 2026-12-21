import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'islr_return_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Las declaraciones de renta (ISLR) que el core ofrece. `null` si todavia no
/// publica el servicio.
@Riverpod(retry: _noAutoRetry)
Future<List<IslrReturnOption>?> islrReturnOptions(Ref ref) async {
  requireInvoicingAccount(ref);
  return switch (await ref
      .watch(declarationsRepositoryProvider)
      .islrReturnOptions()) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// Si el core ofrece la declaracion de renta: responde y hay algo que
/// declarar. Un fallo cuenta como que no: es solo para mostrar u ocultar el
/// acceso.
@Riverpod(retry: _noAutoRetry)
Future<bool> islrReturnAvailable(Ref ref) async {
  try {
    final options = await ref.watch(islrReturnOptionsProvider.future);
    return options != null && options.isNotEmpty;
  } on Object {
    return false;
  }
}

/// El borrador de la declaracion de renta de un ejercicio y forma: al
/// abrirse inicia (o retoma) en el core; [save] manda las casillas escritas
/// y devuelve todo recalculado; [present] firma y presenta.
@Riverpod(retry: _noAutoRetry)
class IslrReturnNotifier extends _$IslrReturnNotifier {
  /// Una llave por solicitud (cifras): un reintento tras un fallo la reusa y
  /// otra cifra estrena otra.
  String? _idempotencyKey;
  String? _keyScope;

  @override
  Future<IslrReturnDraft> build(int year, IslrReturnForm form) async {
    requireInvoicingAccount(ref);
    return switch (await ref
        .watch(declarationsRepositoryProvider)
        .startIslrReturn(year: year, form: form)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(
        _withMessage(failure, islrReturnFailureMessage(failure)),
      ),
    };
  }

  /// Pide la biometria del sistema antes de firmar.
  Future<String?> confirmBiometrics() => confirmBiometricsBeforeSigning(
    ref,
    reason: 'Confirma que eres tú para firmar la declaración de renta',
  );

  /// Guarda las casillas escritas ([valuesCents], `numero → centimos`) y deja
  /// en el estado el borrador recalculado por el core. Devuelve el texto del
  /// fallo, o `null` si salio bien.
  Future<String?> save(Map<String, int> valuesCents) async {
    final current = state.value;
    if (current == null) return null;
    final result = await ref
        .read(declarationsRepositoryProvider)
        .saveIslrReturn(draftId: current.id, valuesCents: valuesCents);
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
        return null;
      case Error(:final failure):
        return islrReturnFailureMessage(failure);
    }
  }

  /// Firma y presenta el borrador con el total [totalCents] que se vio. Con
  /// la llave del telefono se firma `islrReturnSigningIntent`; si no,
  /// autoriza la clave [key], que no se guarda.
  ///
  /// Al presentarse deja la declaracion en el estado y devuelve
  /// `SignAccepted`. Si las cifras cambiaron o ya estaba presentada,
  /// recarga.
  Future<SignResult> present({
    required int totalCents,
    required String key,
  }) async {
    final draft = state.value;
    if (draft == null) return const SignFailed('No hay declaración abierta.');
    final scope = '${draft.id}|$totalCents';
    if (_keyScope != scope) _idempotencyKey = null;
    _keyScope = scope;
    final usedKey = _idempotencyKey ??= newIdempotencyKey();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: islrReturnSigningIntent(
        form: form,
        year: year,
        draftId: draft.id,
        totalCents: totalCents,
        idempotencyKey: usedKey,
      ),
      reconfirmReason:
          'Confirma que eres tú para firmar la declaración de renta',
      prompt: const SigningKeyPrompt(
        title: 'Firmar la declaración de renta',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(declarationsRepositoryProvider)
        .presentIslrReturn(
          draftId: draft.id,
          totalCents: totalCents,
          authorization: authorization,
          idempotencyKey: usedKey,
        );
    switch (result) {
      case Success(:final value):
        _idempotencyKey = null;
        _keyScope = null;
        state = AsyncData(draft.registeredAs(value));
        ref.invalidate(islrReturnOptionsProvider);
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        if (failure.code == 'DECLARACION_YA_PRESENTADA' ||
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
          _ => SignFailed(islrReturnFailureMessage(failure)),
        };
    }
  }
}

Failure _withMessage(Failure failure, String message) =>
    ValidationFailure(message: message, code: failure.code);
