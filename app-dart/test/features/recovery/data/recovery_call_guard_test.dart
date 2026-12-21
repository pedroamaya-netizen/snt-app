import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

DioException _rejection(int status, Map<String, Object?> body) {
  final options = RequestOptions(path: '/api/recovery/open');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: status,
      data: body,
    ),
  );
}

void main() {
  test('the code of the body decides, even on a 5xx', () async {
    // Texto que no se reconoceria: solo el codigo dice que es un fallo de
    // escritura.
    final reply = await guardRecoveryCall<void>(
      () => throw _rejection(500, {
        'message': 'Algo salió mal.',
        'code': 'CONTACT_WRITE_FAILED',
      }),
    );

    expect(
      reply,
      isA<RecoveryRejected<void>>()
          .having((r) => r.reason, 'reason', RecoveryRejection.updateFailed)
          .having((r) => r.message, 'message', 'Algo salió mal.'),
    );
  });

  test('without a code the text still decides', () async {
    final reply = await guardRecoveryCall<void>(
      () => throw _rejection(409, {
        'message':
            'Para recuperar sus datos primero debe completar la inscripción '
            'con verificación de identidad.',
      }),
    );

    expect(
      reply,
      isA<RecoveryRejected<void>>().having(
        (r) => r.reason,
        'reason',
        RecoveryRejection.needsReactivation,
      ),
    );
  });

  test('an unknown code is a failure, not a rejection', () async {
    final reply = await guardRecoveryCall<void>(
      () => throw _rejection(400, {
        'message': 'Debe completar el captcha.',
        'code': 'REQUEST_VALIDATION_FAILED',
      }),
    );

    expect(reply, isA<RecoveryFailed<void>>());
  });

  group('tres intentos por codigo (2026-11-23)', () {
    test('a wrong code says how many attempts remain', () async {
      for (final left in const [2, 1, 0]) {
        final reply = await guardRecoveryCall<void>(
          () => throw _rejection(400, {
            'message': 'El código es incorrecto.',
            'code': 'OTP_INVALID',
            'remainingAttempts': left,
          }),
        );

        expect(
          reply,
          isA<RecoveryRejected<void>>()
              .having((r) => r.reason, 'reason', RecoveryRejection.wrongCode)
              .having((r) => r.remainingAttempts, 'remaining', left)
              .having(
                (r) => r.message,
                'message',
                ContactOtp.wrongCodeMessage(left),
              ),
        );
      }
    });

    test('password recovery keeps the text of the server', () async {
      final reply = await guardRecoveryCall<void>(
        () => throw _rejection(400, {
          'message': 'El código es incorrecto. Le quedan 2 intentos.',
          'code': 'PASSWORD_RECOVERY_OTP_INVALID',
        }),
      );

      expect(
        reply,
        isA<RecoveryRejected<void>>()
            .having((r) => r.remainingAttempts, 'remaining', isNull)
            .having(
              (r) => r.message,
              'message',
              'El código es incorrecto. Le quedan 2 intentos.',
            ),
      );
    });

    test('the 503 of the attempt counter is not an end of the flow', () async {
      final reply = await guardRecoveryCall<void>(
        () => throw _rejection(503, {
          'message':
              'El servicio de verificación no está disponible por ahora.',
          'code': 'OTP_ATTEMPTS_UNAVAILABLE',
        }),
      );

      expect(
        reply,
        isA<RecoveryFailed<void>>().having(
          (r) => r.failure.message,
          'message',
          ContactOtp.unavailableMessage,
        ),
      );
    });

    test('the same 503 on a send says nothing was sent', () async {
      final reply = await guardRecoveryCall<void>(
        () => throw _rejection(503, {
          'message':
              'El servicio de verificación no está disponible por ahora.',
          'code': 'OTP_ATTEMPTS_UNAVAILABLE',
        }),
        sendsCode: true,
      );

      expect(
        reply,
        isA<RecoveryFailed<void>>().having(
          (r) => r.failure.message,
          'message',
          ContactOtp.sendUnavailableMessage,
        ),
      );
    });
  });

  group('captcha por riesgo (2026-11-23)', () {
    test('a rejection keeps captchaRequired', () async {
      final reply = await guardRecoveryCall<void>(
        () => throw _rejection(404, {
          'message': 'La cédula no tiene una cuenta registrada.',
          'code': 'ONBOARDING_PROCESS_PERSON_NOT_REGISTERED',
          'captchaRequired': true,
        }),
      );

      expect(
        reply,
        isA<RecoveryRejected<void>>().having(
          (r) => r.reason,
          'reason',
          RecoveryRejection.documentNotFound,
        ),
      );
      expect(reply.captchaRequired, isTrue);
    });

    test('a failure keeps captchaRequired through its Failure', () async {
      final reply = await guardRecoveryCall<void>(
        () => throw _rejection(400, {
          'message': 'Otro error.',
          'code': 'ALGO_NUEVO',
          'captchaRequired': true,
        }),
      );

      expect(reply, isA<RecoveryFailed<void>>());
      expect(reply.captchaRequired, isTrue);
    });

    test('CAPTCHA_REQUIRED is its own rejection', () async {
      final reply = await guardRecoveryCall<void>(
        () => throw _rejection(400, {
          'message': 'Por seguridad, debe completar el captcha para continuar.',
          'code': 'CAPTCHA_REQUIRED',
          'captchaRequired': true,
        }),
      );

      expect(
        reply,
        isA<RecoveryRejected<void>>().having(
          (r) => r.reason,
          'reason',
          RecoveryRejection.captchaRequired,
        ),
      );
    });

    test(
      'CAPTCHA_RISK_UNAVAILABLE says to retry and keeps the token',
      () async {
        final reply = await guardRecoveryCall<void>(
          () => throw _rejection(503, {
            'message': 'No se pudo verificar la seguridad de su solicitud.',
            'code': 'CAPTCHA_RISK_UNAVAILABLE',
          }),
        );

        expect(reply, isA<RecoveryFailed<void>>());
        final failure = (reply as RecoveryFailed<void>).failure;
        expect(failure.message, RiskCaptcha.riskUnavailableMessage);
        expect(RiskCaptcha.keepsToken(failure), isTrue);
        expect(reply.captchaRequired, isFalse);
      },
    );
  });
}
