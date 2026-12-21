import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

/// Sesion de inscripcion de `auth-service` y confirmacion de contactos.
///
/// La sesion ya no se abre aca: el token llega del proceso que la abrio
/// («Soy nuevo», `process/new-person`). `POST /api/onboarding/session` se
/// quito el 2026-11-26: nadie lo llamaba y pedia el captcha siempre.
///
/// **Nunca lanza.** Una sesion vencida llega como `ValidationFailure` marcada
/// con [expiredSessionField] (ver [isExpiredSession]).
abstract interface class OnboardingSessionRepository {
  /// Pregunta que se sabe de [document] sin abrir nada. No lleva captcha.
  ///
  /// Devuelve `NotFoundFailure` si la cedula no paso la verificacion facial
  /// (o no existe: el servidor no los distingue).
  Future<Result<IdentityLookup>> identify({required IdentityDocument document});

  /// Pregunta si [destination] sirve, sin enviar nada.
  Future<Result<ContactAvailability>> availability({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  });

  /// Envia un codigo a [destination]. Anula el anterior del mismo canal.
  Future<Result<OtpChallenge>> requestCode({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  });

  /// Valida [code]. **Un solo intento**: acierte o no, la verificacion
  /// queda consumida.
  Future<Result<OnboardingNextStep>> validateCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  });
}
