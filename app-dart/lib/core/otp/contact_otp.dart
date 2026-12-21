import 'package:seniat/core/error/failure.dart';

/// Codigos y textos del codigo que confirma un correo o un telefono, con tres
/// intentos (auth-service, 2026-11-23).
///
/// Lo comparten el onboarding (`/api/onboarding/contacts/otp*`) y las
/// recuperaciones con identidad (`/api/recovery/contacts/otp*`), que no pueden
/// importarse entre si. Ver `docs/features/contact-otp-attempts.md`.
abstract final class ContactOtp {
  /// `400`: el codigo no coincide. Trae `remainingAttempts`.
  static const invalidCode = 'OTP_INVALID';

  /// `503`: el contador de intentos no respondio. El codigo no se comparo y
  /// el intento no se gasto.
  static const unavailableCode = 'OTP_ATTEMPTS_UNAVAILABLE';

  /// Texto del [unavailableCode] al validar.
  static const unavailableMessage =
      'No pudimos comprobar el código en este momento. Intenta de nuevo en '
      'unos minutos con el mismo código.';

  /// Texto del [unavailableCode] al enviar: desde el 2026-11-30 el envio
  /// tambien depende del contador, y si no responde no sale ningun codigo.
  static const sendUnavailableMessage =
      'No pudimos enviar el código en este momento. Intenta de nuevo en unos '
      'minutos.';

  /// `429`: el quinto pedido del mismo canal (1 envio + 3 reenvios) en el
  /// onboarding y las recuperaciones, por sesion; en el cambio de contacto,
  /// dentro de la hora del primer envio (2026-11-30).
  static const tooManySendsCode = 'OTP_TOO_MANY_SENDS';

  /// `429`: el tope de cinco codigos por hora.
  static const tooManyRequestsCode = 'OTP_TOO_MANY_REQUESTS';

  /// `true` si despues de [failure] no tiene sentido volver a pedir un codigo
  /// por ese canal desde la misma pantalla: el tope de reenvios o el de la
  /// hora. La pantalla apaga «Reenviar».
  static bool exhaustsResends(Failure failure) =>
      failure.code == tooManySendsCode || failure.code == tooManyRequestsCode;

  /// Aviso bajo las casillas con los intentos que admite el codigo.
  static String attemptsHint(int left) =>
      left == 1 ? 'Tienes 1 intento.' : 'Tienes $left intentos.';

  /// Texto del [invalidCode]. Sin [remaining] no se afirma cuantos quedan.
  static String wrongCodeMessage(int? remaining) => switch (remaining) {
    null => 'El código es incorrecto.',
    1 => 'El código es incorrecto. Te queda 1 intento.',
    > 1 => 'El código es incorrecto. Te quedan $remaining intentos.',
    _ => 'El código es incorrecto y ya no te quedan intentos. Pide uno nuevo.',
  };

  /// `true` si [failure] es un codigo equivocado que todavia admite otro
  /// intento con el mismo `verificationId`.
  ///
  /// Sin `remainingAttempts` se deja reintentar: si el codigo ya no sirve, lo
  /// dice el servidor en el intento siguiente.
  static bool canRetry(Failure failure) =>
      failure is ValidationFailure &&
      failure.code == invalidCode &&
      (failure.remainingAttempts ?? 1) > 0;

  /// [failure] con los textos de la app, o el mismo si no es del codigo.
  /// Con [sending], el `503` de [unavailableCode] dice que no se envio.
  static Failure localized(Failure failure, {bool sending = false}) =>
      switch (failure) {
        ValidationFailure(code: invalidCode, :final remainingAttempts) =>
          ValidationFailure(
            message: wrongCodeMessage(remainingAttempts),
            remainingAttempts: remainingAttempts,
            cause: failure.cause,
            code: failure.code,
            captchaRequired: failure.captchaRequired,
          ),
        ServerFailure(code: unavailableCode, :final statusCode) =>
          ServerFailure(
            statusCode: statusCode,
            message: sending ? sendUnavailableMessage : unavailableMessage,
            serverMessage: failure.serverMessage,
            cause: failure.cause,
            code: failure.code,
          ),
        _ => failure,
      };
}
