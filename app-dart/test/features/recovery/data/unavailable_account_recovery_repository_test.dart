import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/data/unavailable_account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

void main() {
  const repository = UnavailableAccountRecoveryRepository();

  // Falla cerrado en cada paso: nunca devuelve una persona ni da por bueno
  // un codigo, que es lo que haria el simulado.
  test('every step fails closed instead of simulating', () async {
    final replies = <RecoveryReply<Object?>>[
      await repository.start(serial: 'V-12345678', captchaToken: 'c'),
      await repository.personFor('V-12345678', verifiedBySaime: true),
      await repository.sendCode(
        channel: RecoveryChannel.email,
        destination: 'a@b.com',
      ),
      await repository.verifyCode(
        channel: RecoveryChannel.email,
        code: '123456',
      ),
      await repository.savePassword('Clave-segura1'),
      await repository.saveAddress(const FiscalAddress()),
    ];

    for (final reply in replies) {
      expect(reply, isA<RecoveryFailed<Object?>>());
      final failure = (reply as RecoveryFailed<Object?>).failure;
      expect(failure, isA<UnknownFailure>());
      expect(failure.message, isNotEmpty);
    }
  });
}
