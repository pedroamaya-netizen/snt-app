import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

import '../../../support/fake_runtime_environment.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements ProfileRepository {}

class _MockAddresses extends Mock implements TaxpayerUpdateRepository {}

class _MockSignin extends Mock implements BiometricSignin {}

class _AvailableBiometrics implements BiometricService {
  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.available;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricConfirmed();
}

void main() {
  late _MockRepository repository;
  late _MockAddresses addresses;

  setUp(() {
    repository = _MockRepository();
    addresses = _MockAddresses();
    when(repository.profile).thenAnswer(
      (_) async => const Success(ProfileDemoSource.profile),
    );
    when(repository.companies).thenAnswer(
      (_) async => const Success(ProfileDemoSource.companies),
    );
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        profileRepositoryProvider.overrideWithValue(repository),
        profileAddressRepositoryProvider.overrideWithValue(addresses),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('carga el perfil', () async {
    final c = container();

    expect(await c.read(profileProvider.future), ProfileDemoSource.profile);
  });

  test('cambiar de perfil activo no recarga el perfil personal', () async {
    // Perfil habla de la persona que entro. Operar en nombre de una empresa no
    // cambia quien sos, asi que recargar seria una consulta inutil y un
    // parpadeo sin motivo.
    final c = container();
    await c.read(profileProvider.future);

    c.read(activeProfileProvider.notifier).debugProfile =
        const CompanyProfileSelection('J-00000002-2');
    await c.read(profileProvider.future);

    verify(repository.profile).called(1);
  });

  test('un Error del repositorio llega como FailureException', () async {
    when(repository.profile).thenAnswer(
      (_) async => const Error(NetworkFailure()),
    );
    final c = container();

    await expectLater(
      c.read(profileProvider.future),
      throwsA(isA<FailureException>()),
    );
  });

  test('carga las empresas vinculadas', () async {
    final c = container();

    expect(
      await c.read(linkedCompaniesProvider.future),
      ProfileDemoSource.companies,
    );
  });

  group('FiscalAddressNotifier', () {
    test('carga el domicilio de addresses/me', () async {
      when(addresses.fiscalAddress).thenAnswer(
        (_) async => const Success(DemoTaxpayerUpdateRepository.demoAddress),
      );
      final c = container();

      expect(
        await c.read(fiscalAddressProvider.future),
        DemoTaxpayerUpdateRepository.demoAddress,
      );
    });

    test('sin domicilio fiscal el estado es null, no un error', () async {
      when(
        addresses.fiscalAddress,
      ).thenAnswer((_) async => const Success<FiscalAddress?>(null));
      final c = container();

      expect(await c.read(fiscalAddressProvider.future), isNull);
    });

    test('un fallo queda en error y no se reintenta solo', () async {
      when(addresses.fiscalAddress).thenAnswer(
        (_) async => const Error<FiscalAddress?>(NetworkFailure()),
      );
      final c = container();
      final subscription = c.listen(fiscalAddressProvider, (_, _) {});
      addTearDown(subscription.close);

      await expectLater(
        c.read(fiscalAddressProvider.future),
        throwsA(isA<FailureException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 500));

      verify(addresses.fiscalAddress).called(1);
    });

    test('sin sesion, Perfil no cae en el domicilio de la demo', () {
      final c = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        ],
      );
      addTearDown(c.dispose);

      expect(
        c.read(profileAddressRepositoryProvider),
        isNot(isA<DemoTaxpayerUpdateRepository>()),
      );
    });
  });

  group('BiometricAccessNotifier.enable', () {
    late _MockSignin signin;

    ProviderContainer enrollContainer(Set<EnvironmentSignal> signals) {
      final c = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          biometricSigninProvider.overrideWithValue(signin),
          biometricServiceProvider.overrideWithValue(_AvailableBiometrics()),
          sessionUsernameProvider.overrideWithValue('vgonzalez'),
          runtimeEnvironmentServiceProvider.overrideWithValue(
            FakeRuntimeEnvironment(signals),
          ),
          environmentPrompterProvider.overrideWithValue(
            FakeEnvironmentPrompter(),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    setUp(() {
      signin = _MockSignin();
      when(
        () => signin.status(
          queryServer: any(named: 'queryServer'),
          username: any(named: 'username'),
        ),
      ).thenAnswer((_) async => const BiometricDeviceStatus(active: false));
      when(
        () => signin.enroll(
          username: any(named: 'username'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const BiometricEnrollCancelled());
    });

    test('con el chequeo frenado no llama a enroll', () async {
      final c = enrollContainer({EnvironmentSignal.hooking});

      final outcome = await c
          .read(biometricAccessProvider.notifier)
          .enable('Clave1*');

      expect(outcome, isA<BiometricEnrollCancelled>());
      verifyNever(
        () => signin.enroll(
          username: any(named: 'username'),
          password: any(named: 'password'),
        ),
      );
    });

    test('con el chequeo libre llama a enroll', () async {
      final c = enrollContainer({});

      await c.read(biometricAccessProvider.notifier).enable('Clave1*');

      verify(
        () => signin.enroll(username: 'vgonzalez', password: 'Clave1*'),
      ).called(1);
    });
  });
}
