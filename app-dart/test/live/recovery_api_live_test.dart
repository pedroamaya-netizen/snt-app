@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/features/recovery/data/account_recovery_api.dart';
import 'package:seniat/features/recovery/data/dtos/account_recovery_dtos.dart';
import 'package:seniat/features/recovery/data/dtos/password_recovery_dtos.dart';
import 'package:seniat/features/recovery/data/dtos/recovery_dtos.dart';
import 'package:seniat/features/recovery/data/password_recovery_api.dart';
import 'package:seniat/features/recovery/data/recovery_rejections.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Recuperacion de usuario y clave contra el ambiente de desarrollo real.
///
/// **No corre con `make test`**: esta detras del tag `live`. Se corre con
/// `fvm flutter test --tags live test/live/recovery_api_live_test.dart`.
///
/// Solo manda datos que no abren nada (captcha sin verificar, tokens
/// inventados): **nunca** se pide un codigo con un token real, porque manda un
/// SMS o un correo de verdad al contacto del padron.
void main() {
  // El host de `config/dev.json`. El otro host de dev (d3jucipic6395b)
  // responde 503 en el envio de codigos.
  const baseUrl = 'https://d1swf0axwk3b0j.cloudfront.net';
  late AccountRecoveryApi accountApi;
  late PasswordRecoveryApi passwordApi;
  late CaptchaApi captcha;

  setUp(() {
    accountApi = AccountRecoveryApi(buildBareDio(baseUrl: baseUrl));
    passwordApi = PasswordRecoveryApi(buildBareDio(baseUrl: baseUrl));
    captcha = CaptchaApi(buildBareDio(baseUrl: baseUrl));
  });

  Future<(int?, String?)> rejectionOf(Future<Object?> call) async {
    try {
      await call;
    } on DioException catch (exception) {
      final data = exception.response?.data;
      return (
        exception.response?.statusCode,
        data is Map ? data['message'] as String? : null,
      );
    }
    fail('se esperaba un rechazo');
  }

  test('la identificacion de la cedula responde sin captcha', () async {
    final lookup = await accountApi.lookup(
      const PersonLookupRequestDto(
        identificationCode: 'CI',
        identificationSerial: 'V-1',
      ),
    );

    expect(lookup.verified, isFalse);
    expect(lookup.taxpayer, isNull);
  });

  group('password recovery', () {
    const probe = 'sonda-inexistente';

    test('identify rejects an unverified captcha', () async {
      final token = (await captcha.captchaToken()).trim();
      await captcha.captchaImage(token);

      final (status, message) = await rejectionOf(
        passwordApi.identify(
          // Contrato propuesto del 2026-11-12: con `username`. El captcha
          // sin verificar se rechaza antes de mirar el cuerpo.
          IdentifyRequestDto(captchaToken: token, username: 'msalas1985'),
        ),
      );

      expect(
        recognizeRejection(status: status, message: message),
        RecoveryRejection.captcha,
        reason: '$status $message',
      );
    });

    final steps = <String, Future<Object?> Function()>{
      'otp': () => passwordApi.sendOtp(
        const OtpRequestDto(recoveryToken: probe, channel: 'EMAIL'),
      ),
      'otp/validate': () => passwordApi.validateOtp(
        const PasswordCodeValidateRequestDto(
          recoveryToken: probe,
          channel: 'EMAIL',
          code: '000000',
        ),
      ),
      'password': () => passwordApi.changePassword(
        const PasswordChangeRequestDto(
          passwordResetToken: probe,
          password: 'Abc_1234',
          passwordConfirmation: 'Abc_1234',
        ),
      ),
    };

    for (final MapEntry(key: step, value: call) in steps.entries) {
      test('$step rejects an unknown token', () async {
        final (status, message) = await rejectionOf(call());

        expect(
          recognizeRejection(status: status, message: message),
          RecoveryRejection.sessionExpired,
          reason: '$status $message',
        );
      });
    }
  });
}
