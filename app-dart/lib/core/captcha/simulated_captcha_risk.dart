/// El captcha por riesgo del backend (2026-11-23), para los fakes de
/// `USE_FAKE_AUTH`.
///
/// Imita lo que se ve desde la app: los dos primeros fallos pasan sin
/// captcha, el segundo ya avisa (`captchaRequired`) y desde ahi un intento sin
/// captcha se rechaza con `CAPTCHA_REQUIRED` sin contarse. A proposito es mas
/// simple que el backend: un solo contador por fake, sin ventana de 15
/// minutos ni contador por IP, y solo cuentan los fallos.
class SimulatedCaptchaRisk {
  /// Fallos que pasan sin captcha.
  static const freeFailures = 2;

  int _failures = 0;

  /// `true` si el intento tiene que rechazarse con `CAPTCHA_REQUIRED`: ya
  /// hubo [freeFailures] fallos y no vino captcha.
  bool demandsCaptcha(String? captchaToken) =>
      _failures >= freeFailures && (captchaToken?.trim().isEmpty ?? true);

  /// Cuenta un fallo. Devuelve `true` si su error tiene que traer
  /// `captchaRequired: true`.
  bool fail() => ++_failures >= freeFailures;

  /// Un exito borra el contador, como `signin` en el backend.
  void succeed() => _failures = 0;
}
