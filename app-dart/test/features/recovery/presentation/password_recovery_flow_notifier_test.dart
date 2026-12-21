import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/password_reset_ticket.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/password_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_state.dart';
import 'package:seniat/features/recovery/presentation/recovery_identify_step.dart';
import 'package:seniat/features/recovery/presentation/recovery_outcome.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';

import '../../../support/captcha_gate_on.dart';
import '../../../support/tiny_png.dart';

class MockPasswordRecoveryRepository extends Mock
    implements PasswordRecoveryRepository {}

class MockCaptchaRepository extends Mock implements CaptchaRepository {}

/// Cuenta los `refresh()` fuera del notifier: `captchaProvider` es
/// `autoDispose` y una instancia nueva perderia el contador.
class _CaptchaSpy {
  int refreshCount = 0;
}

class _FakeCaptcha extends Captcha {
  _FakeCaptcha(this.spy);

  final _CaptchaSpy spy;

  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async => spy.refreshCount++;
}

const _ticket = PasswordResetTicket(token: 'r', username: 'jperez');

CodeDelivery _delivery(RecoveryChannel channel, {int? resendsLeft = 3}) =>
    CodeDelivery(
      channel: channel,
      destination: channel == RecoveryChannel.email
          ? 'vic********@gmail.com'
          : '0414*****34',
      resendsLeft: resendsLeft,
    );

void main() {
  late MockPasswordRecoveryRepository repository;
  late MockCaptchaRepository captchaRepository;
  late _CaptchaSpy captcha;
  late ProviderContainer container;

  setUpAll(() {
    registerFallbackValue(RecoveryChannel.sms);
  });

  setUp(() async {
    repository = MockPasswordRecoveryRepository();
    captchaRepository = MockCaptchaRepository();
    captcha = _CaptchaSpy();
    container = ProviderContainer(
      overrides: [
        passwordRecoveryRepositoryProvider.overrideWithValue(repository),
        captchaRepositoryProvider.overrideWithValue(captchaRepository),
        captchaProvider.overrideWith(() => _FakeCaptcha(captcha)),
        // Encendido: estos tests recorren el paso con el captcha. El camino
        // sin aviso tiene su grupo.
        captchaGateProvider.overrideWith(CaptchaGateOn.new),
      ],
    );
    addTearDown(container.dispose);
    // La pantalla lo observa mientras esta montada; aca lo hace el test.
    container.listen(captchaProvider, (_, _) {});
    await container.read(captchaProvider.future);
    container.read(passwordRecoveryFlowProvider.notifier).start();

    when(
      () => captchaRepository.verifyCaptcha(
        token: any(named: 'token'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => const Success(true));
  });

  PasswordRecoveryFlow flow() =>
      container.read(passwordRecoveryFlowProvider.notifier);
  PasswordRecoveryFlowState state() => container.read(
    passwordRecoveryFlowProvider,
  );

  void stubIdentify(RecoveryReply<PasswordRecoveryStart> reply) => when(
    () => repository.identify(
      username: any(named: 'username'),
      captchaToken: any(named: 'captchaToken'),
    ),
  ).thenAnswer((_) async => reply);

  void stubSend(RecoveryReply<CodeDelivery> Function(RecoveryChannel) reply) =>
      when(
        () => repository.sendCode(
          token: any(named: 'token'),
          channel: any(named: 'channel'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (invocation) async =>
            reply(invocation.namedArguments[#channel] as RecoveryChannel),
      );

  Future<RecoveryOutcome> identifyDemo() =>
      flow().identify(username: ' msalas1985 ', captchaCode: 'GYQ8JZ');

  Future<void> identified() async {
    stubIdentify(
      const RecoveryOk(
        PasswordRecoveryStart(
          token: 't1',
          maskedEmail: 'vic********@gmail.com',
          maskedPhone: '0414*****34',
        ),
      ),
    );
    await identifyDemo();
  }

  group('from the profile', () {
    const account = 'msalas1985';

    test('identify keeps the username, trimmed', () async {
      stubIdentify(
        const RecoveryOk(PasswordRecoveryStart(token: 't1', maskedEmail: 'e')),
      );

      await identifyDemo();
      expect(state().username, 'msalas1985');
    });

    test('identify keeps the session account', () async {
      flow().start(account: account);
      await identified();

      expect(state().account, account);
      expect(state().fromSession, isTrue);
      expect(state().token, 't1');
    });

    test('restart keeps the account and forgets the rest', () async {
      flow().start(account: account);
      await identified();
      flow().restart();

      expect(state(), const PasswordRecoveryFlowState(account: account));
    });

    test('start without an account is the login recovery', () {
      flow()
        ..start(account: account)
        ..start();

      expect(state().fromSession, isFalse);
    });
  });

  group('company password', () {
    test('a company user is identified like a person', () async {
      flow().start(forCompany: true);
      stubIdentify(
        const RecoveryOk(
          PasswordRecoveryStart(
            token: 't1',
            maskedEmail: 'in*****@horizonte.com.ve',
          ),
        ),
      );

      final outcome = await flow().identify(
        username: 'horizonte01',
        captchaCode: 'GYQ8JZ',
      );

      expect(outcome, isA<RecoveryProceed>());
      expect(state().forCompany, isTrue);
      expect(state().username, 'horizonte01');
      expect(state().maskedEmail, 'in*****@horizonte.com.ve');
    });

    test('restart keeps the company mode and forgets the rest', () async {
      flow().start(forCompany: true);
      await identified();
      flow().restart();

      expect(state(), const PasswordRecoveryFlowState(forCompany: true));
    });
  });

  group('from the personal login of a company', () {
    // Lo lee «Recuperar mis datos» para abrir sin captcha.
    test('keeps the company session through identify and restart', () async {
      flow().start(companySessionToken: 'legal-1');
      await identified();
      expect(state().companySessionToken, 'legal-1');

      flow().restart();
      expect(state().companySessionToken, 'legal-1');
    });
  });

  group('identify', () {
    test('a blank username stays without calling', () async {
      final outcome = await flow().identify(
        username: '   ',
        captchaCode: 'GYQ8JZ',
      );

      expect(
        outcome,
        isA<RecoveryStay>().having(
          (o) => o.message,
          'message',
          RecoveryIdentifyStep.missingUsernameMessage,
        ),
      );
      verifyNever(
        () => repository.identify(
          username: any(named: 'username'),
          captchaToken: any(named: 'captchaToken'),
        ),
      );
    });

    test('identify keeps the token and both masks', () async {
      await identified();

      expect(state().token, 't1');
      expect(state().maskedEmail, 'vic********@gmail.com');
      expect(state().maskedPhone, '0414*****34');
      expect(captcha.refreshCount, 1);
      verify(
        () => repository.identify(
          username: 'msalas1985',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
    });

    // Desde el 2026-12-04 `identify` no responde «sin contacto»: abre una
    // sesion senuelo. Si un ambiente viejo lo mandara, ya no es un fin: se
    // queda en la pantalla con el texto del servidor.
    test('a no-contact rejection at identify is no longer an end', () async {
      const message =
          'No hay un medio de contacto registrado para enviarle el código. '
          'Dirígete al canal asistido.';
      stubIdentify(
        const RecoveryRejected(RecoveryRejection.noContact, message),
      );

      final outcome = await identifyDemo();

      expect(
        outcome,
        isA<RecoveryStay>().having((o) => o.message, 'message', message),
      );
    });

    test('identifying again forgets the previous destinations', () async {
      await identified();
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      await flow().sendCode(RecoveryChannel.sms);
      stubIdentify(
        const RecoveryOk(
          PasswordRecoveryStart(
            token: 't2',
            maskedEmail: 'val********@correo.com',
          ),
        ),
      );

      await identifyDemo();

      expect(state().token, 't2');
      expect(state().maskedEmail, 'val********@correo.com');
      expect(state().maskedPhone, isNull);
      expect(state().delivery, isNull);
    });

    test('an unknown document stays with the server text', () async {
      stubIdentify(
        const RecoveryRejected(
          RecoveryRejection.documentNotFound,
          'Documento no encontrado.',
        ),
      );

      expect(
        await identifyDemo(),
        isA<RecoveryStay>().having(
          (o) => o.message,
          'message',
          'Documento no encontrado.',
        ),
      );
    });
  });

  group('code', () {
    setUp(identified);

    test('verifyCode uses the channel of the last send', () async {
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      when(
        () => repository.verifyCode(
          token: any(named: 'token'),
          channel: any(named: 'channel'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const RecoveryOk(_ticket));

      await flow().sendCode(RecoveryChannel.email);
      await flow().sendCode(RecoveryChannel.sms);
      final outcome = await flow().verifyCode('123456');

      expect(outcome, isA<RecoveryProceed>());
      expect(state().resetToken, 'r');
      expect(state().username, 'jperez');
      verify(
        () => repository.verifyCode(
          token: 't1',
          channel: RecoveryChannel.sms,
          code: '123456',
        ),
      ).called(1);
    });

    test('resendCode without resends left stays without calling', () async {
      stubSend((channel) => RecoveryOk(_delivery(channel, resendsLeft: 0)));
      await flow().sendCode(RecoveryChannel.email);

      final outcome = await flow().resendCode();

      expect(
        outcome,
        isA<RecoveryStay>()
            .having(
              (o) => o.message,
              'message',
              PasswordRecoveryFlow.noResendsLeftMessage,
            )
            .having((o) => o.reason, 'reason', RecoveryRejection.tooManyCodes),
      );
      verify(
        () => repository.sendCode(
          token: any(named: 'token'),
          channel: any(named: 'channel'),
        ),
      ).called(1);
    });

    test('resendCode repeats the channel of the last send', () async {
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      await flow().sendCode(RecoveryChannel.sms);

      expect(await flow().resendCode(), isA<RecoveryProceed>());
      verify(
        () => repository.sendCode(token: 't1', channel: RecoveryChannel.sms),
      ).called(2);
    });

    test('resendCode at the cap stays', () async {
      const message =
          'Ya solicitó el máximo de códigos para esta recuperación. Comience '
          'de nuevo.';
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      await flow().sendCode(RecoveryChannel.email);
      stubSend(
        (_) => const RecoveryRejected(RecoveryRejection.tooManyCodes, message),
      );

      expect(
        await flow().resendCode(),
        isA<RecoveryStay>().having((o) => o.message, 'message', message),
      );
    });

    test('sendCode at the cap ends', () async {
      const message =
          'Ya solicitó el máximo de códigos para esta recuperación. Comience '
          'de nuevo.';
      stubSend(
        (_) => const RecoveryRejected(RecoveryRejection.tooManyCodes, message),
      );

      expect(
        await flow().sendCode(RecoveryChannel.sms),
        isA<RecoveryStop>().having(
          (o) => o.end,
          'end',
          RecoveryEnd.tooManyCodes,
        ),
      );
    });
  });

  group('captcha del reenvio (2026-11-30)', () {
    setUp(identified);

    test('the first send goes without captcha; after it, every send needs '
        'one', () async {
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      expect(flow().sendNeedsCaptcha, isFalse);

      await flow().sendCode(RecoveryChannel.email);

      expect(flow().sendNeedsCaptcha, isTrue);
      expect(flow().canResend, isTrue);
      // Sin `captchaToken`: mocktail compara el omitido con `null`.
      verify(
        () => repository.sendCode(token: 't1', channel: RecoveryChannel.email),
      ).called(1);
    });

    test(
      'a failed first send still leaves the next one without captcha',
      () async {
        stubSend(
          (_) => const RecoveryRejected(
            RecoveryRejection.waitBeforeResend,
            'Espere un momento antes de solicitar otro código.',
          ),
        );

        await flow().sendCode(RecoveryChannel.email);

        expect(flow().sendNeedsCaptcha, isFalse);
      },
    );

    test(
      'resendCode checks the captcha, sends its token and refreshes it',
      () async {
        stubSend((channel) => RecoveryOk(_delivery(channel)));
        await flow().sendCode(RecoveryChannel.sms);
        // El paso 1 ya verifico su propio captcha.
        clearInteractions(captchaRepository);
        final refreshesBefore = captcha.refreshCount;

        final outcome = await flow().resendCode(captchaCode: 'GYQ8JZ');

        expect(outcome, isA<RecoveryProceed>());
        verify(
          () => captchaRepository.verifyCaptcha(
            token: 'captcha-1',
            code: 'GYQ8JZ',
          ),
        ).called(1);
        verify(
          () => repository.sendCode(
            token: 't1',
            channel: RecoveryChannel.sms,
            captchaToken: 'captcha-1',
          ),
        ).called(1);
        expect(captcha.refreshCount, refreshesBefore + 1);
      },
    );

    test('the other channel after a send carries the captcha too', () async {
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      await flow().sendCode(RecoveryChannel.email);

      await flow().sendCode(RecoveryChannel.sms, captchaCode: 'GYQ8JZ');

      verify(
        () => repository.sendCode(
          token: 't1',
          channel: RecoveryChannel.sms,
          captchaToken: 'captcha-1',
        ),
      ).called(1);
      expect(state().delivery!.channel, RecoveryChannel.sms);
    });

    test('a wrong captcha stays without sending', () async {
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      await flow().sendCode(RecoveryChannel.email);
      when(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(false));

      final outcome = await flow().resendCode(captchaCode: 'XXXXXX');

      expect(
        outcome,
        isA<RecoveryStay>()
            .having(
              (o) => o.message,
              'message',
              RecoveryIdentifyStep.wrongCaptchaMessage,
            )
            .having((o) => o.reason, 'reason', RecoveryRejection.captcha),
      );
      verify(
        () => repository.sendCode(
          token: any(named: 'token'),
          channel: any(named: 'channel'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).called(1);
    });

    test('CAPTCHA_REQUIRED stays to ask for the captcha', () async {
      stubSend(
        (_) => const RecoveryRejected(
          RecoveryRejection.captchaRequired,
          'Por seguridad, debe completar el captcha para continuar.',
          captchaRequired: true,
        ),
      );

      final outcome = await flow().sendCode(RecoveryChannel.email);

      expect(
        outcome,
        isA<RecoveryStay>().having(
          (o) => o.reason,
          'reason',
          RecoveryRejection.captchaRequired,
        ),
      );
    });

    test('the 503 of the captcha service keeps the challenge', () async {
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      await flow().sendCode(RecoveryChannel.email);
      final refreshesBefore = captcha.refreshCount;
      stubSend(
        (_) => const RecoveryFailed(
          ServerFailure(
            statusCode: 503,
            code: RiskCaptcha.unavailableCode,
            message: 'El servicio del captcha no responde.',
          ),
        ),
      );

      await flow().resendCode(captchaCode: 'GYQ8JZ');

      expect(captcha.refreshCount, refreshesBefore);
    });
  });

  group('password', () {
    // Identificado, con el codigo enviado y acertado: el permiso ya esta.
    setUp(() async {
      await identified();
      stubSend((channel) => RecoveryOk(_delivery(channel)));
      when(
        () => repository.verifyCode(
          token: any(named: 'token'),
          channel: any(named: 'channel'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const RecoveryOk(_ticket));
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode('123456');
    });

    test('changePassword uses the reset token', () async {
      when(
        () => repository.changePassword(
          resetToken: any(named: 'resetToken'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const RecoveryOk(null));

      expect(await flow().changePassword('Abc_1235'), isA<RecoveryProceed>());
      verify(
        () => repository.changePassword(resetToken: 'r', password: 'Abc_1235'),
      ).called(1);
    });

    test('a diverged write ends at the assisted channel', () async {
      const message =
          'No se pudo completar el cambio de contraseña. Dirígete al canal '
          'asistido.';
      when(
        () => repository.changePassword(
          resetToken: any(named: 'resetToken'),
          password: any(named: 'password'),
        ),
      ).thenAnswer(
        (_) async => const RecoveryRejected(
          RecoveryRejection.credentialsDiverged,
          message,
        ),
      );

      expect(
        await flow().changePassword('Abc_1235'),
        isA<RecoveryStop>()
            .having((o) => o.end, 'end', RecoveryEnd.assistedChannel)
            .having((o) => o.message, 'message', message),
      );
    });

    test('reset forgets the reset token and the user', () async {
      flow().reset();

      expect(state(), const PasswordRecoveryFlowState());
    });
  });

  group('captcha por riesgo (2026-11-23)', () {
    late ProviderContainer plain;

    setUp(() {
      // Sin el aviso encendido: el camino por defecto.
      plain = ProviderContainer(
        overrides: [
          passwordRecoveryRepositoryProvider.overrideWithValue(repository),
          captchaRepositoryProvider.overrideWithValue(captchaRepository),
          captchaProvider.overrideWith(() => _FakeCaptcha(captcha)),
        ],
      );
      addTearDown(plain.dispose);
      plain.read(passwordRecoveryFlowProvider.notifier).start();
    });

    Future<RecoveryOutcome> identifyPlain() => plain
        .read(passwordRecoveryFlowProvider.notifier)
        .identify(username: 'msalas1985', captchaCode: '');

    test('without the gate it neither checks nor sends a captcha', () async {
      stubIdentify(
        const RecoveryOk(PasswordRecoveryStart(token: 't1', maskedEmail: 'e')),
      );

      await identifyPlain();

      verify(() => repository.identify(username: 'msalas1985')).called(1);
      verifyNever(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      );
      expect(captcha.refreshCount, 0);
    });

    test('a reply with captchaRequired turns the gate on', () async {
      stubIdentify(
        const RecoveryRejected(
          RecoveryRejection.documentNotFound,
          'Nombre de usuario no encontrado.',
          captchaRequired: true,
        ),
      );

      await identifyPlain();

      expect(plain.read(captchaGateProvider), isTrue);
    });

    test('CAPTCHA_REQUIRED stays with the app text and turns the gate '
        'on', () async {
      stubIdentify(
        const RecoveryRejected(
          RecoveryRejection.captchaRequired,
          'Por seguridad, debe completar el captcha para continuar.',
        ),
      );

      final outcome = await identifyPlain();

      expect(
        outcome,
        isA<RecoveryStay>()
            .having((o) => o.message, 'message', RiskCaptcha.requiredMessage)
            .having(
              (o) => o.reason,
              'reason',
              RecoveryRejection.captchaRequired,
            ),
      );
      expect(plain.read(captchaGateProvider), isTrue);
    });

    test('with the gate, the 503 that keeps the token does not refresh '
        'it', () async {
      stubIdentify(
        const RecoveryFailed(
          ServerFailure(
            statusCode: 503,
            message: RiskCaptcha.riskUnavailableMessage,
            code: RiskCaptcha.riskUnavailableCode,
          ),
        ),
      );

      final outcome = await identifyDemo();

      verify(
        () => repository.identify(
          username: 'msalas1985',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
      expect(captcha.refreshCount, 0);
      expect(
        outcome,
        isA<RecoveryStay>().having(
          (o) => o.message,
          'message',
          RiskCaptcha.riskUnavailableMessage,
        ),
      );
    });
  });
}
