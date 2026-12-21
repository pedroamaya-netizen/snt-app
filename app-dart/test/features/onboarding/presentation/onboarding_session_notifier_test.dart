import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';

class _MockSessions extends Mock implements OnboardingSessionRepository {}

class _MockCaptcha extends Mock implements CaptchaRepository {}

/// Desafio siempre listo, que cuenta cuantas veces se renovo.
class _ReadyCaptcha extends Captcha {
  static int refreshes = 0;

  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: Uint8List(0));

  @override
  Future<void> refresh() async => refreshes++;
}

const _session = OnboardingSession(
  token: 'tok-1',
  expiresAt: null,
  email: SessionContact(confirmed: false),
  phone: SessionContact(confirmed: false),
  nextStep: OnboardingNextStep.confirmEmail,
);

const _challenge = OtpChallenge(
  verificationId: '4821',
  channel: VerificationChannel.email,
  maskedDestination: '****@b.com',
  expiresAt: null,
);

void main() {
  late _MockSessions sessions;
  late _MockCaptcha captcha;
  late ProviderContainer container;
  final document = IdentityDocument.fromParts(nationality: 'V', number: '1');

  setUpAll(() {
    registerFallbackValue(document);
    registerFallbackValue(VerificationChannel.email);
  });

  setUp(() async {
    sessions = _MockSessions();
    captcha = _MockCaptcha();
    _ReadyCaptcha.refreshes = 0;
    container = ProviderContainer(
      overrides: [
        onboardingSessionRepositoryProvider.overrideWithValue(sessions),
        captchaRepositoryProvider.overrideWithValue(captcha),
        captchaProvider.overrideWith(_ReadyCaptcha.new),
      ],
    );
    addTearDown(container.dispose);
    // El captcha es autoDispose: se mantiene vivo como lo haria la pantalla.
    container.listen(captchaProvider, (_, _) {});
    await container.read(captchaProvider.future);
    when(
      () => captcha.verifyCaptcha(
        token: any(named: 'token'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => const Success(true));
  });

  Onboarding notifier() => container.read(onboardingProvider.notifier);

  void stubRequest(Result<OtpChallenge> Function() result) => when(
    () => sessions.requestCode(
      sessionToken: any(named: 'sessionToken'),
      channel: any(named: 'channel'),
      destination: any(named: 'destination'),
    ),
  ).thenAnswer((_) async => result());

  void stubValidate(Result<OnboardingNextStep> result) => when(
    () => sessions.validateCode(
      sessionToken: any(named: 'sessionToken'),
      verificationId: any(named: 'verificationId'),
      code: any(named: 'code'),
    ),
  ).thenAnswer((_) async => result);

  group('codigos', () {
    setUp(() async {
      notifier().debugSeed(
        (data) => data.copyWith(onboardingSession: _session),
      );
    });

    test('pedir el codigo guarda el contacto y el desafio', () async {
      stubRequest(() => const Success(_challenge));

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');

      final data = container.read(onboardingProvider);
      expect(data.email.value, 'a@b.com');
      expect(data.email.codeAccepted, isFalse);
      expect(data.emailChallenge?.verificationId, '4821');
      verify(
        () => sessions.requestCode(
          sessionToken: 'tok-1',
          channel: VerificationChannel.email,
          destination: 'a@b.com',
        ),
      ).called(1);
    });

    test(
      'reenviar reemplaza el desafio: el id viejo no vuelve a usarse',
      () async {
        var calls = 0;
        stubRequest(
          () => Success(
            OtpChallenge(
              verificationId: '${++calls}',
              channel: VerificationChannel.email,
              maskedDestination: 'x',
              expiresAt: null,
            ),
          ),
        );
        stubValidate(const Success(OnboardingNextStep.confirmPhone));

        await notifier().requestContactCode(
          VerificationChannel.email,
          'a@b.com',
        );
        await notifier().requestContactCode(
          VerificationChannel.email,
          'a@b.com',
        );
        await notifier().validateContactCode(
          VerificationChannel.email,
          '123456',
        );

        verify(
          () => sessions.validateCode(
            sessionToken: 'tok-1',
            verificationId: '2',
            code: '123456',
          ),
        ).called(1);
      },
    );

    test('validar bien marca codeAccepted y avanza el paso', () async {
      stubRequest(() => const Success(_challenge));
      stubValidate(const Success(OnboardingNextStep.confirmPhone));

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      final result = await notifier().validateContactCode(
        VerificationChannel.email,
        '123456',
      );

      final data = container.read(onboardingProvider);
      expect(result.isSuccess, isTrue);
      expect(data.email.codeAccepted, isTrue);
      expect(data.phone.codeAccepted, isFalse);
      expect(data.emailChallenge, isNull);
      expect(
        data.onboardingSession?.nextStep,
        OnboardingNextStep.confirmPhone,
      );
    });

    test('el telefono usa su propio desafio', () async {
      stubRequest(
        () => const Success(
          OtpChallenge(
            verificationId: '99',
            channel: VerificationChannel.sms,
            maskedDestination: '*********567',
            expiresAt: null,
          ),
        ),
      );
      stubValidate(const Success(OnboardingNextStep.readyToRegister));

      await notifier().requestContactCode(
        VerificationChannel.sms,
        '04141234567',
      );
      await notifier().validateContactCode(VerificationChannel.sms, '123456');

      final data = container.read(onboardingProvider);
      expect(data.phone.value, '04141234567');
      expect(data.phone.codeAccepted, isTrue);
      expect(data.email.codeAccepted, isFalse);
      verify(
        () => sessions.validateCode(
          sessionToken: 'tok-1',
          verificationId: '99',
          code: '123456',
        ),
      ).called(1);
    });

    test('un codigo errado con intentos conserva el desafio', () async {
      stubRequest(() => const Success(_challenge));
      stubValidate(
        const Error(
          ValidationFailure(
            code: ContactOtp.invalidCode,
            remainingAttempts: 2,
          ),
        ),
      );

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      await notifier().validateContactCode(VerificationChannel.email, '000000');

      final pending = container.read(onboardingProvider).emailChallenge;
      expect(pending?.verificationId, _challenge.verificationId);
      expect(pending?.attemptsLeft, 2);

      // El segundo intento va con el mismo verificationId.
      stubValidate(const Success(OnboardingNextStep.confirmPhone));
      final retry = await notifier().validateContactCode(
        VerificationChannel.email,
        '123456',
      );
      expect(retry, isA<Success<void>>());
      verify(
        () => sessions.validateCode(
          sessionToken: 'tok-1',
          verificationId: _challenge.verificationId,
          code: '123456',
        ),
      ).called(1);
    });

    test('el tercer error y el vencido descartan el desafio', () async {
      for (final failure in const [
        ValidationFailure(
          code: ContactOtp.invalidCode,
          remainingAttempts: 0,
        ),
        ValidationFailure(code: 'OTP_EXPIRED'),
      ]) {
        stubRequest(() => const Success(_challenge));
        stubValidate(Error(failure));
        await notifier().requestContactCode(
          VerificationChannel.email,
          'a@b.com',
        );
        await notifier().validateContactCode(
          VerificationChannel.email,
          '000000',
        );

        expect(
          container.read(onboardingProvider).emailChallenge,
          isNull,
          reason: failure.code,
        );
      }
    });

    test('el 503 del contador conserva el desafio', () async {
      stubRequest(() => const Success(_challenge));
      stubValidate(
        const Error(
          ServerFailure(statusCode: 503, code: ContactOtp.unavailableCode),
        ),
      );

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      await notifier().validateContactCode(VerificationChannel.email, '123456');

      expect(container.read(onboardingProvider).emailChallenge, _challenge);
    });

    test('un rechazo sin code (ambiente viejo) consume el desafio', () async {
      stubRequest(() => const Success(_challenge));
      stubValidate(
        const Error(ValidationFailure(message: 'El código es incorrecto.')),
      );

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      final result = await notifier().validateContactCode(
        VerificationChannel.email,
        '000000',
      );

      final data = container.read(onboardingProvider);
      expect(result.failureOrNull?.message, 'El código es incorrecto.');
      expect(data.emailChallenge, isNull);
      expect(data.email.codeAccepted, isFalse);
    });

    test('sin respuesta del servidor el desafio se conserva', () async {
      stubRequest(() => const Success(_challenge));
      stubValidate(const Error(NetworkFailure()));

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      await notifier().validateContactCode(VerificationChannel.email, '123456');

      // Sin red el codigo pudo no llegar: se puede volver a enviar el mismo.
      expect(container.read(onboardingProvider).emailChallenge, _challenge);

      stubValidate(const Success(OnboardingNextStep.confirmPhone));
      final retry = await notifier().validateContactCode(
        VerificationChannel.email,
        '123456',
      );
      expect(retry, isA<Success<void>>());
      expect(container.read(onboardingProvider).email.codeAccepted, isTrue);
    });

    test('validar sin desafio pendiente no llama al servidor', () async {
      final result = await notifier().validateContactCode(
        VerificationChannel.email,
        '123456',
      );

      expect(result.failureOrNull?.message, Onboarding.missingChallengeMessage);
      verifyNever(
        () => sessions.validateCode(
          sessionToken: any(named: 'sessionToken'),
          verificationId: any(named: 'verificationId'),
          code: any(named: 'code'),
        ),
      );
    });

    test('la disponibilidad se consulta con la sesion abierta', () async {
      when(
        () => sessions.availability(
          sessionToken: 'tok-1',
          channel: VerificationChannel.email,
          destination: 'a@b.com',
        ),
      ).thenAnswer((_) async => const Success(ContactAvailability.available()));

      final result = await notifier().checkContactAvailability(
        VerificationChannel.email,
        'a@b.com',
      );

      expect(
        (result as Success<ContactAvailability>).value.isAvailable,
        isTrue,
      );
    });
  });

  test('sin sesion, pedir un codigo no llama al servidor', () async {
    final result = await notifier().requestContactCode(
      VerificationChannel.email,
      'a@b.com',
    );

    expect(result.failureOrNull?.message, Onboarding.missingSessionMessage);
    verifyZeroInteractions(sessions);
  });
}
