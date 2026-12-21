import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

void main() {
  late FakeOnboardingSessionRepository fake;
  final document = IdentityDocument.fromParts(nationality: 'V', number: '1');

  setUp(() => fake = FakeOnboardingSessionRepository(latency: Duration.zero));

  Future<OnboardingSession> openVerified() async {
    await fake.open(document: document);
    final result = await fake.open(document: document);
    return (result as Success<OnboardingSession>).value;
  }

  Future<OtpChallenge> requestEmailCode(OnboardingSession session) async {
    final result = await fake.requestCode(
      sessionToken: session.token,
      channel: VerificationChannel.email,
      destination: 'a@b.com',
    );
    return (result as Success<OtpChallenge>).value;
  }

  test('la primera apertura de una cedula da 404; la segunda abre', () async {
    final first = await fake.open(document: document);
    expect(first.failureOrNull, isA<NotFoundFailure>());

    final session = await openVerified();
    expect(session.nextStep, OnboardingNextStep.confirmEmail);
  });

  test(
    'identificar la primera vez da 404; despues abre sin otro 404',
    () async {
      final first = await fake.identify(document: document);
      expect(first.failureOrNull, isA<NotFoundFailure>());

      final second = await fake.identify(document: document);
      expect((second as Success<IdentityLookup>).value.isRegistered, isFalse);

      final opened = await fake.open(document: document);
      expect(opened, isA<Success<OnboardingSession>>());
    },
  );

  test('la cedula registrada de la demo figura como inscrita', () async {
    final registered = IdentityDocument.fromParts(
      nationality: 'V',
      number: '11111111',
    );
    expect(registered.serial, FakeOnboardingSessionRepository.registeredSerial);

    final result = await fake.identify(document: registered);

    expect((result as Success<IdentityLookup>).value.isRegistered, isTrue);
  });

  test('SMS antes del correo se rechaza, como en el servidor', () async {
    final session = await openVerified();

    final result = await fake.requestCode(
      sessionToken: session.token,
      channel: VerificationChannel.sms,
      destination: '04141234567',
    );

    expect(result.failureOrNull, isA<ValidationFailure>());
  });

  test('un codigo errado deja reintentar con el mismo', () async {
    final session = await openVerified();
    final challenge = await requestEmailCode(session);
    expect(challenge.attemptsLeft, 3);

    await fake.validateCode(
      sessionToken: session.token,
      verificationId: challenge.verificationId,
      code: '000000',
    );
    final ok = await fake.validateCode(
      sessionToken: session.token,
      verificationId: challenge.verificationId,
      code: FakeOnboardingSessionRepository.demoCode,
    );
    expect(ok, isA<Success<OnboardingNextStep>>());
  });

  test('el codigo demo avanza; el tercer error consume el codigo', () async {
    final session = await openVerified();
    final challenge = await requestEmailCode(session);

    for (final left in const [2, 1, 0]) {
      final wrong = await fake.validateCode(
        sessionToken: session.token,
        verificationId: challenge.verificationId,
        code: '000000',
      );
      final failure = wrong.failureOrNull! as ValidationFailure;
      expect(failure.remainingAttempts, left);
      expect(failure.message, ContactOtp.wrongCodeMessage(left));
    }

    final again = await fake.validateCode(
      sessionToken: session.token,
      verificationId: challenge.verificationId,
      code: FakeOnboardingSessionRepository.demoCode,
    );
    expect(again.failureOrNull?.message, contains('ya no está activa'));

    final fresh = await requestEmailCode(session);
    final ok = await fake.validateCode(
      sessionToken: session.token,
      verificationId: fresh.verificationId,
      code: FakeOnboardingSessionRepository.demoCode,
    );
    expect(
      (ok as Success<OnboardingNextStep>).value,
      OnboardingNextStep.confirmPhone,
    );
  });

  test('pedir otro codigo anula el anterior del mismo canal', () async {
    final session = await openVerified();
    final first = await requestEmailCode(session);
    await requestEmailCode(session);

    final result = await fake.validateCode(
      sessionToken: session.token,
      verificationId: first.verificationId,
      code: FakeOnboardingSessionRepository.demoCode,
    );

    expect(result.failureOrNull?.message, contains('ya no está activa'));
  });

  test('reabrir conserva los contactos anotados', () async {
    final session = await openVerified();
    await requestEmailCode(session);

    final reopened = await fake.open(document: document);

    expect(
      (reopened as Success<OnboardingSession>).value.nextStep,
      OnboardingNextStep.confirmPhone,
    );
  });

  test('un token desconocido es una sesion vencida', () async {
    final result = await fake.requestCode(
      sessionToken: 'no-existe',
      channel: VerificationChannel.email,
      destination: 'a@b.com',
    );

    expect(isExpiredSession(result.failureOrNull!), isTrue);
  });
}
