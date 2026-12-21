import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/error/failure.dart';

void main() {
  group('CaptchaGate', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    bool shown() => container.read(captchaGateProvider);
    void observe(Failure failure) =>
        container.read(captchaGateProvider.notifier).observe(failure);

    test('arranca apagado', () {
      expect(shown(), isFalse);
    });

    test('lo enciende un error con captchaRequired', () {
      observe(
        const UnauthorizedFailure(
          code: 'USER_INCORRECT_PASSWORD',
          captchaRequired: true,
        ),
      );

      expect(shown(), isTrue);
    });

    test('lo enciende CAPTCHA_REQUIRED aunque no traiga el campo', () {
      observe(const ValidationFailure(code: RiskCaptcha.requiredCode));

      expect(shown(), isTrue);
    });

    test('un error sin la señal no lo enciende', () {
      observe(const UnauthorizedFailure(code: 'USER_INCORRECT_PASSWORD'));
      observe(
        const ServerFailure(
          statusCode: 503,
          code: RiskCaptcha.riskUnavailableCode,
        ),
      );

      expect(shown(), isFalse);
    });

    // `testWidgets` y no `test`: corre en una zona con reloj falso, y el
    // `Timer` del aviso avanza con `pump`.
    testWidgets('se apaga a los 15 minutos del ultimo aviso', (tester) async {
      final gate = container.read(captchaGateProvider.notifier);
      const signal = ValidationFailure(captchaRequired: true);

      gate.observe(signal);
      await tester.pump(const Duration(minutes: 10));
      // Un aviso nuevo reinicia la cuenta.
      gate.observe(signal);
      await tester.pump(const Duration(minutes: 10));
      expect(shown(), isTrue);

      await tester.pump(const Duration(minutes: 5));
      expect(shown(), isFalse);
    });
  });
}
