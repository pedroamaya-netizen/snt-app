import 'dart:typed_data';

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
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/onboarding/data/fake_new_person_repository.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';

class _MockCaptcha extends Mock implements CaptchaRepository {}

class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: Uint8List(0));

  @override
  Future<void> refresh() async {}
}

/// Proceso de demo con desenlaces que el test elige.
class _NewPerson extends FakeNewPersonRepository {
  _NewPerson() : super(latency: Duration.zero);

  final List<NewPersonCompletion> completions = [];
  NewPersonCompletion settled = const NewPersonCompleted();

  /// Si no es `null`, la apertura falla con esto.
  Failure? openFailure;

  /// Captcha de la ultima apertura.
  String? lastCaptchaToken;

  /// Si no es `null`, la revision del usuario falla con esto.
  Failure? usernameFailure;

  @override
  Future<Result<UsernameCheck>> checkUsername({
    required String sessionToken,
    required String username,
  }) async {
    final failure = usernameFailure;
    if (failure != null) return Error(failure);
    return super.checkUsername(sessionToken: sessionToken, username: username);
  }

  @override
  Future<Result<NewPersonOpening>> open({
    required IdentityDocument document,
    String? captchaToken,
  }) async {
    lastCaptchaToken = captchaToken;
    final failure = openFailure;
    if (failure != null) return Error(failure);
    return super.open(document: document, captchaToken: captchaToken);
  }

  NewPersonRegistration registration = const NewPersonRegistrationSaved();
  String? lastNationality;

  @override
  Future<Result<NewPersonRegistration>> register({
    required String sessionToken,
    required FiscalAddress address,
    String? nationalityCode,
    PersonalData? personalData,
  }) async {
    await super.register(
      sessionToken: sessionToken,
      address: address,
      nationalityCode: nationalityCode,
      personalData: personalData,
    );
    lastNationality = nationalityCode;
    return Success(registration);
  }

  @override
  Future<NewPersonCompletion> complete({
    required String sessionToken,
    required String password,
    required String username,
  }) async {
    calls.add('complete');
    return completions.isEmpty
        ? const NewPersonCompleted(
            rif: FakeNewPersonRepository.demoRif,
            session: FakeNewPersonRepository.demoSession,
          )
        : completions.removeAt(0);
  }

  @override
  Future<NewPersonCompletion> settle(String sessionToken) async {
    calls.add('settle');
    return settled;
  }
}

void main() {
  late ProviderContainer container;
  late _NewPerson repository;
  late _MockCaptcha captcha;

  setUp(() async {
    repository = _NewPerson();
    captcha = _MockCaptcha();
    when(
      () => captcha.verifyCaptcha(
        token: any(named: 'token'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => const Success(true));
    container = ProviderContainer(
      overrides: [
        newPersonRepositoryProvider.overrideWithValue(repository),
        onboardingSessionRepositoryProvider.overrideWithValue(
          FakeOnboardingSessionRepository(latency: Duration.zero),
        ),
        captchaRepositoryProvider.overrideWithValue(captcha),
        captchaProvider.overrideWith(_ReadyCaptcha.new),
        demoTaxpayerUpdateRepositoryProvider.overrideWithValue(
          const DemoTaxpayerUpdateRepository(latency: Duration.zero),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(captchaProvider, (_, _) {});
    await container.read(captchaProvider.future);
  });

  Onboarding notifier() => container.read(onboardingProvider.notifier);
  OnboardingData data() => container.read(onboardingProvider);

  Future<SessionOpening> start(String letter, String number) {
    notifier()
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: letter, idNumber: number);
    return notifier().startNewAccount(
      document: IdentityDocument.fromParts(nationality: letter, number: number),
      captchaCode: 'ABC123',
    );
  }

  /// Abierto, con el domicilio ya registrado: lo que deja la revision.
  Future<void> atPassword() async {
    await start('V', '12345678');
    notifier().setAddress(const FiscalAddress(roadName: 'URDANETA'));
    expect(await notifier().submitAddress(), isA<Success<void>>());
  }

  group('apertura', () {
    test('adoptNewPersonSession keeps token and reference', () async {
      notifier()
        ..selectSituation(AccountSituation.newUser)
        ..setValidatedIdNumber(nationality: 'V', idNumber: '30111222')
        ..adoptNewPersonSession(
          NewPersonOpened(
            sessionToken: 'np-token-1',
            referenceCode: 'N-NP-ref-1',
            expiresAt: DateTime.utc(2026, 11, 30, 13),
          ),
        );

      expect(data().onboardingSession?.token, 'np-token-1');
      expect(
        data().onboardingSession?.expiresAt,
        DateTime.utc(2026, 11, 30, 13),
      );
      expect(
        await notifier().startProcessFaceCheck(
          IdentityDocument.fromParts(nationality: 'V', number: '30111222'),
        ),
        isA<Success<String>>(),
      );
      // La entrada ya abrio el proceso: no se abre otra vez.
      expect(repository.calls, ['face:N-NP-ref-1']);
    });

    test('una cedula nueva abre el proceso con su token', () async {
      expect(await start('V', '12345678'), isA<SessionOpened>());
      expect(data().onboardingSession?.token, 'fake-new-person');
      expect(repository.calls, ['open:V-12345678']);
    });

    test('una cedula E tambien abre', () async {
      expect(await start('E', '81234567'), isA<SessionOpened>());
      expect(repository.calls, ['open:E-81234567']);
    });

    test('con RIF y usuario ofrece reactivar', () async {
      expect(await start('V', '11111111'), isA<SessionAlreadyRegistered>());
      expect(data().onboardingSession, isNull);
    });

    test('sin el aviso no verifica ni manda captcha', () async {
      expect(await start('V', '12345678'), isA<SessionOpened>());

      expect(repository.lastCaptchaToken, isNull);
      verifyNever(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      );
    });

    test('con el aviso verifica y manda el captcha', () async {
      container.read(captchaGateProvider.notifier).require();

      expect(await start('V', '12345678'), isA<SessionOpened>());

      expect(repository.lastCaptchaToken, 'cap-1');
      verify(
        () => captcha.verifyCaptcha(token: 'cap-1', code: 'ABC123'),
      ).called(1);
    });

    test('un error con captchaRequired enciende el aviso', () async {
      repository.openFailure = const ValidationFailure(
        message: 'Tiene una inscripción en curso.',
        captchaRequired: true,
      );

      expect(await start('V', '12345678'), isA<SessionOpeningFailed>());
      expect(container.read(captchaGateProvider), isTrue);
    });

    test('con RIF y sin cuenta abre normal (2026-11-11)', () async {
      // El backend ya no responde 409 al abrir: el RIF aparece al registrar.
      expect(await start('V', '22222222'), isA<SessionOpened>());
      expect(notifier().hasRifWithoutAccount, isFalse);
    });
  });

  group('rostro', () {
    test('sin proceso abierto no crea la verificacion', () async {
      final result = await notifier().startProcessFaceCheck(
        IdentityDocument.fromParts(nationality: 'V', number: '1'),
      );
      expect(result, isA<Error<String>>());
      expect(repository.calls, isEmpty);
    });

    test('la verificacion usa la referencia del proceso', () async {
      await start('V', '12345678');
      await notifier().startProcessFaceCheck(
        IdentityDocument.fromParts(nationality: 'V', number: '12345678'),
      );
      expect(repository.calls.last, 'face:N-NP-fake');
    });

    test('la identidad confirmada deja el nombre del proveedor', () async {
      await start('V', '12345678');
      await notifier().checkProcessIdentity();
      expect(data().identity?.fullName, FakeNewPersonRepository.demoName);
    });
  });

  group('registro', () {
    test('una V no manda nacionalidad', () async {
      await atPassword();
      expect(repository.lastNationality, isNull);
      expect(data().addressConfirmed, isTrue);
    });

    test('los datos personales viajan en el registro', () async {
      final personal = PersonalData(
        firstName: 'Ana',
        firstSurname: 'Pérez',
        birthDate: DateTime(1990, 2, 28),
        sex: Sex.female,
        maritalStatus: MaritalStatus.single,
      );
      await start('V', '12345678');
      notifier()
        ..setPersonalData(personal)
        ..setAddress(const FiscalAddress(roadName: 'URDANETA'));
      await notifier().submitAddress();

      expect(repository.lastPersonalData, personal);
    });

    test(
      'cambiar los datos personales deja el registro por reenviar',
      () async {
        await atPassword();
        notifier().setPersonalData(
          PersonalData(
            firstName: 'Ana',
            firstSurname: 'Pérez',
            birthDate: DateTime(1990, 2, 28),
            sex: Sex.female,
            maritalStatus: MaritalStatus.single,
          ),
        );
        expect(data().addressConfirmed, isFalse);
      },
    );

    test('una E manda el pais elegido', () async {
      await start('E', '81234567');
      notifier()
        ..setNationalityCountry(
          const CatalogOption(code: 'CO', label: 'COLOMBIA'),
        )
        ..setAddress(const FiscalAddress(roadName: 'URDANETA'));
      await notifier().submitAddress();
      expect(repository.lastNationality, 'CO');
    });

    test(
      'un RIF sin cuenta del registro deja ese RIF para el cierre',
      () async {
        repository.registration = const NewPersonRegistrationRifWithoutAccount(
          FakeNewPersonRepository.rifWithoutAccountRif,
        );
        await atPassword();
        expect(notifier().hasRifWithoutAccount, isTrue);
        expect(data().pendingRif, FakeNewPersonRepository.rifWithoutAccountRif);
        expect(data().addressConfirmed, isTrue);
      },
    );

    test(
      'al SAIME le falta un dato: lo anota y no confirma el domicilio',
      () async {
        repository.registration =
            const NewPersonRegistrationMissingPersonalData('birthDate');
        await start('V', '12345678');
        notifier().setAddress(const FiscalAddress(roadName: 'URDANETA'));

        expect(await notifier().submitAddress(), isA<Success<void>>());
        expect(notifier().needsPersonalData, isTrue);
        expect(data().missingPersonalField, 'birthDate');
        expect(data().addressConfirmed, isFalse);

        // Con los datos, el mismo domicilio se reenvia y queda confirmado.
        repository.registration = const NewPersonRegistrationSaved();
        await notifier().submitAddress();
        expect(notifier().needsPersonalData, isFalse);
        expect(data().addressConfirmed, isTrue);
      },
    );

    test(
      'un contacto nuevo despues del domicilio lo deja por reenviar',
      () async {
        await atPassword();
        await notifier().requestContactCode(
          VerificationChannel.email,
          'otro@correo.com',
        );
        await notifier().validateContactCode(
          VerificationChannel.email,
          FakeOnboardingSessionRepository.demoCode,
        );
        expect(data().addressConfirmed, isFalse);
      },
    );
  });

  group('cierre', () {
    test('guarda el RIF asignado y devuelve la sesion', () async {
      await atPassword();
      final outcome = await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );

      expect(outcome, isA<NewPersonCompleted>());
      expect(data().assignedRif, FakeNewPersonRepository.demoRif);
    });

    test('revisa el usuario con el token del proceso', () async {
      await atPassword();

      expect(await notifier().checkUsername('msalas85'), isA<UsernameFree>());
      expect(
        ((await notifier().checkUsername('msalas1985'))! as UsernameRejected)
            .reason,
        UsernameRejection.taken,
      );
      expect(repository.calls, contains('username:fake-new-person:msalas85'));
    });

    test('sin proceso abierto, o si la consulta falla, no opina', () async {
      expect(await notifier().checkUsername('msalas85'), isNull);

      await atPassword();
      repository.usernameFailure = const NetworkFailure();
      expect(await notifier().checkUsername('msalas85'), isNull);
    });

    test('con el RIF ya asignado no vuelve a cerrar', () async {
      await atPassword();
      await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );
      await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );
      expect(repository.calls.where((c) => c == 'complete'), hasLength(1));
    });

    test('un registro vencido se reenvia y se vuelve a cerrar', () async {
      await atPassword();
      repository.completions.add(
        const NewPersonAddressStale('Su correo o su teléfono cambió.'),
      );

      final outcome = await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );

      expect(outcome, isA<NewPersonCompleted>());
      expect(
        repository.calls.where((c) => c.startsWith('register')),
        hasLength(2),
      );
    });

    test('un domicilio por reenviar se manda antes de cerrar', () async {
      await atPassword();
      notifier().setAddress(const FiscalAddress(roadName: 'OTRA'));

      await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );

      expect(repository.calls.sublist(repository.calls.length - 2), [
        'register:VE',
        'complete',
      ]);
    });

    test('tras un cierre incierto lee el estado antes de reintentar', () async {
      await atPassword();
      repository.completions.add(
        const NewPersonCompletionUncertain('No pudimos confirmar.'),
      );
      expect(
        await notifier().completeNewAccount(
          password: 'Abc_1234',
          username: 'msalas85',
        ),
        isA<NewPersonCompletionUncertain>(),
      );

      repository.settled = const NewPersonCompleted();
      final outcome = await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );

      expect(outcome, isA<NewPersonCompleted>());
      expect(repository.calls.last, 'settle');
    });

    test(
      'el RIF sin cuenta del registro reenviado no corta el cierre',
      () async {
        // READY_TO_REGISTER: `completion` crea solo la cuenta con la clave.
        await atPassword();
        repository.registration = const NewPersonRegistrationRifWithoutAccount(
          FakeNewPersonRepository.rifWithoutAccountRif,
        );
        notifier().setAddress(const FiscalAddress(roadName: 'OTRA'));

        final outcome = await notifier().completeNewAccount(
          password: 'Abc_1234',
          username: 'msalas85',
        );

        expect(outcome, isA<NewPersonCompleted>());
        expect(repository.calls.sublist(repository.calls.length - 2), [
          'register:VE',
          'complete',
        ]);
      },
    );

    test('si el estado dice que no se cerro, vuelve a cerrar', () async {
      await atPassword();
      repository.completions.add(
        const NewPersonCompletionUncertain('No pudimos confirmar.'),
      );
      await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );
      repository.settled = const NewPersonCompletionFailed(
        ValidationFailure(message: 'no se cerro'),
      );

      final outcome = await notifier().completeNewAccount(
        password: 'Abc_1234',
        username: 'msalas85',
      );

      expect(outcome, isA<NewPersonCompleted>());
      expect(repository.calls.sublist(repository.calls.length - 2), [
        'settle',
        'complete',
      ]);
    });

    test('reset olvida la referencia y la incertidumbre', () async {
      await atPassword();
      notifier().reset();
      final result = await notifier().startProcessFaceCheck(
        IdentityDocument.fromParts(nationality: 'V', number: '12345678'),
      );
      expect(result, isA<Error<String>>());
    });
  });
}
