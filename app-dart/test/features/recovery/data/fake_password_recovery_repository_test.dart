import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/recovery/data/fake_password_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

T _ok<T>(RecoveryReply<T> reply) => switch (reply) {
  RecoveryOk(:final value) => value,
  _ => throw StateError('se esperaba RecoveryOk y llego $reply'),
};

RecoveryRejection? _rejection(RecoveryReply<Object?> reply) => switch (reply) {
  RecoveryRejected(:final reason) => reason,
  _ => null,
};

void main() {
  late FakePasswordRecoveryRepository repository;

  setUp(
    () => repository = FakePasswordRecoveryRepository(delay: Duration.zero),
  );

  // Desde el 12/11 se identifica con el usuario, nunca con el RIF.
  Future<RecoveryReply<PasswordRecoveryStart>> identify(String username) =>
      repository.identify(username: username, captchaToken: 'captcha');

  group('captcha por riesgo (2026-11-23)', () {
    Future<RecoveryReply<PasswordRecoveryStart>> unknown([String? captcha]) =>
        repository.identify(username: 'nadie', captchaToken: captcha);

    test('identifies without a captcha', () async {
      final start = await repository.identify(
        username: FakePasswordRecoveryRepository.demoUser,
      );
      expect(start, isA<RecoveryOk<PasswordRecoveryStart>>());
    });

    // El `200` del senuelo no puede avisar con `captchaRequired`: el
    // tercer intento sin captcha es el que se rechaza.
    test('after two unknown users the captcha is required', () async {
      expect(await unknown(), isA<RecoveryOk<PasswordRecoveryStart>>());
      expect(await unknown(), isA<RecoveryOk<PasswordRecoveryStart>>());

      expect(_rejection(await unknown()), RecoveryRejection.captchaRequired);
      expect(
        await unknown('captcha'),
        isA<RecoveryOk<PasswordRecoveryStart>>(),
      );
    });
  });

  test('the demo user reaches a password change', () async {
    final start = _ok(
      await identify(FakePasswordRecoveryRepository.demoUser),
    );
    expect(start.maskedEmail, 'val********@correo.com');
    expect(start.maskedPhone, '0414*****67');

    final sent = _ok(
      await repository.sendCode(
        token: start.token,
        channel: RecoveryChannel.email,
      ),
    );
    expect(sent.destination, 'val********@correo.com');
    expect(sent.resendsLeft, 3);

    final ticket = _ok(
      await repository.verifyCode(
        token: start.token,
        channel: RecoveryChannel.email,
        code: FakePasswordRecoveryRepository.demoCode,
      ),
    );
    expect(ticket.username, FakePasswordRecoveryRepository.demoUser);

    expect(
      await repository.changePassword(
        resetToken: ticket.token,
        password: 'Abc_1235',
      ),
      isA<RecoveryOk<void>>(),
    );
  });

  test('the email-only user has no phone', () async {
    final start = _ok(
      await identify(FakePasswordRecoveryRepository.emailOnlyUser),
    );

    expect(start.maskedEmail, isNotNull);
    expect(start.maskedPhone, isNull);
  });

  group('sesion senuelo (backend, 2026-12-04)', () {
    test('any other user, a former no-contact one or a RIF, '
        'opens a session with both destinations', () async {
      for (final value in ['nadie99', 'sincontacto', 'V123456783']) {
        final start = _ok(await identify(value));
        expect(start.maskedEmail, FakePasswordRecoveryRepository.decoyEmail);
        expect(start.maskedPhone, FakePasswordRecoveryRepository.decoyPhone);
      }
    });

    test(
      'sends answer like a real session, to the decoy destination',
      () async {
        final start = _ok(await identify('nadie99'));

        final delivery = _ok(
          await repository.sendCode(
            token: start.token,
            channel: RecoveryChannel.sms,
          ),
        );

        expect(delivery.destination, FakePasswordRecoveryRepository.decoyPhone);
      },
    );

    test('never accepts a code, and the third try ends the session', () async {
      final start = _ok(await identify('nadie99'));
      Future<RecoveryReply<Object?>> verify() => repository.verifyCode(
        token: start.token,
        channel: RecoveryChannel.email,
        code: FakePasswordRecoveryRepository.demoCode,
      );

      final first = await verify();
      expect(_rejection(first), RecoveryRejection.wrongCode);
      expect((first as RecoveryRejected).remainingAttempts, 2);
      final second = await verify();
      expect((second as RecoveryRejected).message, contains('Le queda 1'));
      expect(_rejection(await verify()), RecoveryRejection.tooManyAttempts);
    });
  });

  test('resends run out after one send and three resends', () async {
    final start = _ok(
      await identify(FakePasswordRecoveryRepository.demoUser),
    );
    final left = <int?>[];
    for (var i = 0; i < 4; i++) {
      final sent = _ok(
        await repository.sendCode(
          token: start.token,
          channel: RecoveryChannel.sms,
          // Cada reenvio lleva captcha (backend, 2026-11-30).
          captchaToken: i == 0 ? null : 'captcha-$i',
        ),
      );
      left.add(sent.resendsLeft);
    }
    expect(left, [3, 2, 1, 0]);

    expect(
      _rejection(
        await repository.sendCode(
          token: start.token,
          channel: RecoveryChannel.sms,
          captchaToken: 'captcha-5',
        ),
      ),
      RecoveryRejection.tooManyCodes,
    );
  });

  test('a resend without captcha is rejected like the server does', () async {
    final start = _ok(
      await identify(FakePasswordRecoveryRepository.demoUser),
    );
    _ok(
      await repository.sendCode(
        token: start.token,
        channel: RecoveryChannel.email,
      ),
    );

    final reply = await repository.sendCode(
      token: start.token,
      channel: RecoveryChannel.sms,
    );

    expect(_rejection(reply), RecoveryRejection.captchaRequired);
    expect(reply.captchaRequired, isTrue);
  });

  test('a new session starts its sends from zero', () async {
    final first = _ok(
      await identify(FakePasswordRecoveryRepository.demoUser),
    );
    for (var i = 0; i < 4; i++) {
      await repository.sendCode(
        token: first.token,
        channel: RecoveryChannel.sms,
      );
    }

    final second = _ok(
      await identify(FakePasswordRecoveryRepository.demoUser),
    );
    final sent = _ok(
      await repository.sendCode(
        token: second.token,
        channel: RecoveryChannel.sms,
      ),
    );

    expect(sent.resendsLeft, 3);
  });

  test('a wrong code is correctable', () async {
    final start = _ok(
      await identify(FakePasswordRecoveryRepository.demoUser),
    );

    expect(
      _rejection(
        await repository.verifyCode(
          token: start.token,
          channel: RecoveryChannel.email,
          code: '000000',
        ),
      ),
      RecoveryRejection.wrongCode,
    );
  });

  test('the expired user expires at the password change', () async {
    final start = _ok(
      await identify(FakePasswordRecoveryRepository.expiredUser),
    );
    final ticket = _ok(
      await repository.verifyCode(
        token: start.token,
        channel: RecoveryChannel.email,
        code: FakePasswordRecoveryRepository.demoCode,
      ),
    );

    expect(
      _rejection(
        await repository.changePassword(
          resetToken: ticket.token,
          password: 'Abc_1235',
        ),
      ),
      RecoveryRejection.sessionExpired,
    );
  });

  test('the repeated password is rejected as the current one', () async {
    expect(
      _rejection(
        await repository.changePassword(
          resetToken: 'r',
          password: FakePasswordRecoveryRepository.demoRepeatedPassword,
        ),
      ),
      RecoveryRejection.sameAsCurrent,
    );
  });
}
