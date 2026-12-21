import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';
import 'package:seniat/features/onboarding/domain/registry_repository.dart';
import 'package:seniat/features/onboarding/presentation/identity_verification_providers.dart';
import 'package:seniat/features/onboarding/presentation/inscription_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';

/// Fuente del padron que responde lo que el test le pida.
class _ProfileSource implements TaxpayerProfileSource {
  _ProfileSource(this.response);

  Result<TaxpayerProfileDto> response;

  @override
  Future<Result<TaxpayerProfileDto>> me() async => response;

  /// Cuantas veces se descarto la cache.
  int invalidations = 0;

  @override
  void invalidate() => invalidations++;
}

/// Padron que responde lo que el test le pida y recuerda que se busco.
class _Registry implements RegistryRepository {
  Result<RegistryStatus> response = const Success(
    RegistryStatus.registered(taxpayerId: 32436195),
  );
  final searched = <String>[];

  @override
  Future<Result<RegistryStatus>> searchByRif(String rif) async {
    searched.add(rif);
    return response;
  }
}

/// Escrituras que responden lo que el test les pida y recuerdan lo recibido.
class _Updates implements TaxpayerUpdateRepository {
  Result<void> response = const Success(null);
  final addresses = <FiscalAddress>[];

  /// Lo que devuelve el padron como domicilio registrado.
  Result<FiscalAddress?> registered = const Success(null);

  int get calls => addresses.length;

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async => registered;

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async {
    addresses.add(address);
    return response;
  }
}

/// Las dos fuentes de escritura de demo, sin latencia.
List<Override> _demoWrites() => [
  taxpayerUpdateRepositoryProvider.overrideWithValue(
    const DemoTaxpayerUpdateRepository(latency: Duration.zero),
  ),
  demoTaxpayerUpdateRepositoryProvider.overrideWithValue(
    const DemoTaxpayerUpdateRepository(latency: Duration.zero),
  ),
];

/// SAIME que responde a la re-consulta lo que el test le pida.
class _Saime implements IdentityVerificationRepository {
  Result<FaceVerification> response = Success(_approved());
  final queried = <String>[];

  @override
  Future<Result<FaceVerification>> start(IdentityDocument document) =>
      throw UnimplementedError();

  @override
  Future<Result<FaceVerification>> status(String code) async {
    queried.add(code);
    return response;
  }
}

/// Verificacion cerrada y aprobada, con [identity] si SAIME la informo.
FaceVerification _approved({SaimeIdentity? identity}) => FaceVerification(
  code: 'saime-code',
  status: FaceVerificationStatus.closed,
  result: FaceVerificationResult.verified,
  rawStatus: 'Closed',
  rawResult: 'Verified',
  identity: identity,
);

void main() {
  late ProviderContainer container;

  setUp(() {
    // Las escrituras de demo sin latencia: las usan los `confirm*` y
    // `submitAddress`.
    container = ProviderContainer(overrides: _demoWrites());
    addTearDown(container.dispose);
  });

  Onboarding notifier() => container.read(onboardingProvider.notifier);

  /// Deja abierta la sesion de inscripcion, como "Verificar identidad".

  void seedSession() => notifier().debugSeed(
    (data) => data.copyWith(
      onboardingSession: const OnboardingSession(
        token: 'tok-1',

        expiresAt: null,

        email: SessionContact(confirmed: true),

        phone: SessionContact(confirmed: true),

        nextStep: OnboardingNextStep.readyToRegister,
      ),
    ),
  );
  OnboardingData data() => container.read(onboardingProvider);

  group('Onboarding', () {
    test('arranca vacio', () {
      expect(data().identity, isNull);
      expect(data().email.isVerified, isFalse);
      expect(data().phone.isVerified, isFalse);
      expect(data().biometricsEnabled, isFalse);
    });

    test('guardar un correo no lo marca verificado', () async {
      notifier().setEmail('alguien@ejemplo.test');

      expect(data().email.value, 'alguien@ejemplo.test');
      // Es la distincion que sostiene todo el paso: tener el dato y haberlo
      // confirmado son cosas distintas. Si setEmail marcara verificado, el
      // codigo OTP seria decorativo.
      expect(data().email.isVerified, isFalse);

      await notifier().confirmEmail();
      expect(data().email.isVerified, isTrue);
      expect(data().email.value, 'alguien@ejemplo.test');
    });

    test(
      'cambiar el correo despues de verificarlo lo desverifica',
      () async {
        notifier().setEmail('viejo@ejemplo.test');
        await notifier().confirmEmail();
        expect(data().email.isVerified, isTrue);

        notifier().setEmail('nuevo@ejemplo.test');

        // Si el correo nuevo heredara el "verificado" del anterior, alcanzaria
        // con confirmar una direccion cualquiera y despues cambiarla por la que
        // uno quiera: el paso entero seria evitable.
        expect(data().email.isVerified, isFalse);
      },
    );

    test('reset devuelve el flujo a cero', () async {
      notifier()
        ..selectProfile(AccountProfile.natural)
        ..setIdentity(OnboardingDemoSource.identity)
        ..setEmail('a@b.test');
      await notifier().confirmEmail();
      notifier().setBiometricsEnabled(enabled: true);

      notifier().reset();

      // Sin esto, salir y volver a entrar al flujo mostraria el correo y el
      // domicilio de la vez anterior.
      expect(data(), const OnboardingData());
    });
  });

  group('Onboarding · persona que opera la empresa con su sesion', () {
    test('arranca el flujo del usuario existente y recuerda la empresa', () {
      notifier().startAsCompanyOperator(companyRif: 'J000000022');

      expect(data().profile, AccountProfile.natural);
      expect(data().situation, AccountSituation.existingUser);
      expect(data().switchToCompanyRif, 'J000000022');
    });

    test('en el camino B no recuerda empresa a la que cambiarse', () {
      // La empresa todavia no esta inscrita: la persona termina en su Inicio
      // personal.
      notifier().startAsCompanyOperator(companyRif: null);

      expect(data().situation, AccountSituation.existingUser);
      expect(data().switchToCompanyRif, isNull);
    });

    test('arranca de cero, sin heredar un recorrido anterior', () async {
      notifier().setEmail('anterior@empresa.test');
      await notifier().confirmEmail();

      notifier().startAsCompanyOperator(companyRif: 'J000000022');

      expect(data().email, const VerifiedContact());
    });

    test('reset olvida la empresa', () {
      notifier()
        ..startAsCompanyOperator(
          companyRif: 'J000000022',
          companyActivation: CompanySituation.existingUser,
        )
        ..reset();

      expect(data().switchToCompanyRif, isNull);
      expect(data().companyActivation, isNull);
    });

    test('recuerda que al terminar sigue la activacion de la empresa', () {
      notifier().startAsCompanyOperator(
        companyRif: null,
        companyActivation: CompanySituation.newRif,
      );

      expect(data().companyActivation, CompanySituation.newRif);
      expect(data().switchToCompanyRif, isNull);
    });

    test('adopta la sesion de join-person y precarga sus contactos', () {
      notifier().adoptLegalSession(
        const OnboardingSession(
          token: 'onb-legal',
          expiresAt: null,
          email: SessionContact(confirmed: true, value: 'pedro@correo.test'),
          phone: SessionContact(confirmed: false),
          nextStep: OnboardingNextStep.confirmPhone,
        ),
      );

      expect(data().onboardingSession?.token, 'onb-legal');
      expect(data().email.value, 'pedro@correo.test');
      expect(data().phone.value, isEmpty);
    });
  });

  group('escrituras en el padron', () {
    late _Updates real;
    late _Updates demo;
    late _ProfileSource source;
    late _Registry registry;

    setUp(() {
      real = _Updates();
      demo = _Updates();
      source = _ProfileSource(
        const Success(
          TaxpayerProfileDto(
            rif: 'V178555509',
            nationalId: '17855550',
            firstName: 'VICTOR',
            lastName: 'RIVERO',
          ),
        ),
      );
      registry = _Registry();
      container = ProviderContainer(
        overrides: [
          taxpayerUpdateRepositoryProvider.overrideWithValue(real),
          demoTaxpayerUpdateRepositoryProvider.overrideWithValue(demo),
          taxpayerProfileSourceProvider.overrideWithValue(source),
          registryRepositoryProvider.overrideWithValue(registry),
        ],
      );
      addTearDown(container.dispose);
    });

    /// Una cuenta inscrita en el padron, con lo que responda [registry].
    ///
    /// La cargaba `loadAccountIdentity`, que se fue con el onboarding de
    /// "ya tengo usuario" (ahora es la reactivacion): se siembra.
    Future<void> loadRegisteredAccount() async {
      final status = (registry.response as Success<RegistryStatus>).value;
      notifier().debugSeed(
        (data) => data.copyWith(
          situation: AccountSituation.existingUser,
          identity: OnboardingDemoSource.identity,
          registryStatus: status,
        ),
      );
    }

    // Los contactos verificados los guarda el cierre del proceso (backend
    // 2f167f92, 2026-11-09). Las rutas de tax-payer que los escribian en
    // cada paso dan 404 desde 2026-11-11 y trababan el paso del correo.
    test('el correo confirmado no se escribe en el padron', () async {
      await loadRegisteredAccount();
      real.response = const Error(NotFoundFailure());
      notifier().setEmail('victor@ejemplo.test');

      final result = await notifier().confirmEmail();

      expect(result, isA<Success<void>>());
      expect(real.calls, 0);
      expect(demo.calls, 0);
      expect(data().email.isVerified, isTrue);
    });

    test('el telefono confirmado no se escribe en el padron', () async {
      await loadRegisteredAccount();
      real.response = const Error(NotFoundFailure());
      notifier().setPhone('0414-1234567');

      final result = await notifier().confirmPhone();

      expect(result, isA<Success<void>>());
      expect(real.calls, 0);
      expect(data().phone.isVerified, isTrue);
    });

    test('el domicilio se envia al padron', () async {
      await loadRegisteredAccount();
      notifier().setAddress(const FiscalAddress(roadName: '9 Corta'));

      final result = await notifier().submitAddress();

      expect(result, isA<Success<void>>());
      expect(real.addresses.single.roadName, '9 Corta');
      expect(data().addressConfirmed, isTrue);
    });

    test('con error el domicilio no queda confirmado', () async {
      await loadRegisteredAccount();
      real.response = const Error(NetworkFailure());

      final result = await notifier().submitAddress();

      expect(result, isA<Error<void>>());
      expect(data().addressConfirmed, isFalse);
    });

    test('cambiar el domicilio ya enviado pide confirmarlo de nuevo', () async {
      await loadRegisteredAccount();
      notifier().setAddress(const FiscalAddress(roadName: '9 Corta'));
      await notifier().submitAddress();
      expect(data().addressConfirmed, isTrue);

      // Volver a editar desde el resumen y salir sin confirmar.
      notifier().setAddress(const FiscalAddress(roadName: 'Otra calle'));

      // Si siguiera "confirmado", el resumen y el cierre afirmarian un
      // domicilio que el backend no recibio.
      expect(data().addressConfirmed, isFalse);
    });

    test('confirmar dos veces el mismo domicilio manda un solo PUT', () async {
      await loadRegisteredAccount();
      const address = FiscalAddress(roadName: '9 Corta');
      notifier().setAddress(address);
      await notifier().submitAddress();

      notifier().setAddress(address);
      final result = await notifier().submitAddress();

      expect(result, isA<Success<void>>());
      expect(real.addresses, hasLength(1));
    });

    test('con otro domicilio manda otro PUT', () async {
      await loadRegisteredAccount();
      notifier().setAddress(const FiscalAddress(roadName: '9 Corta'));
      await notifier().submitAddress();

      notifier().setAddress(const FiscalAddress(roadName: 'Otra calle'));
      await notifier().submitAddress();

      expect(real.addresses, hasLength(2));
    });

    test('guardar el mismo domicilio no lo des-confirma', () async {
      await loadRegisteredAccount();
      const address = FiscalAddress(roadName: '9 Corta');
      notifier().setAddress(address);
      await notifier().submitAddress();

      notifier().setAddress(address);

      expect(data().addressConfirmed, isTrue);
    });

    test('"soy nuevo" no escribe en el padron: no tiene sesion', () async {
      notifier()
        ..selectSituation(AccountSituation.newUser)
        ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
        ..setEmail('nuevo@ejemplo.test');

      await notifier().confirmEmail();
      final result = await notifier().submitAddress();

      // Ni el padron ni un guardado fingido: lo dice.
      expect(real.calls, 0);
      expect(demo.addresses, isEmpty);
      expect(
        result.failureOrNull?.message,
        Onboarding.addressNotSavedMessage,
      );
      expect(data().addressConfirmed, isFalse);
      expect(data().email.isVerified, isTrue);
    });

    test('un preinscrito no escribe en el padron', () async {
      // Las rutas `me` editan el expediente definitivo; el de un preinscrito
      // es otro, y su envio queda fuera de alcance.
      registry.response = const Success(
        RegistryStatus.preregistered(fileId: 77),
      );
      await loadRegisteredAccount();

      final result = await notifier().submitAddress();

      expect(real.calls, 0);
      expect(demo.addresses, isEmpty);
      expect(
        result.failureOrNull?.message,
        Onboarding.addressNotSavedMessage,
      );
    });
  });

  group('cedula de "soy nuevo"', () {
    late _Saime saime;

    setUp(() {
      saime = _Saime();
      container = ProviderContainer(
        overrides: [
          ..._demoWrites(),
          identityVerificationRepositoryProvider.overrideWithValue(saime),
        ],
      );
      addTearDown(container.dispose);
      notifier().setValidatedIdNumber(nationality: 'V', idNumber: '12345678');
    });

    test('guarda la verificacion aprobada: su code y lo que informo', () {
      const identity = SaimeIdentity(givenNames: 'PEDRO JOSE');

      notifier().setSaimeVerification(_approved(identity: identity));

      expect(data().saimeTransactionCode, 'saime-code');
      expect(data().saimeIdentity, identity);
    });

    test('otra cedula empieza el registro de cero', () async {
      // `Onboarding` vive mas que la pantalla: sin esto, la segunda persona
      // heredaria el correo confirmado y el expediente de la primera.
      notifier()
        ..selectProfile(AccountProfile.natural)
        ..selectSituation(AccountSituation.newUser)
        ..setValidatedIdNumber(nationality: 'V', idNumber: '11111111')
        ..debugSeed(
          (d) => d.copyWith(
            email: const VerifiedContact(value: 'a@b.com', codeAccepted: true),
            assignedRif: 'V111111110',
          ),
        );
      seedSession();

      notifier().setValidatedIdNumber(nationality: 'V', idNumber: '22222222');

      expect(data().idNumber, '22222222');
      expect(data().email.value, isEmpty);
      expect(data().email.codeAccepted, isFalse);
      expect(data().onboardingSession, isNull);
      expect(data().assignedRif, isNull);
      expect(data().situation, AccountSituation.newUser);
      expect(data().profile, AccountProfile.natural);
    });

    test('la primera cedula no borra la sesion ya abierta', () async {
      // El setUp ya fija una cedula: se parte de un flujo limpio.
      notifier().reset();
      seedSession();

      notifier().setValidatedIdNumber(nationality: 'V', idNumber: '11111111');

      expect(data().onboardingSession, isNotNull);
    });

    test('la misma cedula conserva lo hecho', () async {
      notifier()
        ..setValidatedIdNumber(nationality: 'V', idNumber: '11111111')
        ..debugSeed(
          (d) => d.copyWith(
            email: const VerifiedContact(value: 'a@b.com', codeAccepted: true),
          ),
        );

      notifier().setValidatedIdNumber(nationality: 'V', idNumber: '11111111');

      expect(data().email.codeAccepted, isTrue);
    });

    test('reset limpia la identidad SAIME y la sesion', () async {
      seedSession();
      notifier().setSaimeVerification(
        _approved(identity: const SaimeIdentity(givenNames: 'PEDRO')),
      );

      notifier().reset();

      expect(data().saimeTransactionCode, isNull);
      expect(data().saimeIdentity, isNull);
      expect(data().onboardingSession, isNull);
    });
  });
}
