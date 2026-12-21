import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/otp/contact_otp.dart';

void main() {
  ValidationFailure wrong(int? left) => ValidationFailure(
    message: 'El código es incorrecto.',
    code: ContactOtp.invalidCode,
    remainingAttempts: left,
  );

  test('dice cuantos intentos quedan', () {
    expect(ContactOtp.attemptsHint(3), 'Tienes 3 intentos.');
    expect(ContactOtp.attemptsHint(1), 'Tienes 1 intento.');
    expect(
      ContactOtp.localized(wrong(2)).message,
      'El código es incorrecto. Te quedan 2 intentos.',
    );
    expect(
      ContactOtp.localized(wrong(1)).message,
      'El código es incorrecto. Te queda 1 intento.',
    );
    expect(
      ContactOtp.localized(wrong(0)).message,
      'El código es incorrecto y ya no te quedan intentos. Pide uno nuevo.',
    );
  });

  test('sin remainingAttempts no afirma cuantos quedan', () {
    expect(
      ContactOtp.localized(wrong(null)).message,
      'El código es incorrecto.',
    );
  });

  test('se reintenta con intentos por delante o sin saberlo', () {
    expect(ContactOtp.canRetry(wrong(2)), isTrue);
    expect(ContactOtp.canRetry(wrong(null)), isTrue);
    expect(ContactOtp.canRetry(wrong(0)), isFalse);
    expect(
      ContactOtp.canRetry(const ValidationFailure(code: 'OTP_EXPIRED')),
      isFalse,
    );
    expect(ContactOtp.canRetry(const NetworkFailure()), isFalse);
  });

  test('el 503 del contador dice que el codigo sirve', () {
    final failure = ContactOtp.localized(
      const ServerFailure(statusCode: 503, code: ContactOtp.unavailableCode),
    );

    expect(failure, isA<ServerFailure>());
    expect(failure.message, ContactOtp.unavailableMessage);
    expect(failure.code, ContactOtp.unavailableCode);
  });

  test('el 503 al enviar dice que no salio el codigo', () {
    final failure = ContactOtp.localized(
      const ServerFailure(statusCode: 503, code: ContactOtp.unavailableCode),
      sending: true,
    );

    expect(failure.message, ContactOtp.sendUnavailableMessage);
    expect(failure.code, ContactOtp.unavailableCode);
  });

  test('los topes de envio apagan el reenvio', () {
    expect(
      ContactOtp.exhaustsResends(
        const RateLimitedFailure(code: ContactOtp.tooManySendsCode),
      ),
      isTrue,
    );
    expect(
      ContactOtp.exhaustsResends(
        const RateLimitedFailure(code: ContactOtp.tooManyRequestsCode),
      ),
      isTrue,
    );
    expect(
      ContactOtp.exhaustsResends(
        const RateLimitedFailure(code: 'OTP_TOO_SOON'),
      ),
      isFalse,
    );
  });

  test('lo demas queda igual', () {
    const failure = NetworkFailure();
    expect(ContactOtp.localized(failure), same(failure));
  });
}
