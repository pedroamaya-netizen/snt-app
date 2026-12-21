import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// La apertura y el cierre del proceso de la reactivacion para quien ya
/// inicio sesion con el onboarding pendiente (backend `8c9c4e8d`,
/// 2026-11-17).
///
/// **El JWT reemplaza al captcha al abrir y a la clave nueva al cerrar.** La
/// persona acaba de pasar el captcha del login, y su clave funciona: el
/// padron rechazaria repetirla como nueva. Los pasos de en medio (rostro,
/// identidad y codigos) son los de [ReactivationRepository], con el token
/// del proceso.
///
/// Solo para una cuenta personal (rol 1), sin `signin-switch`, titular de la
/// cedula. Cualquier otra recibe 403 `ONBOARDING_PENDING_NOT_ELIGIBLE`, que
/// llega como [RecoveryRejection.cannotStart] con el texto del servidor.
abstract interface class PendingOnboardingRepository {
  /// Abre (o reabre) el proceso de la cedula de la cuenta de la sesion.
  /// Reabrir invalida el token anterior.
  Future<RecoveryReply<ReactivationTicket>> open();

  /// Cierra el proceso de [sessionToken] sin clave.
  ///
  /// Devuelve la sesion nueva, o `null` si el onboarding quedo completo pero
  /// el servidor no pudo emitirla: la persona sigue con la del login.
  Future<RecoveryReply<AuthTokens?>> complete(String sessionToken);
}
