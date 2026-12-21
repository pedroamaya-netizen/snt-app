import 'package:dio/dio.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/pending_onboarding_repository.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// [PendingOnboardingRepository] contra `/api/onboarding/process/pending`.
///
/// Los rechazos los reconoce [guardRecoveryCall], igual que en la
/// reactivacion: el 403 `ONBOARDING_PENDING_NOT_ELIGIBLE` es
/// [RecoveryRejection.cannotStart] y un cierre sin los dos contactos
/// confirmados es [RecoveryRejection.contactsPending].
class ApiPendingOnboardingRepository implements PendingOnboardingRepository {
  /// Crea el repositorio.
  const ApiPendingOnboardingRepository(this._api);

  final ReactivationApi _api;

  /// El gateway le da 50 s al cierre: guarda los contactos y marca el
  /// onboarding en el padron.
  static const completionTimeout = Duration(seconds: 55);

  /// El cierre no respondio a tiempo: pudo haberse hecho.
  static const completionUncertainMessage =
      'El servidor no respondió a tiempo. Puede que tu cuenta ya haya quedado '
      'lista: intenta de nuevo y, si no avanza, vuelve a iniciar sesión.';

  /// 500 del cierre que si completo el onboarding: solo no renovo la sesion.
  static const completedWithoutSessionCode =
      'ONBOARDING_PENDING_COMPLETED_SIGN_IN';

  @override
  Future<RecoveryReply<ReactivationTicket>> open() async {
    final reply = await guardRecoveryCall(
      () => _api.openPending(const {}),
      forbidden: RecoveryRejection.cannotStart,
    );
    return switch (reply) {
      RecoveryOk(:final value) => RecoveryOk(
        ReactivationTicket(
          sessionToken: value.sessionToken,
          referenceCode: value.referenceCode,
        ),
      ),
      RecoveryRejected(:final reason, :final message) => RecoveryRejected(
        reason,
        message,
      ),
      RecoveryFailed(:final failure) => RecoveryFailed(failure),
    };
  }

  @override
  Future<RecoveryReply<AuthTokens?>> complete(String sessionToken) async {
    final reply = await guardRecoveryCall<CompleteProcessDto?>(
      () async {
        try {
          return await _api.completePending(
            ProcessTokenRequestDto(sessionToken: sessionToken),
            Options(receiveTimeout: completionTimeout),
          );
        } on DioException catch (exception) {
          // Onboarding completo sin sesion nueva: se sigue con la del login.
          if (_codeOf(exception) == completedWithoutSessionCode) return null;
          rethrow;
        }
      },
      onTimeout: const RecoveryRejected(
        RecoveryRejection.outcomeUncertain,
        completionUncertainMessage,
      ),
      forbidden: RecoveryRejection.cannotStart,
    );
    return switch (reply) {
      RecoveryOk(:final value) => RecoveryOk(
        value == null ? null : AuthTokens(accessToken: value.token),
      ),
      RecoveryRejected(:final reason, :final message) => RecoveryRejected(
        reason,
        message,
      ),
      RecoveryFailed(:final failure) => RecoveryFailed(failure),
    };
  }
}

/// El `code` del cuerpo crudo: el mapeo de errores no lo pierde, pero aca se
/// lee antes de que [guardRecoveryCall] lo traduzca.
String? _codeOf(DioException exception) {
  final data = exception.response?.data;
  if (data is! Map) return null;
  final code = data['code'];
  return code is String ? code.trim() : null;
}
