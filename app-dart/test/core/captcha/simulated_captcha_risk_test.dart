import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/simulated_captcha_risk.dart';

void main() {
  test('el segundo fallo avisa y el tercero sin captcha se rechaza', () {
    final risk = SimulatedCaptchaRisk();

    expect(risk.demandsCaptcha(null), isFalse);
    expect(risk.fail(), isFalse);
    expect(risk.demandsCaptcha(null), isFalse);
    expect(risk.fail(), isTrue);

    expect(risk.demandsCaptcha(null), isTrue);
    expect(risk.demandsCaptcha('  '), isTrue);
    expect(risk.demandsCaptcha('token'), isFalse);
  });

  test('un exito borra el contador', () {
    final risk = SimulatedCaptchaRisk()
      ..fail()
      ..fail()
      ..succeed();

    expect(risk.demandsCaptcha(null), isFalse);
    expect(risk.fail(), isFalse);
  });
}
