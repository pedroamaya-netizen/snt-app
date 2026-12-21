@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/features/auth/data/auth_api.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/data/auth_repository_impl.dart';
import 'package:seniat/features/recovery/data/api_password_recovery_repository.dart';
import 'package:seniat/features/recovery/data/password_recovery_api.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Captcha por riesgo contra dev (`docs/features/risk-based-captcha.md`).
///
/// Solo usa usuarios que no existen: no puede bloquear la cuenta de nadie.
/// **Ojo:** deja el contador por IP encendido 15 minutos, y en esa ventana el
/// captcha se le pide a todos los que salgan por la misma IP. Por eso no
/// supone en que intento aparece la señal: solo que aparece.
void main() {
  const baseUrl = 'https://d1swf0axwk3b0j.cloudfront.net';

  /// Los dos primeros intentos pasan; hay margen por si la red sale por mas
  /// de una IP.
  const maxAttempts = 5;

  String unknownUser() =>
      'inexistente-${DateTime.now().microsecondsSinceEpoch}';

  test('signin avisa y despues exige el captcha', () async {
    final repository = AuthRepositoryImpl(
      ApiAuthRemoteDataSource(AuthApi(buildBareDio(baseUrl: baseUrl))),
    );
    final user = unknownUser();

    Failure? last;
    for (var i = 0; i < maxAttempts; i++) {
      final result = await repository.login(username: user, password: 'x');
      last = result.failureOrNull;
      if (last != null && RiskCaptcha.isRequired(last)) break;
    }

    expect(last?.code, RiskCaptcha.requiredCode);
    expect(last?.captchaRequired, isTrue);
    expect(last?.message, RiskCaptcha.requiredMessage);
  });

  test('password-recovery/identify tambien lo exige', () async {
    final repository = ApiPasswordRecoveryRepository(
      PasswordRecoveryApi(buildBareDio(baseUrl: baseUrl)),
    );
    final user = unknownUser();

    RecoveryReply<Object?>? last;
    for (var i = 0; i < maxAttempts; i++) {
      last = await repository.identify(username: user);
      if (last case RecoveryRejected(
        reason: RecoveryRejection.captchaRequired,
      )) {
        break;
      }
    }

    expect(
      last,
      isA<RecoveryRejected<Object?>>().having(
        (r) => r.reason,
        'reason',
        RecoveryRejection.captchaRequired,
      ),
    );
    expect(last?.captchaRequired, isTrue);
  });
}
