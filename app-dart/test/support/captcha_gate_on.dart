import 'package:seniat/core/captcha/captcha_gate.dart';

/// [CaptchaGate] encendido desde el arranque: el backend ya pidio el captcha
/// (captcha por riesgo, 2026-11-23).
///
/// Lo usan los tests que recorren un flujo **con** el captcha en pantalla
/// —el codigo que se escribe, el token que viaja—. El camino por defecto, sin
/// aviso, tiene sus propios tests.
class CaptchaGateOn extends CaptchaGate {
  @override
  bool build() => true;
}
