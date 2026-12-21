import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/app_update/update_gate.dart';
import 'package:seniat/core/app_update/update_policy.dart';
import 'package:seniat/core/app_update/update_providers.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_repository.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_key_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/external_link_service.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/identity_bypass/identity_bypass.dart';
import 'package:seniat/core/identity_bypass/identity_bypass_providers.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/home_entry.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_providers.dart';
import 'package:seniat/core/router/account_recovery_routes.dart';
import 'package:seniat/core/router/account_statement_routes.dart';
import 'package:seniat/core/router/app_router.dart';
import 'package:seniat/core/router/company_routes.dart';
import 'package:seniat/core/router/company_workspace_routes.dart';
import 'package:seniat/core/router/credentials_routes.dart';
import 'package:seniat/core/router/invoicing_routes.dart';
import 'package:seniat/core/router/notifications_routes.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/portfolio_routes.dart';
import 'package:seniat/core/router/profile_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/router/support_routes.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_back_button.dart';
import 'package:seniat/features/account_statement/data/account_statement_repository_impl.dart';
import 'package:seniat/features/account_statement/presentation/account_statement_providers.dart';
import 'package:seniat/features/app_update/presentation/screens/update_required_screen.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/auth/presentation/widgets/active_session_sheet.dart';
import 'package:seniat/features/company/data/company_link_repository_impl.dart';
import 'package:seniat/features/company/data/company_repository_impl.dart';
import 'package:seniat/features/company/data/company_tasks_repository_impl.dart';
import 'package:seniat/features/company/data/establishments_repository_impl.dart';
import 'package:seniat/features/company/domain/company_link_repository.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/screens/company_more_screen.dart';
import 'package:seniat/features/home/data/home_carousel_repository_impl.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/data/home_repository_impl.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/home_carousel_repository.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';
import 'package:seniat/features/home/presentation/screens/services_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/note_screen.dart';
import 'package:seniat/features/notifications/presentation/screens/notification_center_screen.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/data/demo_company_access_repository.dart';
import 'package:seniat/features/onboarding/data/fake_legal_onboarding_repository.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/data/registry_repository_impl.dart';
import 'package:seniat/features/onboarding/data/saren_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/company_operator_check.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/domain/registry_repository.dart';
import 'package:seniat/features/onboarding/domain/saren_repository.dart';
import 'package:seniat/features/onboarding/presentation/company_access_providers.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/inscription_providers.dart';
import 'package:seniat/features/onboarding/presentation/legal_onboarding_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';
import 'package:seniat/features/onboarding/presentation/saren_providers.dart';
import 'package:seniat/features/onboarding/presentation/screens/activate_account_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/biometrics_screen.dart';
import 'package:seniat/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_providers.dart';
import 'package:seniat/features/portfolio/presentation/screens/calendar_screen.dart';
import 'package:seniat/features/profile/data/other_addresses_repository_impl.dart';
import 'package:seniat/features/profile/data/profile_repository_impl.dart';
import 'package:seniat/features/profile/domain/password_change_repository.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/password_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';
import 'package:seniat/features/support/domain/entities/report_kind.dart';
import 'package:seniat/features/welcome/presentation/screens/splash_screen.dart';

import '../../support/app_icon_finder.dart';
import '../../support/captcha_gate_on.dart';
import '../../support/fake_address_catalogs.dart';
import '../../support/fake_notifications_source.dart';
import '../../support/fake_process_address_repository.dart';
import '../../support/fake_push_service.dart';
import '../../support/fake_reactivation_repository.dart';
import '../../support/fake_runtime_environment.dart';
import '../../support/fake_update_policy_source.dart';
import '../../support/in_memory_device_flags.dart';
import '../../support/in_memory_secure_storage.dart';
import '../../support/tiny_png.dart';

/// Sin sesion abierta por defecto: las pantallas de ingreso consultan
/// `session/active` antes de `signin`, y un mock sin respuesta reventaria.
class _MockAuthRepository extends Mock implements AuthRepository {
  _MockAuthRepository() {
    when(
      () => hasActiveSession(any()),
    ).thenAnswer((_) async => const Success(false));
  }
}

class _MockCaptchaRepository extends Mock implements CaptchaRepository {}

/// Carrusel de Inicio en memoria que cuenta cuantas veces se pidio.
class _CountingCarousel implements HomeCarouselRepository {
  int calls = 0;

  @override
  Future<Result<List<HomeCard>>> cards() async {
    calls++;
    return const Success(<HomeCard>[]);
  }
}

/// Padron que siempre devuelve el mismo perfil de persona natural.
/// "Saltar verificación" que anota cada cedula forzada.
class _RecordingBypass implements IdentityBypass {
  final forced = <String>[];

  @override
  Future<Result<bool>> forceVerified(String nationalId) async {
    forced.add(nationalId);
    return const Success(true);
  }

  @override
  Future<Result<bool>> forceRecoveryVerified(String sessionToken) =>
      throw UnimplementedError();
}

class _ProfileSource implements TaxpayerProfileSource {
  const _ProfileSource();

  @override
  void invalidate() {}

  @override
  Future<Result<TaxpayerProfileDto>> me() async => const Success(
    TaxpayerProfileDto(
      rif: 'V268486930',
      nationalId: '26848693',
      firstName: 'EZEQUIEL',
      lastName: 'FRIAS',
      fiscalAddress: FiscalAddressDto(
        roadType: CodeDescriptionDto(description: 'CALLE 1'),
        buildingType: CodeDescriptionDto(description: 'EDIFICIO NORTE'),
        premisesType: CodeDescriptionDto(description: 'LOCAL 4'),
        sectorType: CodeDescriptionDto(description: 'LA CANDELARIA'),
        city: CodeDescriptionDto(description: 'CARACAS'),
        municipality: CodeDescriptionDto(description: 'LIBERTADOR'),
        parish: CodeDescriptionDto(description: 'LA CANDELARIA'),
        state: CodeDescriptionDto(description: 'DISTRITO CAPITAL'),
        postalCode: '1010',
      ),
    ),
  );
}

/// Biometria disponible que aprueba siempre: lo que se prueba es que se hace
/// con la sesion despues, no el sensor.
class _ApprovingBiometrics implements BiometricService {
  const _ApprovingBiometrics();

  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.available;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricConfirmed();
}

/// `/me` de alguien con el onboarding sin hacer.
_MockAuthRepository _pendingRepository() {
  const user = User(
    id: 1,
    username: 'vriverov',
    roles: [UserRole.contribuyente],
    taxpayer: TaxpayerIdentity(
      rif: 'V178555509',
      displayName: 'VICTOR RIVERO',
      personhood: Personhood.natural,
      regimeCode: '00',
    ),
    hasCompletedOnboarding: false,
  );
  final repository = _MockAuthRepository();
  when(repository.currentUser).thenAnswer((_) async => const Success(user));
  when(
    () => repository.userFor(any()),
  ).thenAnswer((_) async => const Success(user));
  return repository;
}

/// Veredicto de firma fijo, como el que deja `bootstrap()` antes del primer
/// frame.
class _FixedSignature extends AppSignature {
  _FixedSignature(this._status);

  final AppSignatureStatus _status;

  @override
  AppSignatureStatus build() => _status;
}

class _FakeCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async {}
}

const _user = User(
  id: 1,
  username: 'v1111111111',
  roles: [UserRole.contribuyente],
);

/// La misma cuenta, con el onboarding todavia pendiente.
const _pendingUser = User(
  id: 1,
  username: 'v1111111111',
  roles: [UserRole.contribuyente],
  hasCompletedOnboarding: false,
);

/// Registra los cambios de perfil pedidos, sin hacerlos.
class _SpySwitch extends ProfileSwitchNotifier {
  final selected = <ActiveProfile>[];

  @override
  ProfileSwitchState build() => const ProfileSwitchIdle();

  @override
  Future<bool> select(ActiveProfile target, {bool entering = false}) async {
    selected.add(target);
    return true;
  }
}

/// Domicilio de Perfil en memoria, con codigos que `FakeAddressCatalogs`
/// publica: el de la demo usa los de dev y el formulario pediria elegir de
/// nuevo. Guarda lo que se escribe, como el padron.
class _ProfileAddresses implements TaxpayerUpdateRepository {
  FiscalAddress saved = const FiscalAddress(
    state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
    parish: CatalogOption(code: '10', label: 'PARROQUIA 01'),
    city: CatalogOption(code: '001', label: 'CIUDAD 01'),
    postalZone: CatalogOption(code: '1001', label: '1001'),
    sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
    sectorName: 'LOS JARDINES',
    roadType: CatalogOption(code: '01', label: 'CALLE'),
    roadName: '9 CORTA',
    buildingType: CatalogOption(code: '04', label: 'CASA'),
    buildingName: 'NRO 278',
    premisesType: CatalogOption.premisesNotApplicable,
  );

  /// Respuesta de la escritura. `null` es exito.
  Failure? writeFailure;
  final writes = <FiscalAddress>[];

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async => Success(saved);

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async {
    writes.add(address);
    final failure = writeFailure;
    if (failure != null) return Error(failure);
    saved = address;
    return const Success(null);
  }
}

/// Monta la app con el router real sobre un storage en memoria.
///
/// [answeredNotifications] simula que el usuario ya contesto el alta de
/// notificaciones. Por defecto es `true` porque el resto de los tests del guard
/// hablan de sesion, no de esa pantalla; los que la ejercitan lo ponen en
/// `false` explicitamente.
Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  required bool withSession,
  bool answeredNotifications = true,
  _MockAuthRepository? authRepository,
  CaptchaRepository? captchaRepository,
  bool withCaptcha = true,
  TaxpayerProfileSource? profileSource,
  BiometricService? biometrics,
  ProfileSwitchNotifier? switcher,
  TaxpayerUpdateRepository? profileAddresses,
  TaxpayerIdentity? sessionIdentity,
  FakePushService? push,
  OnboardingSessionRepository? sessions,
  PasswordRecoveryRepository? passwordRecovery,
  PasswordChangeRepository? passwordChange,
  RegistryRepository? registry,
  CompanyRegistration companyRegistration = CompanyRegistration.notRegistered,
  String? identifiedCompanyRif,
  CompanyAccessRepository? companyAccess,
  ReactivationRepository? reactivation,
  bool pendingWithSession = true,
  IdentityBypass? bypass,
  HomeCarouselRepository? homeCarousel,
  InMemoryDeviceFlags? deviceFlags,
  CompanyLinkRepository? companyLink,
  SarenRepository? saren,
  AppSignatureStatus signature = AppSignatureStatus.official,
  UpdateGate? updates,
  ExternalLinkService? links,
  String? sessionUsername,
  Set<EnvironmentSignal>? environment,
  FakeRuntimeEnvironment? runtime,
  FakeEnvironmentPrompter? prompter,
}) async {
  final storage = InMemorySecureStorage();
  // El repositorio se mockea porque HomeScreen pide el perfil al montarse: con
  // el repositorio real la llamada fallaria y el guard rebotaria al login.
  // Un repositorio recibido trae sus propios stubs; pisarlos aca borraria,
  // por ejemplo, la latencia que un test le puso a `currentUser`.
  final repository = authRepository ?? _MockAuthRepository();
  if (authRepository == null) {
    when(repository.currentUser).thenAnswer((_) async => const Success(_user));
    when(
      () => repository.userFor(any()),
    ).thenAnswer((_) async => const Success(_user));
  }

  final container = ProviderContainer(
    overrides: [
      identityRecoveryRepositoryProvider.overrideWithValue(null),
      appSignatureProvider.overrideWith(() => _FixedSignature(signature)),
      // El entorno en memoria: limpio salvo que el test diga otra cosa.
      runtimeEnvironmentServiceProvider.overrideWithValue(
        runtime ?? FakeRuntimeEnvironment(),
      ),
      environmentPrompterProvider.overrideWithValue(
        prompter ?? FakeEnvironmentPrompter(),
      ),
      isProdBuildProvider.overrideWithValue(false),
      if (updates != null) updateGateProvider.overrideWithValue(updates),
      if (links != null) externalLinkServiceProvider.overrideWithValue(links),
      if (reactivation != null)
        reactivationRepositoryProvider.overrideWithValue(reactivation),
      // El onboarding pendiente abre y cierra con la sesion sobre el mismo
      // proceso; `null` es el recorrido de `USE_FAKE_AUTH`, con captcha y
      // clave.
      pendingOnboardingRepositoryProvider.overrideWithValue(
        reactivation is FakeReactivationRepository && pendingWithSession
            ? FakePendingOnboardingRepository(reactivation)
            : null,
      ),
      // El domicilio del proceso (B-36) va con el mismo proceso y anota en
      // sus llamadas.
      processAddressRepositoryProvider.overrideWithValue(
        reactivation is FakeReactivationRepository
            ? FakeProcessAddressRepository(log: reactivation.calls)
            : null,
      ),
      if (bypass != null) identityBypassProvider.overrideWithValue(bypass),
      companyLinkRepositoryProvider.overrideWithValue(
        companyLink ?? const DemoCompanyLinkRepository(),
      ),
      secureStorageProvider.overrideWithValue(storage),
      // Sin plugin ni red: la llave y el backend biometrico son de mentira.
      deviceKeyServiceProvider.overrideWithValue(_NoDeviceKey()),
      biometricRepositoryProvider.overrideWithValue(
        FakeBiometricRepository(latency: Duration.zero),
      ),
      // La bienvenida ya vista salvo que el test diga otra cosa: casi todos
      // llegan al login desde el splash.
      deviceFlagsProvider.overrideWithValue(
        deviceFlags ?? InMemoryDeviceFlags.welcomeSeen(),
      ),
      authRepositoryProvider.overrideWithValue(repository),
      // Desafio siempre listo: el login del onboarding monta el captcha, y
      // con el real la pantalla quedaria esperando la red.
      captchaProvider.overrideWith(_FakeCaptcha.new),
      // Con el aviso encendido, como si el backend ya hubiera pedido el
      // captcha: los recorridos de estos tests lo escriben.
      if (withCaptcha) captchaGateProvider.overrideWith(CaptchaGateOn.new),
      captchaRepositoryProvider.overrideWithValue(
        captchaRepository ?? FakeCaptchaRepository(latency: Duration.zero),
      ),
      if (biometrics != null)
        biometricServiceProvider.overrideWithValue(biometrics),
      if (switcher != null) profileSwitchProvider.overrideWith(() => switcher),
      // La sesion de inscripcion en memoria: el panel de la empresa pregunta
      // si la persona paso por SAIME, y con el real saldria a la red.
      onboardingSessionRepositoryProvider.overrideWithValue(
        sessions ?? FakeOnboardingSessionRepository(latency: Duration.zero),
      ),
      // La busqueda por RIF del flujo "ya tengo usuario": sin latencia, por
      // el mismo motivo que los repositorios de demo de abajo.
      registryRepositoryProvider.overrideWithValue(
        registry ?? const FakeRegistryRepository(latency: Duration.zero),
      ),
      legalOnboardingRepositoryProvider.overrideWithValue(
        _RegistrationLegal(
          companyRegistration,
          identifiedRif: identifiedCompanyRif,
        ),
      ),
      if (companyAccess != null)
        companyAccessRepositoryProvider.overrideWithValue(companyAccess),
      if (saren != null) sarenRepositoryProvider.overrideWithValue(saren),
      // Escrituras de correo, telefono y domicilio sin latencia.
      taxpayerUpdateRepositoryProvider.overrideWithValue(
        const DemoTaxpayerUpdateRepository(latency: Duration.zero),
      ),
      demoTaxpayerUpdateRepositoryProvider.overrideWithValue(
        const DemoTaxpayerUpdateRepository(latency: Duration.zero),
      ),
      // Otras direcciones en memoria: Domicilios las pide al abrirse.
      otherAddressesRepositoryProvider.overrideWithValue(
        DemoOtherAddressesRepository(),
      ),
      // Catalogos del domicilio en memoria: los reales pegarian a la red.
      addressCatalogRepositoryProvider.overrideWithValue(
        FakeAddressCatalogs(),
      ),
      if (profileAddresses != null)
        profileAddressRepositoryProvider.overrideWithValue(profileAddresses),
      if (profileSource != null)
        taxpayerProfileSourceProvider.overrideWithValue(profileSource),
      // Sin fuente de perfil, el de la demo, como en `USE_FAKE_AUTH`: el
      // repositorio real ya no cae en la demo sin identidad.
      if (profileSource == null && sessionIdentity == null)
        profileRepositoryProvider.overrideWithValue(
          const DemoProfileRepository(latency: Duration.zero),
        ),
      if (sessionIdentity != null)
        sessionTaxpayerProvider.overrideWithValue(sessionIdentity)
      else if (profileSource != null)
        sessionTaxpayerProvider.overrideWithValue(
          const TaxpayerIdentity(
            rif: 'V268486930',
            displayName: 'EZEQUIEL FRIAS',
            personhood: Personhood.natural,
            regimeCode: '00',
          ),
        ),
      if (profileSource != null)
        sessionTaxpayerStatusProvider.overrideWithValue(
          SessionTaxpayerStatus.ready,
        ),
      if (push != null) pushServiceProvider.overrideWithValue(push),
      if (passwordRecovery != null)
        passwordRecoveryRepositoryProvider.overrideWithValue(passwordRecovery),
      if (passwordChange != null)
        passwordChangeRepositoryProvider.overrideWithValue(passwordChange),
      if (sessionUsername != null)
        sessionUsernameProvider.overrideWithValue(sessionUsername),
      // El aviso `n1` que abren los push, en memoria: la fuente real
      // pegaria a la red.
      notificationsSourceProvider.overrideWithValue(
        FakeNotificationsSource([inboxNotification(id: 'n1')]),
      ),
      // El Inicio de la empresa adelanta Mis tareas: la empresa y sus tareas
      // en memoria y sin latencia, como los demas repositorios de demo.
      companyRepositoryProvider.overrideWithValue(
        const DemoCompanyRepository(latency: Duration.zero),
      ),
      companyTasksRepositoryProvider.overrideWithValue(
        const DemoCompanyTasksRepository(latency: Duration.zero),
      ),
      // Establecimientos en memoria: el real pegaria a la red.
      establishmentsRepositoryProvider.overrideWithValue(
        DemoEstablishmentsRepository(latency: Duration.zero),
      ),
      // El carrusel de Inicio en memoria: el real pegaria a la red.
      homeCarouselRepositoryProvider.overrideWithValue(
        homeCarousel ?? const EmptyHomeCarouselRepository(),
      ),
      // Latencia cero: la del repositorio de demo son 400ms de timer, y
      // `pumpAndSettle` se cuelga esperandolo.
      homeRepositoryProvider.overrideWithValue(
        const DemoHomeRepository(latency: Duration.zero),
      ),
      // Idem: Mi Cartelera Fiscal carga por este repositorio.
      portfolioRepositoryProvider.overrideWithValue(
        const DemoPortfolioRepository(latency: Duration.zero),
      ),
      // Estado de cuenta, sobre los ejemplos publicados y sin latencia.
      accountStatementRepositoryProvider.overrideWithValue(
        const AccountStatementRepositoryImpl(
          taxAccount: FakeTaxAccountSource(latency: Duration.zero),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);

  // Lo mismo que hace `bootstrap()` antes del primer frame.
  if (environment != null) {
    container.read(environmentCheckProvider.notifier).resolve(environment);
  }

  if (withSession) {
    await container
        .read(tokenStoreProvider)
        .save(
          const AuthTokens(accessToken: 'a'),
        );
  }
  if (answeredNotifications) {
    await container
        .read(appPreferencesProvider)
        .saveNotificationChoice(categories: const {});
  }

  await container.read(sessionControllerProvider).restore();
  await container.read(appPreferencesProvider).restore();
  // Lo mismo que hace `bootstrap()` antes del primer frame.
  if (push != null) {
    container
        .read(pushLaunchProvider.notifier)
        .hold(await push.launchMessage());
    // Lo mismo que hace `SeniatApp`: el navegador de push escucha los toques
    // desde el primer frame.
    container.listen(pushNavigatorProvider, (_, _) {});
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          // El tema real y no el default de Material: la barra inferior mide
          // sus etiquetas con `AppTypography`, y sin esto el test verificaria
          // un ancho que en la app no existe.
          theme: AppTheme.light,
          routerConfig: ref.watch(goRouterProvider),
        ),
      ),
    ),
  );
  // El splash espera con un temporizador: `pumpAndSettle` no lo ve.
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();

  return container;
}

/// Ruta en la que esta parado el router.
///
/// Se lee del **ultimo match** y no de `currentConfiguration.uri`: esa URI se
/// queda en la ultima navegacion declarativa, asi que un `push` no la mueve.
String _currentLocation(WidgetTester tester, ProviderContainer container) {
  return container
      .read(goRouterProvider)
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;
}

/// Recorre el onboarding pendiente por la reactivacion, desde "Recuperando
/// su cuenta" hasta «Tu cuenta está lista»: intro, cedula fija con captcha,
/// "Saltar verificación", sus datos, los dos codigos, la clave, el domicilio
/// y la biometria. Necesita la reactivacion falsa, un atajo que apruebe y un
/// sensor biometrico.
/// Recorre el onboarding pendiente hasta el final. [withSession] es el
/// real: abre sin captcha y cierra sin clave (backend `8c9c4e8d`). Sin el,
/// el recorrido de `USE_FAKE_AUTH`, con captcha y clave.
Future<void> _walkPendingOnboarding(
  WidgetTester tester, {
  bool withSession = true,
}) async {
  await _walkPendingToAddress(tester, withSession: withSession);

  final form = tester.widget<AddressFormScreen>(
    find.byType(AddressFormScreen),
  );
  expect(
    await form.onConfirm!(const FiscalAddress(roadName: '9 Corta')),
    isNull,
  );
  form.onConfirmed!();
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  // Con la sesion ya cerro al confirmar el domicilio; sin ella, la clave.
  if (!withSession) await _savePendingPassword(tester);
  // La biometria y el final tienen animaciones sin fin: `pumpAndSettle`
  // no terminaria.
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  final notNow = find.byKey(const Key('biometrics_skip'));
  await tester.ensureVisible(notNow);
  await tester.tap(notNow);
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

/// El onboarding pendiente desde la sesion hasta el formulario del
/// domicilio, que va antes de la clave y del cierre (B-36).
Future<void> _walkPendingToAddress(
  WidgetTester tester, {
  bool withSession = true,
}) async {
  // "Recuperando su cuenta" avanza sola a la intro.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pumpAndSettle();

  expect(find.text('Reactiva tu cuenta digital'), findsOneWidget);
  expect(find.text('La tomamos de tu cuenta'), findsOneWidget);

  await tester.tap(find.byKey(const Key('recover_data_start')));
  await tester.pumpAndSettle();
  // La cedula de su cuenta, fija; el captcha, solo sin la sesion.
  expect(find.text('V-26.•••.693'), findsOneWidget);
  expect(find.byKey(const Key('cedula_manual_button')), findsNothing);
  if (withSession) {
    expect(find.byKey(const Key('login_captcha_field')), findsNothing);
  } else {
    await tester.enterText(
      find.byKey(const Key('login_captcha_field')),
      'GYQ8JZ',
    );
    await tester.pump();
  }
  final validate = find.byKey(const Key('identity_validate_button'));
  await tester.ensureVisible(validate);
  await tester.tap(validate);
  await tester.pumpAndSettle();

  expect(find.text('Confirmación de datos'), findsOneWidget);
  final skip = find.byKey(const Key('liveness_skip_button'));
  await tester.ensureVisible(skip);
  await tester.tap(skip);
  await tester.pumpAndSettle();

  expect(find.text('Hola Ana'), findsOneWidget);
  // Sin copia de cedula ni foto facial: correo, telefono, clave,
  // domicilio, biometria y final, como la reactivacion.
  await tester.tap(find.byKey(const Key('recovered_continue')));
  await tester.pumpAndSettle();
  for (var i = 0; i < 2; i++) {
    await tester.enterText(find.byKey(const Key('otp_field')), '123456');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }
  // Con los dos contactos, el domicilio (B-36: antes de la clave y del
  // cierre). El formulario se queda cargando sus catalogos: `pumpAndSettle`
  // no terminaria.
  expect(find.text('Crea tu clave nueva'), findsNothing);
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(AddressFormScreen), findsOneWidget);
}

/// «Crea tu clave nueva» del recorrido con captcha, hasta «Continuar».
Future<void> _savePendingPassword(WidgetTester tester) async {
  expect(find.text('Crea tu clave nueva'), findsOneWidget);
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('recovery_new_password')),
      matching: find.byType(EditableText),
    ),
    'Abc_1235',
  );
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('recovery_confirm_password')),
      matching: find.byType(EditableText),
    ),
    'Abc_1235',
  );
  await tester.pump();
  final save = find.byKey(const Key('recovery_password_submit'));
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  // La confirmacion de la clave sigue con «Continuar».
  await tester.tap(find.byKey(const Key('recovery_password_continue')));
  await tester.pump();
}

void main() {
  setUpAll(() {
    registerFallbackValue(const AuthTokens(accessToken: 'fallback'));
    registerFallbackValue(
      IdentityDocument.fromParts(nationality: 'V', number: '1'),
    );
  });

  group('bienvenida (reglas del diseno del 19/11)', () {
    testWidgets('la primera vez, sin sesion, el splash va a la bienvenida', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        deviceFlags: InMemoryDeviceFlags(),
      );

      expect(_currentLocation(tester, container), Routes.welcome);
    });

    testWidgets('ya vista, el splash va al login', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        deviceFlags: InMemoryDeviceFlags.welcomeSeen(),
      );

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('con la sesion abierta va al Inicio aunque no la haya visto', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        deviceFlags: InMemoryDeviceFlags(),
      );

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('«Ya tengo mi cuenta» la marca y va al login', (tester) async {
      final flags = InMemoryDeviceFlags();
      final container = await _pumpApp(
        tester,
        withSession: false,
        deviceFlags: flags,
      );

      await tester.tap(find.byKey(const Key('welcome_have_account')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
      expect(flags.values[InMemoryDeviceFlags.welcomeSeenKey], isTrue);
      expect(container.read(goRouterProvider).canPop(), isFalse);
    });

    testWidgets('«Activar ahora» abre la activacion y atras vuelve al login', (
      tester,
    ) async {
      final flags = InMemoryDeviceFlags();
      final container = await _pumpApp(
        tester,
        withSession: false,
        deviceFlags: flags,
      );

      await tester.tap(find.byKey(const Key('welcome_activate_now')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.activate);
      expect(flags.values[InMemoryDeviceFlags.welcomeSeenKey], isTrue);

      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('llegar a la ultima lamina ya cuenta como vista', (
      tester,
    ) async {
      final flags = InMemoryDeviceFlags();
      final container = await _pumpApp(
        tester,
        withSession: false,
        deviceFlags: flags,
      );

      for (var i = 0; i < 4; i++) {
        expect(flags.values[InMemoryDeviceFlags.welcomeSeenKey], isNull);
        await tester.tap(find.byKey(const Key('welcome_next')));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('welcome_activate_account')), findsOneWidget);
      expect(flags.values[InMemoryDeviceFlags.welcomeSeenKey], isTrue);
      expect(_currentLocation(tester, container), Routes.welcome);
    });

    testWidgets('empujada con sesion, sus salidas vuelven a donde estaba', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      unawaited(container.read(goRouterProvider).push(Routes.help));
      await tester.pumpAndSettle();
      // La Ayuda ya no la ofrece (PER-21): se empuja directo.
      expect(find.byKey(const Key('help_replay_welcome')), findsNothing);
      unawaited(container.read(goRouterProvider).push(Routes.welcome));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.welcome);

      await tester.tap(find.byKey(const Key('welcome_have_account')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.help);
    });

    testWidgets('«Activar ahora» abre Activa tu cuenta sobre el login', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        deviceFlags: InMemoryDeviceFlags(),
      );
      await tester.tap(find.byKey(const Key('welcome_activate_now')));
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.activate);
      expect(find.byType(ActivateAccountScreen), findsOneWidget);

      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.login);
    });
  });

  group('«Activa tu cuenta»', () {
    Future<void> choose(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('«Inicia sesión» y la flecha vuelven al login', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: false);
      await choose(tester, 'login_create_account');
      expect(_currentLocation(tester, container), Routes.activate);

      // El enlace va al pie del scroll: en una pantalla baja hay que bajar.
      await tester.dragUntilVisible(
        find.byKey(const Key('activate_sign_in')),
        find.byType(CustomScrollView),
        const Offset(0, -200),
      );
      await choose(tester, 'activate_sign_in');
      expect(_currentLocation(tester, container), Routes.login);

      await choose(tester, 'login_create_account');
      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('sin nada debajo, la flecha va al login', (tester) async {
      final container = await _pumpApp(tester, withSession: false);
      container.read(goRouterProvider).go(Routes.activate);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });
  });

  group('firma no oficial', () {
    const notices = 'Esta copia de SeniatApp no es oficial';

    for (final signature in [
      AppSignatureStatus.unofficial,
      AppSignatureStatus.unknown,
    ]) {
      group(signature.name, () {
        for (final location in [
          Routes.activate,
          '${Routes.activate}/otra',
          Routes.forgotPassword,
          '${Routes.forgotPassword}/otra',
          Routes.forgotInfo,
          '${Routes.forgotInfo}/otra',
        ]) {
          testWidgets('sin sesion, $location muestra el aviso', (
            tester,
          ) async {
            final container = await _pumpApp(
              tester,
              withSession: false,
              signature: signature,
            );

            container.read(goRouterProvider).go(location);
            await tester.pumpAndSettle();

            expect(_currentLocation(tester, container), Routes.unofficialApp);
            expect(find.text(notices), findsOneWidget);
          });
        }

        testWidgets('desde el login, «Activa tu cuenta» muestra el aviso y '
            '«Volver» regresa', (tester) async {
          final container = await _pumpApp(
            tester,
            withSession: false,
            signature: signature,
          );
          final create = find.byKey(const Key('login_create_account'));
          await tester.ensureVisible(create);
          await tester.pumpAndSettle();
          await tester.tap(create);
          await tester.pumpAndSettle();

          expect(_currentLocation(tester, container), Routes.unofficialApp);
          expect(find.text(notices), findsOneWidget);

          await tester.tap(find.text('Volver'));
          await tester.pumpAndSettle();

          expect(_currentLocation(tester, container), Routes.login);
        });

        testWidgets('desde la bienvenida, «Activar» muestra el aviso', (
          tester,
        ) async {
          final container = await _pumpApp(
            tester,
            withSession: false,
            deviceFlags: InMemoryDeviceFlags(),
            signature: signature,
          );
          await tester.tap(find.byKey(const Key('welcome_activate_now')));
          await tester.pumpAndSettle();

          expect(_currentLocation(tester, container), Routes.unofficialApp);
          expect(find.byType(ActivateAccountScreen), findsNothing);
          expect(find.text(notices), findsOneWidget);
        });

        testWidgets('con sesion completa llega al Inicio, sin aviso', (
          tester,
        ) async {
          final container = await _pumpApp(
            tester,
            withSession: true,
            signature: signature,
          );

          expect(_currentLocation(tester, container), Routes.home);
          expect(find.text(notices), findsNothing);
        });

        testWidgets('con sesion y onboarding pendiente llega a la busqueda '
            'de cuenta', (tester) async {
          final container = await _pumpApp(
            tester,
            withSession: false,
            authRepository: _pendingRepository(),
            profileSource: const _ProfileSource(),
            reactivation: FakeReactivationRepository(),
            signature: signature,
          );
          await container
              .read(sessionControllerProvider)
              .onAuthenticated(
                const AuthTokens(accessToken: 'jwt'),
                onboarding: OnboardingRequirement.personal,
              );
          await tester.pumpAndSettle();

          expect(
            _currentLocation(tester, container),
            AccountRecoveryRoutes.pendingLookup,
          );
          expect(find.text(notices), findsNothing);
        });
      });
    }
  });

  group('entorno comprometido (SEG-APP-003-01)', () {
    const toolTitle = 'No podemos continuar en este teléfono';
    const hooking = {EnvironmentSignal.hooking};

    for (final location in [
      Routes.activate,
      '${Routes.activate}/otra',
      Routes.forgotPassword,
      '${Routes.forgotPassword}/otra',
      Routes.forgotInfo,
      '${Routes.forgotInfo}/otra',
    ]) {
      testWidgets('sin sesion y con hooking, $location muestra el aviso', (
        tester,
      ) async {
        final container = await _pumpApp(
          tester,
          withSession: false,
          environment: hooking,
        );

        container.read(goRouterProvider).go(location);
        await tester.pumpAndSettle();

        expect(_currentLocation(tester, container), Routes.unsafeEnvironment);
        expect(find.text(toolTitle), findsOneWidget);
        expect(find.text('Código: SEG-01'), findsOneWidget);
      });
    }

    for (final signals in [
      {EnvironmentSignal.root},
      <EnvironmentSignal>{},
    ]) {
      testWidgets('con $signals la activacion abre sin aviso', (tester) async {
        final container = await _pumpApp(
          tester,
          withSession: false,
          environment: signals,
        );

        container.read(goRouterProvider).go(Routes.activate);
        await tester.pumpAndSettle();

        expect(_currentLocation(tester, container), Routes.activate);
        expect(find.text(toolTitle), findsNothing);
      });
    }

    testWidgets('con la copia no oficial y hooking gana el aviso de la '
        'copia', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        signature: AppSignatureStatus.unofficial,
        environment: hooking,
      );

      container.read(goRouterProvider).go(Routes.activate);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.unofficialApp);
      expect(find.text(toolTitle), findsNothing);
    });

    testWidgets('un bloqueo posterior al router se aplica en el siguiente '
        'go', (tester) async {
      final container = await _pumpApp(tester, withSession: false);
      container.read(environmentCheckProvider.notifier).resolve(hooking);

      container.read(goRouterProvider).go(Routes.forgotInfo);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.unsafeEnvironment);
    });

    testWidgets('«Volver» regresa al login', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        environment: hooking,
      );

      unawaited(container.read(goRouterProvider).push(Routes.activate));
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.unsafeEnvironment);

      await tester.tap(find.byKey(const Key('unsafe_environment_back')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('«Volver» sin pantalla debajo va al login', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        environment: hooking,
      );

      container.read(goRouterProvider).go(Routes.forgotPassword);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('unsafe_environment_back')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('sin bloqueo, la ruta del aviso vuelve al login', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: false);

      container.read(goRouterProvider).go(Routes.unsafeEnvironment);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    for (final entry in {
      'login_create_account': Routes.activate,
      'login_forgot_password': Routes.forgotPassword,
      'login_forgot_info': Routes.forgotInfo,
    }.entries) {
      testWidgets('desde el login, ${entry.key} con hooking tardio muestra la '
          'hoja y no navega', (tester) async {
        final runtime = FakeRuntimeEnvironment();
        final prompter = FakeEnvironmentPrompter();
        final container = await _pumpApp(
          tester,
          withSession: false,
          runtime: runtime,
          prompter: prompter,
        );
        runtime.signals = hooking;

        final button = find.byKey(Key(entry.key));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(prompter.blocked, [
          const EnvironmentBlocked(EnvironmentSignal.hooking),
        ]);
        expect(_currentLocation(tester, container), Routes.login);
      });

      testWidgets('desde el login, ${entry.key} con entorno limpio abre el '
          'flujo', (tester) async {
        final runtime = FakeRuntimeEnvironment();
        final prompter = FakeEnvironmentPrompter();
        final container = await _pumpApp(
          tester,
          withSession: false,
          runtime: runtime,
          prompter: prompter,
        );

        final button = find.byKey(Key(entry.key));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(runtime.calls, 1);
        expect(prompter.blocked, isEmpty);
        expect(
          _currentLocation(tester, container),
          startsWith(entry.value),
        );
      });
    }

    testWidgets('un doble toque en «Recuperar mis datos» mientras responde '
        'el entorno empuja el flujo una sola vez', (tester) async {
      final runtime = FakeRuntimeEnvironment();
      final container = await _pumpApp(
        tester,
        withSession: false,
        runtime: runtime,
      );
      final gate = Completer<void>();
      runtime.gate = gate;

      final button = find.byKey(const Key('login_forgot_info'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final pushed = container
          .read(goRouterProvider)
          .routerDelegate
          .currentConfiguration
          .matches
          .where(
            (match) => match.matchedLocation.startsWith(Routes.forgotInfo),
          );
      expect(pushed, hasLength(1));
      expect(runtime.calls, 1);
    });

    testWidgets('con sesion y onboarding pendiente, /forgot-info/pending no '
        'se redirige', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: _pendingRepository(),
        profileSource: const _ProfileSource(),
        reactivation: FakeReactivationRepository(),
        environment: hooking,
      );
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt'),
            onboarding: OnboardingRequirement.personal,
          );
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        AccountRecoveryRoutes.pendingLookup,
      );
      expect(find.text(toolTitle), findsNothing);
    });

    testWidgets('con sesion de empresa pendiente, /activate/juridica/... no '
        'se redirige', (tester) async {
      const company = User(
        id: 2,
        username: 'cooperativa',
        roles: [UserRole.contribuyente],
        taxpayer: TaxpayerIdentity(
          rif: 'J400054435',
          displayName: 'COOPERATIVA TECNO 2021 RI',
          personhood: Personhood.legal,
          regimeCode: '00',
        ),
        hasCompletedOnboarding: false,
      );
      final repository = _MockAuthRepository();
      when(repository.currentUser)
          .thenAnswer((_) async => const Success(company));
      when(
        () => repository.userFor(any()),
      ).thenAnswer((_) async => const Success(company));
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repository,
        sessionIdentity: company.taxpayer,
        environment: hooking,
      );
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt'),
            onboarding: OnboardingRequirement.company,
          );
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        '/activate/juridica/existing/panel',
      );
      expect(find.text(toolTitle), findsNothing);
    });
  });

  group('version minima (Remote Config)', () {
    final storeUrl = Uri.parse('https://apps.apple.com/app/id1');
    final blocking = UpdatePolicy(minimumBuild: 40, updateUrl: storeUrl);

    /// Gate de un telefono con el build 37, ya restaurado como en
    /// `bootstrap()`.
    Future<UpdateGate> gateWith(FakeUpdatePolicySource source) async {
      final gate = UpdateGate(source, installedBuild: () async => 37);
      addTearDown(gate.dispose);
      await gate.restore();
      return gate;
    }

    testWidgets('sin sesion, el splash termina en «Actualiza la app» y '
        '«Actualizar» abre la pagina de la consola', (tester) async {
      final links = _UpdateLinks();
      final container = await _pumpApp(
        tester,
        withSession: false,
        updates: await gateWith(
          FakeUpdatePolicySource(cachedPolicy: blocking),
        ),
        links: links,
      );

      expect(_currentLocation(tester, container), Routes.updateRequired);
      expect(find.text(UpdateRequiredScreen.title), findsOneWidget);

      await tester.tap(find.byKey(const Key('update_required_open')));
      await tester.pumpAndSettle();

      expect(links.opened, [storeUrl]);
    });

    testWidgets('con sesion tampoco pasa, ni yendo a mano al Inicio', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        updates: await gateWith(
          FakeUpdatePolicySource(cachedPolicy: blocking),
        ),
      );

      container.read(goRouterProvider).go(Routes.home);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.updateRequired);
    });

    testWidgets('sin pagina en la consola no hay boton', (tester) async {
      await _pumpApp(
        tester,
        withSession: false,
        updates: await gateWith(
          FakeUpdatePolicySource(
            cachedPolicy: const UpdatePolicy(minimumBuild: 40),
          ),
        ),
      );

      expect(find.byKey(const Key('update_required_open')), findsNothing);
      expect(
        find.text(UpdateRequiredScreen.messageWithoutLink),
        findsOneWidget,
      );
    });

    testWidgets('si la consola sube el minimo con la app abierta, la lleva '
        'a actualizar', (tester) async {
      final source = FakeUpdatePolicySource();
      final gate = await gateWith(source);
      final container = await _pumpApp(
        tester,
        withSession: false,
        updates: gate,
      );
      expect(_currentLocation(tester, container), Routes.login);

      source.remotePolicy = blocking;
      await gate.refresh();
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.updateRequired);
    });

    testWidgets('si la consola baja el minimo, sale al login', (tester) async {
      final source = FakeUpdatePolicySource(cachedPolicy: blocking);
      final gate = await gateWith(source);
      final container = await _pumpApp(
        tester,
        withSession: false,
        updates: gate,
      );
      expect(_currentLocation(tester, container), Routes.updateRequired);

      await gate.refresh();
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('un build igual al minimo entra normal', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        updates: await gateWith(
          FakeUpdatePolicySource(
            cachedPolicy: const UpdatePolicy(minimumBuild: 37),
          ),
        ),
      );

      expect(_currentLocation(tester, container), Routes.login);
    });
  });

  group('guard del router', () {
    testWidgets('sin sesion, la entrada es /login', (tester) async {
      final container = await _pumpApp(tester, withSession: false);

      expect(_currentLocation(tester, container), Routes.login);

      container.read(goRouterProvider).go(Routes.home);
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        Routes.login,
        reason: 'navegar a mano a /home no debe saltear el guard',
      );
    });

    testWidgets('sin sesion, /login sigue siendo alcanzable', (tester) async {
      // /login es publica y es la entrada: si el guard la redirigiera,
      // nadie podria entrar nunca.
      final container = await _pumpApp(tester, withSession: false);

      container.read(goRouterProvider).go(Routes.login);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('sin sesion, las publicas no rebotan', (tester) async {
      final container = await _pumpApp(tester, withSession: false);

      // El aviso del entorno es publico pero, sin bloqueo, vuelve al login
      // (ver el grupo «entorno comprometido»).
      for (final route in Routes.publicRoutes.difference({
        Routes.unsafeEnvironment,
      })) {
        container.read(goRouterProvider).go(route);
        await tester.pumpAndSettle();

        expect(
          _currentLocation(tester, container),
          route,
          reason: '$route esta en publicRoutes y no deberia redirigir',
        );
      }
    });

    testWidgets('una ruta protegida nueva queda protegida por defecto', (
      tester,
    ) async {
      // El default seguro: lo que no esta en publicRoutes requiere sesion.
      final container = await _pumpApp(tester, withSession: false);

      container.read(goRouterProvider).go(Routes.home);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('con sesion, el splash redirige a /home', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('con sesion, /login redirige a /home', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      for (final route in [Routes.login]) {
        container.read(goRouterProvider).go(route);
        await tester.pumpAndSettle();

        expect(_currentLocation(tester, container), Routes.home);
      }
    });

    testWidgets('con sesion, ayuda y privacidad siguen alcanzables', (
      tester,
    ) async {
      // Son publicas pero tambien utiles con la sesion abierta: el guard no
      // debe empujarlas a /home.
      final container = await _pumpApp(tester, withSession: true);

      container.read(goRouterProvider).go(Routes.help);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.help);
    });

    testWidgets('un logout expulsa al login sin navegar a mano', (
      tester,
    ) async {
      // Este es el camino que usa el AuthInterceptor cuando el refresh falla:
      // no navega, solo cambia el estado de sesion.
      final container = await _pumpApp(tester, withSession: true);
      expect(_currentLocation(tester, container), Routes.home);

      await container.read(sessionControllerProvider).forceLogout();
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('el Inicio ya no ofrece cerrar sesión', (tester) async {
      final container = await _pumpApp(tester, withSession: true);
      expect(_currentLocation(tester, container), Routes.home);

      // El boton salio del encabezado y vive en la pestaña Perfil, que tiene
      // su propio test en `profile_screens_test.dart`. Que la sesion cerrada
      // expulse al login lo cubre el test anterior, que la cierra por
      // el controlador y no por un tap.
      expect(find.byKey(const Key('home_logout_button')), findsNothing);
    });

    testWidgets('un login lleva a /home sin navegar a mano', (tester) async {
      final container = await _pumpApp(tester, withSession: false);
      expect(_currentLocation(tester, container), Routes.login);

      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'a'),
          );
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('entrar desde el login muestra Preparando tu inicio', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: false);

      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'a'),
          );
      await tester.pump();
      await tester.pump();

      expect(container.read(homeEntryProvider), isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('abrir la app con la sesion guardada no la muestra', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      expect(container.read(homeEntryProvider), isFalse);
    });

    testWidgets('con sesion y sin responder, cae en el alta de avisos', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        answeredNotifications: false,
      );

      expect(_currentLocation(tester, container), Routes.notificationSetup);

      container.read(goRouterProvider).go(Routes.home);
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        Routes.notificationSetup,
        reason: 'navegar a mano a /home no debe saltear el alta de avisos',
      );
    });

    testWidgets('al responder el alta de avisos, pasa a /home', (tester) async {
      // La pantalla no navega: escribe la preferencia y el guard reacciona.
      final container = await _pumpApp(
        tester,
        withSession: true,
        answeredNotifications: false,
      );
      expect(_currentLocation(tester, container), Routes.notificationSetup);

      await container
          .read(appPreferencesProvider)
          .saveNotificationChoice(categories: const {'obligations'});
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('el alta de avisos no aparece sin sesion', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        answeredNotifications: false,
      );

      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('con el alta pendiente, privacidad sigue alcanzable', (
      tester,
    ) async {
      // Abrir un enlace legal no puede desviar a nadie al alta de avisos.
      final container = await _pumpApp(
        tester,
        withSession: true,
        answeredNotifications: false,
      );

      container.read(goRouterProvider).go(Routes.privacy);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.privacy);
    });

    testWidgets('«Configurar qué recibir» abre las preferencias', (
      tester,
    ) async {
      // Como el prototipo: el alta lleva a las preferencias, y elegir ahi
      // cuenta como respuesta.
      final container = await _pumpApp(
        tester,
        withSession: true,
        answeredNotifications: false,
      );

      await tester.ensureVisible(find.text('Configurar qué recibir'));
      await tester.tap(find.text('Configurar qué recibir'));
      await tester.pumpAndSettle();
      expect(
        _currentLocation(tester, container),
        NotificationsRoutes.preferences,
      );

      await container
          .read(appPreferencesProvider)
          .saveNotificationChoice(categories: const {'obligations'});
      await tester.pumpAndSettle();
      expect(
        _currentLocation(tester, container),
        NotificationsRoutes.preferences,
        reason: 'guardar una preferencia no saca de la pantalla',
      );

      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('el Inicio monta la barra con las cinco pestañas en orden', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      expect(_currentLocation(tester, container), Routes.home);
      final keys = [
        'home_tab_inicio',
        'home_tab_cartelera',
        'home_tab_calendario',
        'home_tab_servicios',
        'home_tab_perfil',
      ];
      final xs = [
        for (final key in keys) tester.getCenter(find.byKey(Key(key))).dx,
      ];
      expect(xs, orderedEquals([...xs]..sort()));
      for (final key in ['home_tab_facturas', 'home_tab_documentos']) {
        expect(find.byKey(Key(key)), findsNothing, reason: '$key ya no va');
      }
    });

    testWidgets('la pestaña activa lleva la pastilla azul suave', (
      tester,
    ) async {
      await _pumpApp(tester, withSession: true);

      Color? pill(String key) {
        final box = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(AnimatedContainer),
          ),
        );
        return (box.decoration as BoxDecoration?)?.color;
      }

      expect(pill('home_tab_inicio'), AppColors.brand50);
      expect(pill('home_tab_perfil'), isNot(AppColors.brand50));
    });

    testWidgets('Servicios abre la lista personal en el perfil personal', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      await tester.tap(find.byKey(const Key('home_tab_servicios')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.homeServices);
      expect(find.byType(ServicesScreen), findsOneWidget);
      expect(find.byType(CompanyMoreScreen), findsNothing);
    });

    testWidgets('Cartelera fiscal de Servicios abre la pestaña Cartelera', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      await tester.tap(find.byKey(const Key('home_tab_servicios')));
      await tester.pumpAndSettle();

      final row = find.byKey(const Key('services_row_portfolio'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.homePortfolio);
    });

    testWidgets('Servicios abre el menu de la empresa en su perfil, y cambia '
        'con el perfil', (tester) async {
      final container = await _pumpApp(tester, withSession: true);
      await tester.tap(find.byKey(const Key('home_tab_servicios')));
      await tester.pumpAndSettle();

      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(find.byType(CompanyMoreScreen), findsOneWidget);
      expect(find.byType(ServicesScreen), findsNothing);
    });

    testWidgets('tocar una pestaña cambia de rama', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      await tester.tap(find.byKey(const Key('home_tab_cartelera')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.homePortfolio);
    });

    testWidgets('la pestaña Calendario es la misma en los dos perfiles', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      await tester.tap(find.byKey(const Key('home_tab_calendario')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.homeCalendar);
      expect(find.byType(CalendarScreen), findsOneWidget);

      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(find.byType(CalendarScreen), findsOneWidget);
    });

    testWidgets('el avatar del Inicio abre la hoja Cambiar de perfil', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      final before = _currentLocation(tester, container);

      await tester.tap(find.bySemanticsLabel('Cambiar de perfil'));
      await tester.pumpAndSettle();

      // Es una hoja, no una ruta: la ubicacion no cambia.
      expect(_currentLocation(tester, container), before);
      expect(find.byKey(const Key('profile_sheet_requests')), findsOneWidget);
      expect(find.text('Seleccionar perfil'), findsNothing);
      // En el navegador raiz, por encima de la barra de pestañas (kit z-60).
      final sheet = tester.element(
        find.byKey(const Key('profile_sheet_requests')),
      );
      expect(
        Navigator.of(sheet),
        same(Navigator.of(sheet, rootNavigator: true)),
      );
    });

    testWidgets('Solicitudes e invitaciones de la hoja abre las solicitudes', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      container
          .read(pendingCompanyRequestsProvider.notifier)
          .record(
            const PendingCompanyRequest(
              rif: 'J000000011',
              document: 'V-33333333',
              role: 'Autorizado',
            ),
          );
      await tester.tap(find.bySemanticsLabel('Cambiar de perfil'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('profile_sheet_requests')));
      await tester.pumpAndSettle();

      // La ubicacion no trae el `?vista=requests`.
      expect(_currentLocation(tester, container), ProfileRoutes.companies);
    });

    testWidgets('el acceso Mis empresas del Inicio abre Empresas', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      await _centerAndTap(tester, find.text('Accesos y solicitudes'));

      expect(_currentLocation(tester, container), ProfileRoutes.companies);
    });

    testWidgets('con perfil de empresa tampoco hay pestaña de facturas', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_tab_facturación')), findsNothing);
    });

    testWidgets('con perfil de empresa la barra es la misma', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      for (final key in [
        'home_tab_inicio',
        'home_tab_cartelera',
        'home_tab_calendario',
        'home_tab_servicios',
        'home_tab_perfil',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: 'falta $key');
      }
    });

    testWidgets('el Estado de cuenta se abre empujado en el perfil personal', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      // Sin `await`: el future de `push` recien completa al cerrar la ruta.
      unawaited(
        container.read(goRouterProvider).push(AccountStatementRoutes.screen),
      );
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        AccountStatementRoutes.screen,
      );
      expect(find.text('Estado de cuenta'), findsOneWidget);
      expect(
        find.byKey(const Key('statement_view_no-conciliados')),
        findsNothing,
      );
    });

    testWidgets('en el perfil de empresa suma No conciliados y abre la vista '
        'pedida', (tester) async {
      final container = await _pumpApp(tester, withSession: true);
      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      unawaited(
        container
            .read(goRouterProvider)
            .push(AccountStatementRoutes.unreconciled),
      );
      await tester.pumpAndSettle();

      expect(find.text('Estado de cuenta'), findsOneWidget);
      expect(
        find.byKey(const Key('statement_view_no-conciliados')),
        findsOneWidget,
      );
      expect(find.text('Todos tus pagos están conciliados'), findsOneWidget);
    });

    testWidgets('una fila abre su detalle y vuelve', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      unawaited(
        container.read(goRouterProvider).push(AccountStatementRoutes.screen),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('IVA de marzo 2025'));
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        AccountStatementRoutes.detail,
      );
      expect(find.text('Número de documento'), findsOneWidget);
    });

    testWidgets(
      'volver a Inicio desde otra pestaña pide de nuevo el carrusel',
      (
        tester,
      ) async {
        // El contrato de backend pide tarjetas frescas en cada entrada: cambian
        // con los pagos y con el dia, y la rama de Inicio sigue montada.
        final carousel = _CountingCarousel();
        await _pumpApp(tester, withSession: true, homeCarousel: carousel);
        expect(carousel.calls, 1);

        await tester.tap(find.byKey(const Key('home_tab_calendario')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('home_tab_inicio')));
        await tester.pumpAndSettle();
        expect(carousel.calls, 2);

        // Tocar Inicio estando en Inicio no vuelve a pedirlo.
        await tester.tap(find.byKey(const Key('home_tab_inicio')));
        await tester.pumpAndSettle();
        expect(carousel.calls, 2);
      },
    );

    testWidgets('sin USE_FAKE_AUTH, Mi Cartelera Fiscal no existe', (
      tester,
    ) async {
      // Sus requerimientos no tienen backend: no se muestran de ejemplo.
      final container = await _pumpApp(tester, withSession: true);
      final configuration = container.read(goRouterProvider).configuration;

      for (final path in [
        PortfolioRoutes.requirements,
        PortfolioRoutes.certificate,
        PortfolioRoutes.requirementPath('r1'),
      ]) {
        expect(
          configuration.findMatch(Uri.parse(path)).isError,
          isTrue,
          reason: path,
        );
      }
    });

    testWidgets('cambiar a empresa desde Perfil se queda en Perfil', (
      tester,
    ) async {
      // Perfil es la rama 3 y ahora existe en las dos barras: cambiar de
      // perfil ya no la deja huerfana.
      final container = await _pumpApp(tester, withSession: true);
      container.read(goRouterProvider).go(Routes.homeProfile);
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.homeProfile);

      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.homeProfile);
    });

    testWidgets('Domicilio fiscal abre el detalle de addresses/me', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        profileSource: const _ProfileSource(),
      );
      container.read(goRouterProvider).go(Routes.homeProfile);
      await tester.pumpAndSettle();

      expect(
        find.text('CARACAS, MUNICIPIO LIBERTADOR'),
        findsOneWidget,
      );

      await _centerAndTap(
        tester,
        find.byKey(const Key('profile_menu_address')),
      );

      // El detalle ya no sale de profile/me sino de la lectura del
      // domicilio, que en este arnes es la demo.
      expect(_currentLocation(tester, container), '/perfil/domicilio');
      expect(find.byKey(const Key('fiscal_address_summary')), findsOneWidget);
    });

    testWidgets('Cambiar clave frenada por intentos apaga el envio y lo '
        'recuerda', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        profileSource: const _ProfileSource(),
        passwordChange: _SpyPasswordChange(),
        sessionUsername: 'vgonzalez',
      );
      container.read(goRouterProvider).go(ProfileRoutes.changePassword);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('change_password_current')),
        'Frenada_123',
      );
      await tester.enterText(
        find.byKey(const Key('change_password_new')),
        'Abc_1235',
      );
      await tester.enterText(
        find.byKey(const Key('change_password_confirm')),
        'Abc_1235',
      );
      await tester.pump();
      final submit = find.byKey(const Key('change_password_submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('current_password_lock_banner')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('change_password_error')), findsNothing);
      expect(
        tester
            .widget<ButtonStyleButton>(
              find.descendant(
                of: submit,
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed,
        isNull,
      );
      // El mismo freno apaga la activacion de la biometria.
      expect(
        container.read(currentPasswordLockProvider('vgonzalez')),
        isNotNull,
      );
      await tester.pumpWidget(const SizedBox());
      container.dispose();
    });

    testWidgets('Cambiar clave cambia la de la cuenta y vuelve a Seguridad', (
      tester,
    ) async {
      final change = _SpyPasswordChange();
      final container = await _pumpApp(
        tester,
        withSession: true,
        profileSource: const _ProfileSource(),
        passwordChange: change,
      );
      container.read(goRouterProvider).go(Routes.homeProfile);
      await tester.pumpAndSettle();

      Future<void> tapKey(String key) async {
        final target = find.byKey(Key(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester.runAsync(
        () => container
            .read(biometricCredentialStoreProvider)
            .save(
              const BiometricDeviceRecord(
                credentialId: 'cred-1',
                username: 'vgonzalez',
              ),
            ),
      );

      // Directo al formulario, sin la pantalla intermedia de Seguridad.
      await tapKey('profile_menu_changePassword');
      expect(_currentLocation(tester, container), ProfileRoutes.changePassword);

      // Una clave actual incorrecta avisa del freno de 3 intentos.
      await tester.enterText(
        find.byKey(const Key('change_password_current')),
        'Mala_123',
      );
      await tester.enterText(
        find.byKey(const Key('change_password_new')),
        'Abc_1235',
      );
      await tester.enterText(
        find.byKey(const Key('change_password_confirm')),
        'Abc_1235',
      );
      await tester.pump();
      await tapKey('change_password_submit');
      expect(
        find.text(CurrentPasswordLockCodes.wrongPasswordMessage),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('change_password_current')),
        'Actual_123',
      );
      await tester.pump();
      final datesBefore = change.lastChangedCalls;
      await tapKey('change_password_submit');

      // «Última vez» en Perfil se vuelve a pedir: la pestaña esta en pausa
      // debajo, asi que se lee para que el provider invalidado recalcule.
      await tester.runAsync(
        () => container.read(passwordChangedAtProvider.future),
      );
      expect(change.lastChangedCalls, greaterThan(datesBefore));
      expect(change.calls, [
        ('Mala_123', 'Abc_1235'),
        ('Actual_123', 'Abc_1235'),
      ]);
      // El backend desactiva el equipo al cambiar la clave: aqui se olvida.
      expect(
        await tester.runAsync(
          () => container.read(biometricCredentialStoreProvider).read(),
        ),
        isNull,
      );
      expect(
        find.text('Tu clave nueva sirve en la app y en la web'),
        findsOneWidget,
      );
      await tapKey('change_password_done');

      // La sesion sigue abierta: el backend no la cierra al cambiar la clave.
      expect(_currentLocation(tester, container), Routes.homeProfile);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
    });

    testWidgets(
      'actualizar el domicilio desde Domicilios llega a Actualizar RIF',
      (tester) async {
        final container = await _pumpApp(
          tester,
          withSession: true,
          profileSource: const _ProfileSource(),
          profileAddresses: _ProfileAddresses(),
        );
        container.read(goRouterProvider).go(Routes.homeProfile);
        await tester.pumpAndSettle();

        await _centerAndTap(
          tester,
          find.byKey(const Key('profile_menu_address')),
        );
        await tester.tap(find.byKey(const Key('fiscal_address_edit_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('fiscal_address_continue')));
        await tester.pumpAndSettle();

        expect(_currentLocation(tester, container), ProfileRoutes.rifUpdate);
        expect(find.text('Paso 2 de 3'), findsOneWidget);
      },
    );

    testWidgets('desde Domicilios, Ver comprobante lleva al comprobante', (
      tester,
    ) async {
      Future<void> tapKey(String key) async {
        final target = find.byKey(Key(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      final container = await _pumpApp(
        tester,
        withSession: true,
        profileSource: const _ProfileSource(),
        profileAddresses: _ProfileAddresses(),
      );
      unawaited(
        container.read(goRouterProvider).push(ProfileRoutes.rifUpdateAddress),
      );
      await tester.pumpAndSettle();

      final road = find.descendant(
        of: find.byKey(const Key('address_field_roadName')),
        matching: find.byType(TextFormField),
      );
      await tester.ensureVisible(road);
      await tester.enterText(road, '10 CORTA');
      await tester.pumpAndSettle();
      await tapKey('rif_update_continue');
      await tapKey('rif_update_send');
      await tapKey('rif_update_view_receipt');

      expect(_currentLocation(tester, container), CredentialsRoutes.taxId);
    });

    group('Ayuda sin sesion', () {
      for (final path in [
        Routes.help,
        Routes.privacy,
        SupportRoutes.contact,
        SupportRoutes.offices,
        SupportRoutes.videos,
      ]) {
        testWidgets('$path no salta al login', (tester) async {
          final container = await _pumpApp(tester, withSession: false);

          container.read(goRouterProvider).go(path);
          await tester.pumpAndSettle();

          expect(_currentLocation(tester, container), path);
        });
      }

      testWidgets('un video corto del Centro de ayuda abre su reproductor', (
        tester,
      ) async {
        debugAvailableHelpVideos = helpVideos;
        addTearDown(() => debugAvailableHelpVideos = null);
        final container = await _pumpApp(tester, withSession: false);

        container.read(goRouterProvider).go(Routes.help);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('help_video_card_usuario')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));

        expect(
          _currentLocation(tester, container),
          SupportRoutes.videoPath('usuario'),
        );
        expect(find.text('Tu usuario del SENIAT'), findsOneWidget);
      });

      testWidgets('un video que no existe cae en la lista', (tester) async {
        final container = await _pumpApp(tester, withSession: false);

        container
            .read(goRouterProvider)
            .go(SupportRoutes.videoPath('no-existe'));
        await tester.pumpAndSettle();

        expect(_currentLocation(tester, container), SupportRoutes.videos);
      });

      testWidgets('sin USE_FAKE_AUTH, chat y reportes no existen', (
        tester,
      ) async {
        // Contestan frases fijas y un numero de caso inventado (B-31).
        final container = await _pumpApp(tester, withSession: false);
        final configuration = container.read(goRouterProvider).configuration;

        for (final path in [
          SupportRoutes.chat,
          SupportRoutes.reportPath(ReportKind.discrepancy),
        ]) {
          expect(
            configuration.findMatch(Uri.parse(path)).isError,
            isTrue,
            reason: path,
          );
        }
      });
    });

    testWidgets('con FACTURACION apagado, /facturas no existe', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      final match = container
          .read(goRouterProvider)
          .configuration
          .findMatch(Uri.parse(Routes.invoices));

      expect(match.isError, isTrue);
    });

    testWidgets('con FACTURACION apagado, ninguna ruta del modulo existe', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      final configuration = container.read(goRouterProvider).configuration;

      for (final path in [
        InvoicingRoutes.newInvoice,
        InvoicingRoutes.newProforma,
        InvoicingRoutes.qrReader,
        InvoicingRoutes.myCode,
        InvoicingRoutes.withholdingBatch,
        InvoicingRoutes.books,
        InvoicingRoutes.certificate,
        InvoicingRoutes.customization,
        InvoicingRoutes.contingency,
        InvoicingRoutes.documentPath('x'),
        InvoicingRoutes.notePath('x', NoteKind.credit),
        InvoicingRoutes.withholdingPath('x'),
        InvoicingRoutes.withholdingVoucherPath('x'),
      ]) {
        expect(
          configuration.findMatch(Uri.parse(path)).isError,
          isTrue,
          reason: path,
        );
      }
    });

    testWidgets('las pantallas sin diseno no existen', (tester) async {
      // Ezequiel, 2026-11-05: si no hay diseno, no hay pantalla pendiente ni
      // boton que lleve a ella.
      final container = await _pumpApp(tester, withSession: true);
      final configuration = container.read(goRouterProvider).configuration;

      for (final path in [
        '/blocked-account',
        '/no-connection',
        '/accessibility',
      ]) {
        expect(
          configuration.findMatch(Uri.parse(path)).isError,
          isTrue,
          reason: path,
        );
      }
    });

    testWidgets('sin solicitud enviada, el estado lleva a Solicitudes', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      container.read(goRouterProvider).go(Routes.accessRequestStatus);
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        ProfileRoutes.companyRequests.split('?').first,
      );
      expect(find.text('No tienes solicitudes enviadas.'), findsOneWidget);
    });

    testWidgets('con varias solicitudes, el estado lleva a Solicitudes', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      container.read(pendingCompanyRequestsProvider.notifier)
        ..record(
          const PendingCompanyRequest(
            rif: 'J000000011',
            document: 'V-33333333',
            role: 'Autorizado',
          ),
        )
        ..record(
          const PendingCompanyRequest(
            rif: 'J000000022',
            document: 'V-33333333',
            role: 'Socio',
          ),
        );

      container.read(goRouterProvider).go(Routes.accessRequestStatus);
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        ProfileRoutes.companyRequests.split('?').first,
      );
      expect(find.text('RIF J000000011'), findsOneWidget);
      expect(find.text('RIF J000000022'), findsOneWidget);
    });

    testWidgets('Ayuda de Perfil abre el Centro de ayuda', (tester) async {
      final container = await _pumpApp(tester, withSession: true);
      container.read(goRouterProvider).go(Routes.homeProfile);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('profile_menu_help')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile_menu_help')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.help);
    });

    testWidgets(
      'Datos personales y RIF: actualizar el domicilio y volver',
      (tester) async {
        final addresses = _ProfileAddresses();
        final container = await _pumpApp(
          tester,
          withSession: true,
          profileSource: const _ProfileSource(),
          profileAddresses: addresses,
        );
        container.read(goRouterProvider).go(Routes.homeProfile);
        await tester.pumpAndSettle();

        // La fila de videos la baja: puede quedar detras de la barra.
        await _centerAndTap(
          tester,
          find.byKey(const Key('profile_menu_taxId')),
        );
        expect(_currentLocation(tester, container), CredentialsRoutes.taxId);
        expect(find.text('Datos personales y RIF'), findsOneWidget);
        expect(find.byKey(const Key('tax_id_credential')), findsOneWidget);

        await tester.tap(find.byKey(const Key('tax_id_update_button')));
        await tester.pumpAndSettle();
        expect(_currentLocation(tester, container), ProfileRoutes.rifUpdate);

        await tester.ensureVisible(
          find.byKey(const Key('rif_update_continue')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('rif_update_continue')));
        await tester.pumpAndSettle();
        final road = find.descendant(
          of: find.byKey(const Key('address_field_roadName')),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(road);
        await tester.enterText(road, '10 CORTA');
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('rif_update_continue')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rif_update_continue')));
        await tester.pumpAndSettle();

        expect(_currentLocation(tester, container), ProfileRoutes.rifUpdate);
        expect(find.text('Cambios solicitados'), findsOneWidget);
        expect(addresses.writes, isEmpty);

        await tester.ensureVisible(find.byKey(const Key('rif_update_send')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('rif_update_send')));
        await tester.pumpAndSettle();

        expect(addresses.writes.single.roadName, '10 CORTA');
        expect(find.text('Actualización enviada'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('rif_update_view_receipt')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('rif_update_view_receipt')));
        await tester.pumpAndSettle();
        expect(_currentLocation(tester, container), CredentialsRoutes.taxId);
      },
    );

    testWidgets('las pestañas y el panel entran en 320px de ancho', (
      tester,
    ) async {
      // Con `Expanded` y ellipsis la barra no debe desbordar. Y el panel
      // tampoco: el hero lleva tres lineas de situacion y en 320x640 su alto
      // natural pasa el de la pantalla, asi que va acotado y con scroll
      // propio. Sin eso, el RenderFlex tira overflow.
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = await _pumpApp(tester, withSession: true);

      expect(_currentLocation(tester, container), Routes.home);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mientras el estado es unknown se queda en el splash', (
      tester,
    ) async {
      // Sin restore(): el controller sigue en unknown, que es el estado real
      // durante la lectura del Keychain.
      final container = ProviderContainer(
        overrides: [
          identityRecoveryRepositoryProvider.overrideWithValue(null),
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          // Bienvenida ya vista: llegan al login desde el splash.
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) => MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: ref.watch(goRouterProvider),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unknown,
      );
      expect(_currentLocation(tester, container), Routes.splash);
      expect(find.byType(SplashScreen), findsOneWidget);
    });
  });

  group('notificaciones push', () {
    testWidgets('tocar una notificacion abre su aviso sobre el Inicio', (
      tester,
    ) async {
      final push = FakePushService();
      final container = await _pumpApp(tester, withSession: true, push: push);

      push.tap(const PushMessage(notificationId: 'n1'));
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        NotificationsRoutes.center,
      );
      expect(find.byType(NotificationCenterScreen), findsOneWidget);
      expect(find.byKey(const Key('notification_sheet')), findsOneWidget);
      expect(find.text('Bienvenido al nuevo SENIAT'), findsWidgets);

      // Apilado, no reemplazado: atras vuelve a donde estaba el usuario.
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('una notificacion sin aviso abre el Centro', (tester) async {
      // Es lo que llega de un mensaje de prueba de la consola de Firebase.
      final push = FakePushService();
      final container = await _pumpApp(tester, withSession: true, push: push);

      push.tap(const PushMessage(title: 'Prueba'));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), NotificationsRoutes.center);
      expect(find.byType(NotificationCenterScreen), findsOneWidget);
    });

    testWidgets('sin sesion, tocar una notificacion no saca al usuario', (
      tester,
    ) async {
      final push = FakePushService();
      final container = await _pumpApp(tester, withSession: false, push: push);

      container.read(goRouterProvider).go(Routes.login);
      await tester.pumpAndSettle();

      push.tap(const PushMessage(notificationId: 'n1'));
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        Routes.login,
        reason: 'el guard lo habria mandado a otra parte a mitad del login',
      );
    });

    testWidgets('con el alta de avisos pendiente, no la saltea', (
      tester,
    ) async {
      final push = FakePushService();
      final container = await _pumpApp(
        tester,
        withSession: true,
        answeredNotifications: false,
        push: push,
      );

      push.tap(const PushMessage(notificationId: 'n1'));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.notificationSetup);
    });

    testWidgets('la notificacion que abrio la app se abre tras el splash', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        push: FakePushService(
          launch: const PushMessage(notificationId: 'n1'),
        ),
      );

      expect(
        _currentLocation(tester, container),
        NotificationsRoutes.center,
      );

      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();
      expect(
        _currentLocation(tester, container),
        Routes.home,
        reason: 'debajo del aviso tiene que estar el Inicio, no el splash',
      );
    });

    testWidgets('sin sesion, la notificacion de arranque se descarta', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        push: FakePushService(
          launch: const PushMessage(notificationId: 'n1'),
        ),
      );

      expect(_currentLocation(tester, container), Routes.login);
      expect(
        container.read(pushLaunchProvider),
        isNull,
        reason:
            'abrirla despues del login seria una navegacion que nadie pidio',
      );
    });
  });

  group('login del onboarding', () {
    final loginPath = OnboardingRoutes.pathFor(
      OnboardingRoutes.login,
      AccountSituation.existingUser,
    );

    testWidgets('con sesion y el alta pendiente, el flujo apilado sigue', (
      tester,
    ) async {
      // El login de "ya tengo cuenta" abre sesion a mitad del flujo: si el
      // guard mandara al alta de avisos, la activacion no podria terminarse.
      final container = await _pumpApp(
        tester,
        withSession: true,
        answeredNotifications: false,
      );

      unawaited(container.read(goRouterProvider).push(loginPath));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), loginPath);
    });

    testWidgets('usa el login real, con captcha, y avanza con sesion', (
      tester,
    ) async {
      final repository = _MockAuthRepository();
      final captcha = _MockCaptchaRepository();
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(true));
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Success(AuthTokens(accessToken: 'jwt-real')),
      );
      // Con latencia, como la red real. Sin ella el `push` a la busqueda de
      // cuenta le gana al refresh del router y esconde la carrera: abrir la
      // sesion re-evalua el guard con la URI base del stack (`/login`), y
      // en el dispositivo eso mandaba al Inicio antes de que `/me` volviera.
      // Con el onboarding pendiente: quien ya lo hizo va al Inicio.
      when(repository.currentUser).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        return const Success(_pendingUser);
      });
      when(() => repository.userFor(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        return const Success(_pendingUser);
      });

      // Como en la app: el login es la ultima navegacion declarativa y
      // el flujo se apila con `push`. La URI del router se queda en
      // `/login`, y un guard que solo mirara esa URI mandaria al Inicio al
      // abrirse la sesion.
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repository,
        captchaRepository: captcha,
        profileSource: const _ProfileSource(),
      );
      expect(_currentLocation(tester, container), Routes.login);
      unawaited(container.read(goRouterProvider).push(loginPath));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('onboarding_login_user')),
        'vgonzalez12345678',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding_login_password')),
        'Clave123*',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'gyq8jz',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      // Pasos fijos y no pumpAndSettle: la pantalla siguiente tiene spinner.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      verify(
        () => captcha.verifyCaptcha(token: 'captcha-1', code: 'GYQ8JZ'),
      ).called(1);
      verify(
        () => repository.login(
          username: 'vgonzalez12345678',
          password: 'Clave123*',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
      expect(
        _currentLocation(tester, container),
        AccountRecoveryRoutes.pendingLookup,
      );

      // Con la sesion ya abierta sigue el recorrido de la reactivacion: la
      // busqueda de cuenta termina sola y lleva a la intro, sin que el guard
      // lo desvie al Inicio ni al alta de avisos.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(_currentLocation(tester, container), AccountRecoveryRoutes.root);

      // La cedula asociada es la del padron, no la de demo, con el usuario
      // de la sesion. Es tambien la que despues recibe SAIME.
      await tester.tap(find.byKey(const Key('recover_data_start')));
      await tester.pumpAndSettle();
      expect(find.text('Tu cédula asociada a la cuenta'), findsOneWidget);
      expect(find.text('EZEQUIEL FRIAS'), findsOneWidget);
      expect(find.text('Usuario ${_user.username}'), findsOneWidget);
      expect(find.text('V-26.•••.693'), findsOneWidget);
      expect(container.read(accountRecoveryFlowProvider).serial, 'V-26848693');
    });

    testWidgets('una cuenta con el onboarding hecho va directo al Inicio', (
      tester,
    ) async {
      final repository = _MockAuthRepository();
      final captcha = _MockCaptchaRepository();
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(true));
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Success(AuthTokens(accessToken: 'jwt-real')),
      );
      when(repository.currentUser)
          .thenAnswer((_) async => const Success(_user));
      when(
        () => repository.userFor(any()),
      ).thenAnswer((_) async => const Success(_user));

      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repository,
        captchaRepository: captcha,
        profileSource: const _ProfileSource(),
      );
      unawaited(container.read(goRouterProvider).push(loginPath));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('onboarding_login_user')),
        'vgonzalez12345678',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding_login_password')),
        'Clave123*',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'gyq8jz',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.none,
      );
      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('con credenciales incorrectas se queda y muestra el error', (
      tester,
    ) async {
      final repository = _MockAuthRepository();
      final captcha = _MockCaptchaRepository();
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(true));
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          UnauthorizedFailure(message: 'Usuario o contraseña incorrectos.'),
        ),
      );

      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repository,
        captchaRepository: captcha,
      );
      container.read(goRouterProvider).go(loginPath);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('onboarding_login_user')),
        'vgonzalez12345678',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding_login_password')),
        'mala',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'GYQ8JZ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), loginPath);
      expect(find.text('Usuario o clave incorrectos'), findsOneWidget);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
    });

    testWidgets('un 423 de signin pinta el aviso de bloqueo y no su texto', (
      tester,
    ) async {
      final repository = _MockAuthRepository();
      final captcha = _MockCaptchaRepository();
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(true));
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          RateLimitedFailure(
            message: SignInLockoutCodes.message,
            code: SignInLockoutCodes.locked,
            retryAfter: Duration(minutes: 5),
          ),
        ),
      );

      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repository,
        captchaRepository: captcha,
      );
      container.read(goRouterProvider).go(loginPath);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('onboarding_login_user')),
        'vgonzalez12345678',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding_login_password')),
        'mala',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'GYQ8JZ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sign_in_lock_banner')), findsOneWidget);
      expect(find.text(SignInLockoutCodes.message), findsNothing);
      expect(find.text('Usuario o clave incorrectos'), findsNothing);

      // Sin esto el timer del bloqueo queda pendiente al terminar el test.
      container.read(signInLockoutProvider.notifier).clear();
    });
  });

  group('una empresa que entra por el login general', () {
    // Desde el 2026-10-29 el acceso empresarial del onboarding no inicia
    // sesion (identifica la empresa por `onboarding/legal`). Una sesion de
    // empresa siempre va al panel a decir quien opera. El campo del login ya
    // solo acepta el RIF de persona natural: el usuario de abajo es de prueba y
    // lo que se cuida es a donde va esa sesion.

    const company = TaxpayerIdentity(
      rif: 'J400054435',
      displayName: 'COOPERATIVA TECNO 2021 RI',
      personhood: Personhood.legal,
      regimeCode: '00',
    );

    /// Repositorio cuyo login entra y cuyo `/me` responde [user].
    _MockAuthRepository repositoryFor(User user) {
      final repository = _MockAuthRepository();
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Success(AuthTokens(accessToken: 'jwt-empresa')),
      );
      when(repository.currentUser).thenAnswer((_) async => Success(user));
      when(() => repository.userFor(any())).thenAnswer(
        (_) async => Success(user),
      );
      return repository;
    }

    _MockCaptchaRepository okCaptcha() {
      final captcha = _MockCaptchaRepository();
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(true));
      return captcha;
    }

    /// Inicia sesion en el login general con la cuenta de la empresa.
    Future<void> submitCompanyLogin(
      WidgetTester tester,
      ProviderContainer container,
    ) async {
      container.read(goRouterProvider).go(Routes.login);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('login_username_field')),
        'V123456783',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'Clave123*',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'gyq8jz',
      );
      await tester.pump();
      // El login se desplaza: el boton queda por debajo del borde.
      await tester.ensureVisible(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login_submit_button')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('la empresa entra con captcha y sigue a su panel', (
      tester,
    ) async {
      final repository = repositoryFor(
        const User(
          id: 2,
          username: 'cooperativa',
          roles: [UserRole.contribuyente],
          taxpayer: company,
          hasCompletedOnboarding: false,
        ),
      );
      final captcha = okCaptcha();
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repository,
        captchaRepository: captcha,
        sessionIdentity: company,
      );

      await submitCompanyLogin(tester, container);
      await tester.pumpAndSettle();

      verify(
        () => captcha.verifyCaptcha(token: 'captcha-1', code: 'GYQ8JZ'),
      ).called(1);
      verify(
        () => repository.login(
          username: 'V123456783',
          password: 'Clave123*',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.company,
      );
      expect(
        _currentLocation(tester, container),
        CompanyRoutes.pathFor(
          CompanyRoutes.panel,
          CompanySituation.existingUser,
        ),
      );
      // La empresa del panel es la de la sesion, no la de demo.
      expect(find.textContaining('COOPERATIVA TECNO 2021 RI'), findsWidgets);
      expect(find.textContaining('J400054435'), findsWidgets);
    });

    testWidgets('una activacion abandonada no se cuela en el login general', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repositoryFor(
          const User(
            id: 2,
            username: 'cooperativa',
            roles: [UserRole.contribuyente],
            taxpayer: company,
            hasCompletedOnboarding: false,
          ),
        ),
        captchaRepository: okCaptcha(),
        sessionIdentity: company,
      );
      // Alguien empezo a activar otra empresa por el camino A y la dejo a
      // medias: su identificacion quedo en el estado del flujo.
      final notifier = container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );

      await submitCompanyLogin(tester, container);
      await tester.pumpAndSettle();

      // El panel es el de la empresa de la sesion, no una activacion.
      expect(find.textContaining('COOPERATIVA TECNO 2021 RI'), findsWidgets);
      expect(find.textContaining('INVERSIONES ORINOCO'), findsNothing);
      expect(find.text('Personas registradas en SAREN'), findsNothing);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('authorized_identity_field')),
          matching: find.byType(EditableText),
        ),
        '12345678',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('authorized_identity_submit')));
      await tester.pumpAndSettle();

      // Sin la identificacion vieja, el login de la persona vuelve a exigir
      // que este asociada a la empresa.
      final data = container.read(companyOnboardingProvider);
      expect(data.legalIdentification, isNull);
      expect(data.company?.rif, 'J400054435');
    });

    testWidgets('una empresa con el onboarding de /me hecho va al panel', (
      tester,
    ) async {
      // Una empresa no lee ese claim (2026-10-29): siempre pregunta quien
      // opera.
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: repositoryFor(
          const User(
            id: 2,
            username: 'cooperativa',
            roles: [UserRole.contribuyente],
            taxpayer: company,
          ),
        ),
        captchaRepository: okCaptcha(),
        sessionIdentity: company,
      );

      await submitCompanyLogin(tester, container);

      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.company,
      );
      expect(
        _currentLocation(tester, container),
        '/activate/juridica/existing/panel',
      );
    });
  });

  group('la persona que opera la empresa inicia sesion con su usuario', () {
    // Camino A: la empresa ya entro con su cuenta y el guard la trajo a su
    // panel. Ahi se escribe la cedula de quien la opera, y esa persona
    // inicia sesion con su propio usuario. El camino B hace lo mismo desde
    // el panel de la empresa encontrada por su RIF: ver su grupo al final.
    const company = TaxpayerIdentity(
      rif: 'J400054435',
      displayName: 'COOPERATIVA TECNO 2021 RI',
      personhood: Personhood.legal,
      regimeCode: '00',
    );
    const companyUser = User(
      id: 2,
      username: 'cooperativa',
      roles: [UserRole.contribuyente],
      taxpayer: company,
      hasCompletedOnboarding: false,
    );
    const typedId = '12345678';
    final operatorLoginPath = CompanyRoutes.pathFor(
      CompanyRoutes.operatorLogin,
      CompanySituation.existingUser,
    );

    /// Persona con la cedula [rif], asociada a la cooperativa si
    /// [associated].
    User person({
      String rif = 'V123456784',
      bool associated = true,
      bool onboarded = false,
      String? idNumber,
    }) => User(
      id: 7,
      username: 'vperez',
      idNumber: idNumber,
      roles: const [UserRole.contribuyente],
      taxpayer: TaxpayerIdentity(
        rif: rif,
        displayName: 'PEDRO PÉREZ',
        personhood: Personhood.natural,
        regimeCode: '00',
      ),
      links: SessionLinks(
        companies: [
          if (associated)
            const SessionCompany(
              rif: 'J400054435',
              legalName: 'COOPERATIVA TECNO 2021 RI',
              relations: ['Accionista'],
            ),
        ],
      ),
      hasCompletedOnboarding: onboarded,
    );

    /// Login que entra como [operator]. Antes de el, la sesion abierta es la
    /// de [current].
    _MockAuthRepository loginAs(User operator, {required User current}) {
      final repository = _MockAuthRepository();
      when(repository.currentUser).thenAnswer((_) async => Success(current));
      when(
        () => repository.userFor(any()),
      ).thenAnswer((_) async => Success(operator));
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Success(AuthTokens(accessToken: 'jwt-persona')),
      );
      return repository;
    }

    _MockCaptchaRepository validCaptcha() {
      final captcha = _MockCaptchaRepository();
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(true));
      return captcha;
    }

    /// Sesion de la cooperativa abierta, con el panel a la vista. El login
    /// que venga despues entra como [operator].
    Future<ProviderContainer> companyPanel(
      WidgetTester tester,
      User operator, {
      _SpySwitch? switcher,
      OnboardingSessionRepository? sessions,
      TaxpayerProfileSource profileSource = const _ProfileSource(),
      ReactivationRepository? reactivation,
      CompanyAccessRepository? access,
      CompanyRegistration registration = CompanyRegistration.activated,
    }) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        companyAccess: access ?? _StandingAccess(CompanyAccessStanding.linked),
        companyRegistration: registration,
        identifiedCompanyRif: 'J400054435',
        authRepository: loginAs(operator, current: companyUser),
        captchaRepository: validCaptcha(),
        profileSource: profileSource,
        sessionIdentity: company,
        switcher: switcher,
        sessions: sessions,
        reactivation: reactivation,
        bypass: reactivation == null ? null : _RecordingBypass(),
        biometrics: reactivation == null ? null : const _ApprovingBiometrics(),
      );
      expect(
        _currentLocation(tester, container),
        CompanyRoutes.pathFor(
          CompanyRoutes.panel,
          CompanySituation.existingUser,
        ),
      );
      return container;
    }

    Future<void> writeId(WidgetTester tester) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('authorized_identity_field')),
          matching: find.byType(EditableText),
        ),
        typedId,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('authorized_identity_submit')));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
    }

    Future<void> submitLogin(WidgetTester tester) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('onboarding_login_user')),
          matching: find.byType(EditableText),
        ),
        'vperez',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding_login_password')),
        'Clave123*',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'gyq8jz',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('onboarding_login_submit')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      // Pasos fijos: la busqueda de cuenta que puede venir tiene spinner.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets(
      'una solicitud rechazada inicia sesion antes de ver su estado',
      (
        tester,
      ) async {
        final container = await companyPanel(tester, person());

        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('authorized_identity_field')),
            matching: find.byType(EditableText),
          ),
          '66666666',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('authorized_identity_submit')));
        await tester.pumpAndSettle();

        expect(_currentLocation(tester, container), operatorLoginPath);
        expect(find.text('No fue posible aprobar la solicitud'), findsNothing);
      },
    );

    testWidgets('la cedula del panel lleva al login de la persona', (
      tester,
    ) async {
      final container = await companyPanel(tester, person());

      await writeId(tester);

      expect(_currentLocation(tester, container), operatorLoginPath);
      expect(
        find.text('Usa tu cuenta de persona natural'),
        findsOneWidget,
      );
      // Todavia no entro nadie: la sesion sigue siendo la de la empresa.
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'a',
      );
      expect(
        container.read(companyOnboardingProvider).person?.idNumber,
        typedId,
      );
    });

    testWidgets('con una sesion abierta de la persona avisa, y «Cancelar» '
        'deja la de la empresa', (tester) async {
      final container = await companyPanel(tester, person());
      final repository =
          container.read(authRepositoryProvider) as _MockAuthRepository;
      when(
        () => repository.hasActiveSession(any()),
      ).thenAnswer((_) async => const Success(true));
      await writeId(tester);

      await submitLogin(tester);

      expect(find.text(ActiveSessionSheet.title), findsOneWidget);
      verify(() => repository.hasActiveSession('vperez')).called(1);
      await tester.tap(find.byKey(ActiveSessionSheet.cancelKey));
      await tester.pumpAndSettle();

      verifyNever(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      );
      expect(_currentLocation(tester, container), operatorLoginPath);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'a',
      );
      expect(container.read(authProvider).hasError, isFalse);
    });

    testWidgets('con una sesion abierta de la persona, «Continuar» entra', (
      tester,
    ) async {
      final container = await companyPanel(tester, person());
      final repository =
          container.read(authRepositoryProvider) as _MockAuthRepository;
      when(
        () => repository.hasActiveSession(any()),
      ).thenAnswer((_) async => const Success(true));
      await writeId(tester);

      await submitLogin(tester);
      await tester.tap(find.byKey(ActiveSessionSheet.continueKey));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-persona',
      );
    });

    testWidgets('la cuenta de otra persona se rechaza sin tocar la sesion', (
      tester,
    ) async {
      final container = await companyPanel(
        tester,
        person(rif: 'V876543210'),
      );
      await writeId(tester);

      await submitLogin(tester);
      await tester.pumpAndSettle();

      // Riverpod 3 conserva el valor anterior en un `AsyncError`: con la
      // sesion de la empresa abierta, el login fallido seguia "autenticado"
      // para quien solo miraba `.value`, y la pantalla avanzaba igual.
      expect(_currentLocation(tester, container), operatorLoginPath);
      expect(
        find.text(
          CompanyOnboarding.operatorRejectionMessage(
            CompanyOperatorCheck.otherPerson,
            companyName: company.displayName,
            document: 'V-$typedId',
          )!,
        ),
        findsOneWidget,
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'a',
      );
      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.company,
      );
    });

    testWidgets('la cedula se compara con documentoIdentidad, no con el RIF', (
      tester,
    ) async {
      // Un RIF que no se armo con la cedula: antes de `documentoIdentidad`
      // esta persona se rechazaba como si fuera otra.
      final container = await companyPanel(
        tester,
        person(rif: 'V876543210', idNumber: typedId),
      );
      await writeId(tester);

      await submitLogin(tester);

      // Aceptada: sigue con su onboarding, con su propia sesion.
      expect(
        _currentLocation(tester, container),
        AccountRecoveryRoutes.pendingLookup,
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-persona',
      );
    });

    /// Persona con su onboarding hecho, del panel hasta lo que siga a su
    /// login, con la relacion [standing] y la empresa en [registration].
    Future<ProviderContainer> signInWith(
      WidgetTester tester, {
      required CompanyAccessStanding standing,
      CompanyRegistration registration = CompanyRegistration.activated,
      _SpySwitch? switcher,
      _StandingAccess? access,
    }) async {
      final container = await companyPanel(
        tester,
        person(associated: false, onboarded: true),
        switcher: switcher,
        access: access ?? _StandingAccess(standing, role: 'Contador'),
        registration: registration,
      );
      await writeId(tester);
      await submitLogin(tester);
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('quien no esta vinculado inicia sesion y solicita acceso', (
      tester,
    ) async {
      // Como en el camino A: el login de la persona ya no exige estar
      // asociada; el vinculo se consulta despues.
      final container = await signInWith(
        tester,
        standing: CompanyAccessStanding.unlinked,
      );

      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-persona',
      );
      expect(
        _currentLocation(tester, container),
        CompanyRoutes.pathFor(
          CompanyRoutes.accessRequest,
          CompanySituation.existingUser,
        ),
      );
    });

    testWidgets('con una solicitud pendiente la ve y vuelve a su inicio', (
      tester,
    ) async {
      final container = await signInWith(
        tester,
        standing: CompanyAccessStanding.requestPending,
      );

      expect(
        _currentLocation(tester, container),
        startsWith(
          CompanyRoutes.pathFor(
            CompanyRoutes.requestPending,
            CompanySituation.existingUser,
          ),
        ),
      );
      final home = find.byKey(const Key('company_request_go_home'));
      await tester.ensureVisible(home);
      await tester.tap(home);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
    });

    testWidgets('con la solicitud rechazada la ve y vuelve a su inicio', (
      tester,
    ) async {
      final container = await signInWith(
        tester,
        standing: CompanyAccessStanding.requestRejected,
      );

      expect(
        _currentLocation(tester, container),
        CompanyRoutes.pathFor(
          CompanyRoutes.requestRejected,
          CompanySituation.existingUser,
        ),
      );
      final home = find.byKey(const Key('company_request_go_home'));
      await tester.ensureVisible(home);
      await tester.tap(home);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('vinculado a una empresa sin activar, la activa con su clave', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      final container = await signInWith(
        tester,
        standing: CompanyAccessStanding.linked,
        registration: CompanyRegistration.registered,
        switcher: switcher,
      );

      // Sin entrar todavia: la empresa se activa con el token que da su
      // clave, y el usuario es el de la sesion de la empresa.
      expect(switcher.selected, isEmpty);
      expect(find.text('Activa la empresa'), findsOneWidget);
      expect(find.textContaining('cooperativa'), findsWidgets);

      await tester.enterText(
        find.byKey(const Key('company_access_password')),
        FakeAuthRemoteDataSource.demoPassword,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('company_access_submit')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(
        _currentLocation(tester, container),
        CompanyRoutes.pathFor(
          CompanyRoutes.activated,
          CompanySituation.existingUser,
        ),
      );
    });

    testWidgets('con su onboarding pendiente hace la reactivación y vuelve', (
      tester,
    ) async {
      final container = await companyPanel(tester, person());
      await writeId(tester);

      await submitLogin(tester);
      await tester.pump(const Duration(milliseconds: 100));

      // Su onboarding es el de cualquier persona con la sesion abierta: el
      // recorrido de la reactivacion, contra el proceso real (antes iba al
      // modo empresa simulado). Lo que falta de la empresa queda guardado
      // para su final, que entra a ella.
      expect(
        _currentLocation(tester, container),
        AccountRecoveryRoutes.pendingLookup,
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-persona',
      );
      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.personal,
      );
      // Al terminar vuelve a la consulta de su vinculo, como en el A.
      final data = container.read(onboardingProvider);
      expect(data.startedFromCompany, isTrue);
      expect(data.companyActivation, CompanySituation.existingUser);
    });

    testWidgets('al terminar la reactivación entra a operar la empresa', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      final reactivation = FakeReactivationRepository();
      final container = await companyPanel(
        tester,
        person(),
        switcher: switcher,
        reactivation: reactivation,
      );
      await writeId(tester);
      await submitLogin(tester);

      await _walkPendingOnboarding(tester);
      final finish = find.text('Ir al inicio');
      await tester.ensureVisible(finish);
      await tester.tap(finish);
      await tester.pumpAndSettle();

      // Vuelve a la empresa por la que entro, con su onboarding cumplido.
      expect(switcher.selected, [
        const CompanyProfileSelection('J400054435'),
      ]);
      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.none,
      );
      expect(reactivation.calls.last, 'completePending:process-1');
    });

    testWidgets('la flecha de su intro sale del onboarding pendiente', (
      tester,
    ) async {
      final container = await companyPanel(tester, person());
      await writeId(tester);
      await submitLogin(tester);
      // "Recuperando su cuenta" avanza sola a la intro.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), AccountRecoveryRoutes.root);

      await tester.tap(findAppIcon(LucideIcons.chevronLeft).first);
      await tester.pumpAndSettle();

      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('con su onboarding hecho entra a operar la empresa', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      final container = await companyPanel(
        tester,
        person(onboarded: true),
        switcher: switcher,
      );
      await writeId(tester);

      await submitLogin(tester);
      await tester.pumpAndSettle();

      // Sin marca local: la sesion de switch entra directo por si sola.
      expect(
        container
            .read(appPreferencesProvider)
            .hasCompletedOnboarding(
              'J400054435',
            ),
        isFalse,
      );
      expect(switcher.selected, [
        const CompanyProfileSelection('J400054435'),
      ]);
      expect(_currentLocation(tester, container), Routes.home);
    });

    group('en el camino B', () {
      // La empresa recien sale de SAREN: no esta inscrita en el SENIAT, no
      // tiene usuario y nadie figura asociado a ella. La persona entra con
      // el suyo y termina en su propia sesion.
      final rifPanelPath = CompanyRoutes.pathFor(
        CompanyRoutes.panel,
        CompanySituation.newRif,
      );

      /// Empresa encontrada por su RIF, con el panel a la vista y sin
      /// sesion: el camino B no pasa por ningun login antes de la cedula.
      Future<ProviderContainer> rifPanel(
        WidgetTester tester,
        User operator, {
        _SpySwitch? switcher,
        CompanyRegistration registration = CompanyRegistration.notRegistered,
      }) async {
        final container = await _pumpApp(
          tester,
          withSession: false,
          authRepository: loginAs(operator, current: operator),
          captchaRepository: validCaptcha(),
          profileSource: const _ProfileSource(),
          switcher: switcher,
          companyRegistration: registration,
        );
        // La cedula que escribe `writeId` tiene que estar entre las personas
        // que trajo SAREN: en el camino B no hay otra forma de pasar.
        container.read(companyOnboardingProvider.notifier)
          ..selectSituation(CompanySituation.newRif)
          ..loadCompanyFromSaren(
            const SarenCompany(
              profile: CompanyDemoSource.sarenCompany,
              people: [
                AuthorizedPerson(
                  id: 'V-$typedId',
                  fullName: 'PERSONA DE SAREN',
                  role: 'Accionista',
                  source: AuthorizedPersonSource.saren,
                  idNumber: typedId,
                ),
              ],
            ),
          );
        container.read(goRouterProvider).go(rifPanelPath);
        await tester.pumpAndSettle();
        expect(_currentLocation(tester, container), rifPanelPath);
        return container;
      }

      testWidgets('la cedula del panel lleva al login de la persona', (
        tester,
      ) async {
        final container = await rifPanel(tester, person());

        expect(
          find.text('Verificar cédula'),
          findsOneWidget,
        );
        await writeId(tester);

        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(
            CompanyRoutes.operatorLogin,
            CompanySituation.newRif,
          ),
        );
        expect(
          find.text('Usa tu cuenta de persona natural'),
          findsOneWidget,
        );
        // El B no numera este paso: barra sin texto (en el A, «Paso 3 de 4»).
        expect(find.textContaining('Paso '), findsNothing);
      });

      testWidgets('no exige que la persona este asociada a la empresa', (
        tester,
      ) async {
        final container = await rifPanel(tester, person(associated: false));
        await writeId(tester);

        await submitLogin(tester);

        // Pendiente: su onboarding por el recorrido de la reactivacion,
        // igual que en el camino A, pero sin empresa a la que cambiarse.
        expect(
          _currentLocation(tester, container),
          AccountRecoveryRoutes.pendingLookup,
        );
        expect(
          await container.read(tokenStoreProvider).readAccessToken(),
          'jwt-persona',
        );
        final data = container.read(onboardingProvider);
        expect(data.switchToCompanyRif, isNull);
        // Al terminar su onboarding sigue con los datos de la empresa.
        expect(data.companyActivation, CompanySituation.newRif);
      });

      testWidgets('sigue rechazando la cuenta de otra persona', (
        tester,
      ) async {
        final container = await rifPanel(
          tester,
          person(rif: 'V876543210', associated: false),
        );
        await writeId(tester);

        await submitLogin(tester);
        await tester.pumpAndSettle();

        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(
            CompanyRoutes.operatorLogin,
            CompanySituation.newRif,
          ),
        );
        expect(
          find.text(
            CompanyOnboarding.operatorRejectionMessage(
              CompanyOperatorCheck.otherPerson,
              companyName: CompanyDemoSource.sarenCompany.legalName,
              document: 'V-$typedId',
            )!,
          ),
          findsOneWidget,
        );
        expect(
          container.read(sessionControllerProvider).status,
          SessionStatus.unauthenticated,
        );
      });

      testWidgets('con su onboarding hecho sigue a los datos de la empresa', (
        tester,
      ) async {
        final switcher = _SpySwitch();
        final container = await rifPanel(
          tester,
          person(associated: false, onboarded: true),
          switcher: switcher,
        );
        await writeId(tester);

        await submitLogin(tester);
        await tester.pumpAndSettle();

        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(
            CompanyRoutes.companyData,
            CompanySituation.newRif,
          ),
        );
        expect(switcher.selected, isEmpty);
      });

      testWidgets('una empresa ya inscrita ofrece ir al inicio', (
        tester,
      ) async {
        final container = await rifPanel(
          tester,
          person(associated: false),
          registration: CompanyRegistration.activated,
        );
        await writeId(tester);

        await submitLogin(tester);
        await tester.pumpAndSettle();

        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(
            CompanyRoutes.alreadyRegistered,
            CompanySituation.newRif,
          ),
        );
        expect(
          find.byKey(const Key('company_already_registered_home')),
          findsOneWidget,
        );
        // No arranca el onboarding de la persona: no tendria a que llegar.
        expect(container.read(onboardingProvider).companyActivation, isNull);
      });

      testWidgets('una empresa registrada sin activar lleva al acceso con el '
          'usuario de la empresa', (tester) async {
        final container = await rifPanel(
          tester,
          person(associated: false),
          registration: CompanyRegistration.registered,
        );
        await writeId(tester);

        await submitLogin(tester);
        await tester.pumpAndSettle();

        expect(
          find.text('Esta empresa ya está registrada en el SENIAT'),
          findsOneWidget,
        );
        expect(container.read(onboardingProvider).companyActivation, isNull);

        await tester.tap(
          find.byKey(const Key('company_already_registered_company_access')),
        );
        await tester.pumpAndSettle();

        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(
            CompanyRoutes.login,
            CompanySituation.existingUser,
          ),
        );
        expect(
          container.read(companyOnboardingProvider).situation,
          CompanySituation.existingUser,
        );
      });

      /// Desde la busqueda del RIF del B (PRO-02).
      Future<ProviderContainer> searchRif(
        WidgetTester tester,
        CompanyRegistration registration,
      ) async {
        final container = await _pumpApp(
          tester,
          withSession: false,
          companyRegistration: registration,
          saren: const FakeSarenRepository(latency: Duration.zero),
        );
        container
            .read(companyOnboardingProvider.notifier)
            .selectSituation(CompanySituation.newRif);
        container
            .read(goRouterProvider)
            .go(
              CompanyRoutes.pathFor(CompanyRoutes.rif, CompanySituation.newRif),
            );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('company_rif_number')),
            matching: find.byType(EditableText),
          ),
          '${CompanyDemoSource.knownRifBody}'
          '${CompanyDemoSource.knownRifCheckDigit}',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('company_rif_search')));
        await tester.pumpAndSettle();
        return container;
      }

      testWidgets('una empresa ya activada se dice al buscar el RIF, con '
          'Iniciar sesión', (tester) async {
        final container = await searchRif(
          tester,
          CompanyRegistration.activated,
        );

        expect(find.text('Esta cuenta ya está activa'), findsOneWidget);
        // Antes de identificar a nadie: no pasa por el panel.
        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(
            CompanyRoutes.alreadyRegistered,
            CompanySituation.newRif,
          ),
        );
        expect(
          find.byKey(const Key('company_already_registered_home')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const Key('company_already_registered_sign_in')),
        );
        await tester.pumpAndSettle();
        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(
            CompanyRoutes.login,
            CompanySituation.existingUser,
          ),
        );
      });

      testWidgets('"Volver" desde la búsqueda vuelve al RIF', (tester) async {
        final container = await searchRif(
          tester,
          CompanyRegistration.activated,
        );

        await tester.tap(
          find.byKey(const Key('company_already_registered_back')),
        );
        await tester.pumpAndSettle();
        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(CompanyRoutes.rif, CompanySituation.newRif),
        );
      });

      testWidgets('una empresa nueva sigue al panel', (tester) async {
        final container = await searchRif(
          tester,
          CompanyRegistration.notRegistered,
        );

        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
        );
      });

      /// Del panel del B a «Esta cuenta ya está activa», con su sesion: el
      /// respaldo cuando la busqueda no pudo preguntar.
      Future<ProviderContainer> alreadyRegistered(WidgetTester tester) async {
        final container = await rifPanel(
          tester,
          person(associated: false, onboarded: true),
          registration: CompanyRegistration.activated,
        );
        await writeId(tester);
        await submitLogin(tester);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('company_already_registered_home')),
          findsOneWidget,
        );
        return container;
      }

      testWidgets('"Ir al inicio" entra a la app con su sesión', (
        tester,
      ) async {
        final container = await alreadyRegistered(tester);

        await tester.tap(
          find.byKey(const Key('company_already_registered_home')),
        );
        await tester.pumpAndSettle();

        // Ya inicio sesion en el recorrido: ni otro login ni el de empresa.
        expect(_currentLocation(tester, container), Routes.home);
        expect(
          container.read(sessionControllerProvider).status,
          SessionStatus.authenticated,
        );
        expect(container.read(companyOnboardingProvider).company, isNull);
      });

      testWidgets('"Volver" deja la flecha del RIF y no atrapa', (
        tester,
      ) async {
        final container = await alreadyRegistered(tester);

        await tester.tap(
          find.byKey(const Key('company_already_registered_back')),
        );
        await tester.pumpAndSettle();
        expect(
          _currentLocation(tester, container),
          CompanyRoutes.pathFor(CompanyRoutes.rif, CompanySituation.newRif),
        );

        // Llego con `go` y no tiene nada debajo: con la sesion abierta, la
        // flecha sale del flujo al Inicio.
        await tester.tap(find.byType(AppBackButton));
        await tester.pumpAndSettle();
        expect(_currentLocation(tester, container), Routes.home);
      });
    });
  });

  group('cierre del onboarding', () {
    testWidgets('la pantalla final no ofrece "Ver mi perfil"', (tester) async {
      final container = await _pumpApp(tester, withSession: true);
      container
          .read(goRouterProvider)
          .go(
            OnboardingRoutes.pathFor(
              OnboardingRoutes.done,
              AccountSituation.existingUser,
            ),
          );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('success_go_home')), findsOneWidget);
      expect(find.text('Ver mi perfil'), findsNothing);
    });
  });

  testWidgets('Perfil > Empresas vinculadas pide el cambio de perfil', (
    tester,
  ) async {
    // La pantalla solo devuelve el RIF; quien cambia de perfil es el router,
    // y lo hace por el mismo camino que el resto de la app.
    final switcher = _SpySwitch();
    final container = await _pumpApp(
      tester,
      withSession: true,
      switcher: switcher,
    );

    container.read(goRouterProvider).go(ProfileRoutes.companies);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('linked_company_J000000022')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('company_detail_go')));
    await tester.pumpAndSettle();

    expect(switcher.selected, [
      const CompanyProfileSelection('J000000022'),
    ]);
  });

  group('Volver a donde estaba (INI-11)', () {
    Finder back() => find.byKey(const Key('tab_return_button'));

    testWidgets('al cambiar de pestaña, la flecha vuelve a la anterior', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      expect(back(), findsNothing);

      await tester.tap(find.byKey(const Key('home_tab_perfil')));
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.homeProfile);
      expect(back(), findsOneWidget);

      await tester.tap(back());
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.home);
      expect(back(), findsNothing);
    });

    testWidgets('solo en la pestaña a la que se llego', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      await tester.tap(find.byKey(const Key('home_tab_perfil')));
      await tester.pumpAndSettle();
      container.read(goRouterProvider).go(Routes.homeServices);
      await tester.pumpAndSettle();

      expect(back(), findsNothing);
    });

    testWidgets('cambiar de perfil la olvida', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      await tester.tap(find.byKey(const Key('home_tab_perfil')));
      await tester.pumpAndSettle();
      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(back(), findsNothing);
    });
  });

  testWidgets('/asistente por enlace directo lleva al Inicio', (tester) async {
    final container = await _pumpApp(tester, withSession: true);

    container.read(goRouterProvider).go(SupportRoutes.assistant);
    await tester.pumpAndSettle();

    expect(SupportRoutes.assistantEnabled, isFalse);
    expect(_currentLocation(tester, container), Routes.home);
  });

  group('Vincular otra empresa', () {
    const person = TaxpayerIdentity(
      rif: 'V123456789',
      displayName: 'Mariana Salas',
      personhood: Personhood.natural,
    );

    Future<void> search(WidgetTester tester) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('link_rif')),
          matching: find.byType(TextField),
        ),
        '409876542',
      );
      await tester.pump();
      await _centerAndTap(tester, find.byKey(const Key('link_verify')));
    }

    testWidgets('volver desde el paso 1 lleva a Perfil', (tester) async {
      final container = await _pumpApp(tester, withSession: true);
      final router = container.read(goRouterProvider)..go(Routes.home);
      await tester.pumpAndSettle();
      unawaited(router.push(CompanyWorkspaceRoutes.link));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Volver').first);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.homeProfile);
    });

    testWidgets('con acceso, Ir a la empresa pide el cambio de perfil', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      final container = await _pumpApp(
        tester,
        withSession: true,
        switcher: switcher,
        companyLink: const _MemberLink(),
        sessionIdentity: person,
      );
      container.read(goRouterProvider).go(CompanyWorkspaceRoutes.link);
      await tester.pumpAndSettle();

      await search(tester);
      await _centerAndTap(tester, find.byKey(const Key('link_enter_company')));

      expect(switcher.selected, [
        const CompanyProfileSelection('J409876542'),
      ]);
    });

    testWidgets('Volver a Cambiar de perfil abre el Inicio con la hoja', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: true,
        sessionIdentity: person,
      );
      final router = container.read(goRouterProvider)..go(Routes.homeProfile);
      await tester.pumpAndSettle();
      unawaited(router.push(CompanyWorkspaceRoutes.link));
      await tester.pumpAndSettle();

      await search(tester);
      await _centerAndTap(
        tester,
        find.byKey(const Key('link_confirm_company')),
      );
      await _centerAndTap(tester, find.byKey(const Key('link_role_continue')));
      await _centerAndTap(tester, find.byKey(const Key('link_send')));
      expect(find.text('Solicitud enviada'), findsOneWidget);
      await _centerAndTap(
        tester,
        find.byKey(const Key('link_back_to_profiles')),
      );

      expect(_currentLocation(tester, container), Routes.home);
      expect(find.text('Cambiar de perfil'), findsWidgets);
      expect(find.byKey(const Key('profile_sheet_requests')), findsOneWidget);
    });
  });

  testWidgets('Mis empresas: la ficha pide el cambio de perfil', (
    tester,
  ) async {
    final switcher = _SpySwitch();
    final container = await _pumpApp(
      tester,
      withSession: true,
      switcher: switcher,
    );

    container.read(goRouterProvider).go(ProfileRoutes.myCompanies);
    await tester.pumpAndSettle();
    expect(find.text('Toca una empresa para ver su ficha.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('my_company_J000000022')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('company_sheet_switch')));
    await tester.pumpAndSettle();

    expect(switcher.selected, [
      const CompanyProfileSelection('J000000022'),
    ]);
  });

  testWidgets('Perfil: la empresa, Solicitudes y Vincular van a su sitio', (
    tester,
  ) async {
    final switcher = _SpySwitch();
    final container = await _pumpApp(
      tester,
      withSession: true,
      switcher: switcher,
    );
    final router = container.read(goRouterProvider)..go(Routes.homeProfile);
    await tester.pumpAndSettle();
    await _centerAndTap(
      tester,
      find.byKey(const Key('profile_company_switch')),
    );
    expect(switcher.selected, [
      const CompanyProfileSelection('J000000022'),
    ]);

    await _centerAndTap(
      tester,
      find.byKey(const Key('profile_companies_requests')),
    );
    expect(_currentLocation(tester, container), ProfileRoutes.companies);

    router.go(Routes.homeProfile);
    await tester.pumpAndSettle();
    await _centerAndTap(
      tester,
      find.byKey(const Key('profile_companies_link_company')),
    );
    expect(_currentLocation(tester, container), CompanyWorkspaceRoutes.link);
  });

  group('onboarding obligatorio', () {
    const tokens = AuthTokens(accessToken: 'jwt');
    final personalEntry = pendingOnboardingEntry(
      OnboardingRequirement.personal,
    );

    const pending = User(
      id: 1,
      username: 'vriverov',
      roles: [UserRole.contribuyente],
      taxpayer: TaxpayerIdentity(
        rif: 'V178555509',
        displayName: 'VICTOR RIVERO',
        personhood: Personhood.natural,
        regimeCode: '00',
      ),
      hasCompletedOnboarding: false,
    );

    /// `/me` coherente con el requisito: si el notifier se reconstruye, el
    /// perfil que lee es el de alguien que todavia no hizo el onboarding.
    _MockAuthRepository pendingRepository([User user = pending]) {
      final repository = _MockAuthRepository();
      when(repository.currentUser).thenAnswer((_) async => Success(user));
      when(
        () => repository.userFor(any()),
      ).thenAnswer((_) async => Success(user));
      return repository;
    }

    Future<void> openSession(
      WidgetTester tester,
      ProviderContainer container,
      OnboardingRequirement onboarding,
    ) async {
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(tokens, onboarding: onboarding);
      await tester.pumpAndSettle();
    }

    testWidgets('pendiente, recorre la reactivación y termina en el Inicio', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository();
      final bypass = _RecordingBypass();
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
        reactivation: reactivation,
        bypass: bypass,
        biometrics: const _ApprovingBiometrics(),
      );
      await openSession(tester, container, OnboardingRequirement.personal);
      await _walkPendingOnboarding(tester);
      expect(bypass.forced, ['V-26848693']);

      final home = find.text('Ir al inicio');
      expect(home, findsOneWidget);
      await tester.ensureVisible(home);
      await tester.tap(home);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.none,
      );
      // Abre y cierra con la sesion: sin captcha y sin clave.
      expect(reactivation.calls, [
        'openPending',
        'identity:process-1',
        'otp:email:ana@dominio.com',
        'validate:verification-email:123456',
        'otp:sms:+584141234567',
        'validate:verification-sms:123456',
        // El domicilio se guarda con el proceso antes del cierre (B-36).
        'address:load:process-1',
        'address:save:process-1',
        'completePending:process-1',
      ]);
    });

    testWidgets('pendiente, si el cierre pide un contacto tras el domicilio, '
        'lo pide y cierra sin repetir el domicilio', (tester) async {
      final reactivation = FakeReactivationRepository()
        ..completeRepliesFirst = [
          const RecoveryRejected(
            RecoveryRejection.contactsPending,
            'Confirme su correo y su teléfono antes de continuar.',
          ),
        ];
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
        reactivation: reactivation,
        bypass: _RecordingBypass(),
        biometrics: const _ApprovingBiometrics(),
      );
      await openSession(tester, container, OnboardingRequirement.personal);
      await _walkPendingToAddress(tester);

      // El servidor ya tiene el correo; el telefono le falta.
      reactivation.confirmedChannels = {RecoveryChannel.email};
      final form = tester.widget<AddressFormScreen>(
        find.byType(AddressFormScreen),
      );
      unawaited(form.onConfirm!(const FiscalAddress(roadName: '9 Corta')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(find.text('Confirma tu teléfono'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('otp_field')), '123456');
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(find.byType(BiometricsScreen), findsOneWidget);
      expect(find.byType(AddressFormScreen), findsNothing);
      expect(
        reactivation.calls.where((c) => c.startsWith('address:save')),
        hasLength(1),
        reason: 'el domicilio ya quedo guardado',
      );
      expect(
        reactivation.calls.where((c) => c.startsWith('completePending')),
        hasLength(2),
      );
    });

    testWidgets('pendiente sin la sesion de cierre (USE_FAKE_AUTH) pide '
        'captcha y clave', (tester) async {
      final reactivation = FakeReactivationRepository();
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
        reactivation: reactivation,
        pendingWithSession: false,
        bypass: _RecordingBypass(),
        biometrics: const _ApprovingBiometrics(),
      );
      await openSession(tester, container, OnboardingRequirement.personal);
      await _walkPendingOnboarding(tester, withSession: false);

      expect(reactivation.calls.first, 'open:V-26848693:captcha-1');
      expect(reactivation.calls.last, 'complete:process-1');
    });

    testWidgets('pendiente, un rechazo al abrir se ve en la cédula', (
      tester,
    ) async {
      // Quien tiene la sesion abierta no tiene a donde ir con "Volver al
      // inicio de sesión": el mensaje del servidor queda en la tarjeta.
      const message =
          'La inscripción con identidad de esta cédula ya fue completada.';
      final reactivation = FakeReactivationRepository()
        ..openReply = const RecoveryRejected(
          RecoveryRejection.alreadyActive,
          message,
        );
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
        reactivation: reactivation,
      );
      await openSession(tester, container, OnboardingRequirement.personal);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('recover_data_start')));
      await tester.pumpAndSettle();
      final validate = find.byKey(const Key('identity_validate_button'));
      await tester.ensureVisible(validate);
      await tester.tap(validate);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), AccountRecoveryRoutes.card);
      expect(find.text(message), findsOneWidget);
    });

    testWidgets('pendiente, el guard deja entrar al cambio de clave', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
      );
      await openSession(tester, container, OnboardingRequirement.personal);
      // "Recuperando su cuenta" avanza sola a la intro.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      unawaited(container.read(goRouterProvider).push(Routes.forgotPassword));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.forgotPassword);
    });

    testWidgets('pendiente, tocar una notificacion no saltea el onboarding', (
      tester,
    ) async {
      // El guard lo devolveria al flujo, pero recien despues de apilar el
      // aviso: el navegador de push no tiene que intentarlo.
      final push = FakePushService();
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
        push: push,
      );
      await openSession(tester, container, OnboardingRequirement.personal);
      final before = _currentLocation(tester, container);

      push.tap(const PushMessage(notificationId: 'n1'));
      await tester.pumpAndSettle();

      expect(container.read(pushNavigatorProvider).canOpen, isFalse);
      expect(_currentLocation(tester, container), before);
    });

    testWidgets('pendiente, el login lleva a "Recuperando tu cuenta"', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
      );
      container.read(goRouterProvider).go(Routes.login);
      await tester.pumpAndSettle();

      await openSession(tester, container, OnboardingRequirement.personal);

      expect(
        _currentLocation(tester, container),
        AccountRecoveryRoutes.pendingLookup,
      );
      expect(personalEntry, AccountRecoveryRoutes.pendingLookup);
    });

    testWidgets('pendiente, la ayuda se queda y el Inicio rebota', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
      );
      container.read(goRouterProvider).go(Routes.help);
      await tester.pumpAndSettle();

      await openSession(tester, container, OnboardingRequirement.personal);
      expect(_currentLocation(tester, container), Routes.help);

      // Un solo frame: "Recuperando tu cuenta" avanza sola al checklist con
      // un timer, y aca interesa a donde llevo el guard.
      container.read(goRouterProvider).go(Routes.home);
      await tester.pump();
      expect(_currentLocation(tester, container), personalEntry);
    });

    testWidgets('va antes que el alta de avisos', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        answeredNotifications: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
      );

      await openSession(tester, container, OnboardingRequirement.personal);

      expect(_currentLocation(tester, container), personalEntry);
    });

    testWidgets('sin requisito conocido no desvia a nadie', (tester) async {
      // Las sesiones de demo de los flujos de activacion no lo informan.
      final container = await _pumpApp(tester, withSession: false);

      await openSession(tester, container, OnboardingRequirement.unknown);

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('la busqueda pasa a la intro, y su flecha cierra sesion', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
      );
      await openSession(tester, container, OnboardingRequirement.personal);
      // "Recuperando tu cuenta" es una animacion sin flecha que avanza sola.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), AccountRecoveryRoutes.root);
      expect(container.read(goRouterProvider).canPop(), isFalse);

      await tester.tap(findAppIcon(LucideIcons.chevronLeft).first);
      await tester.pumpAndSettle();

      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
      expect(_currentLocation(tester, container), Routes.login);
    });

    testWidgets('cumplido, el Inicio queda libre', (tester) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
      );
      await openSession(tester, container, OnboardingRequirement.personal);

      // Lo mismo que hace la pantalla final: marca local y requisito.
      await container
          .read(appPreferencesProvider)
          .saveOnboardingCompleted('V178555509');
      container
          .read(sessionControllerProvider)
          .updateOnboarding(OnboardingRequirement.none);
      container.read(goRouterProvider).go(Routes.home);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('la pantalla final deja la marca y libera el Inicio', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(),
        profileSource: const _ProfileSource(),
      );
      container.read(goRouterProvider).go(Routes.help);
      await tester.pumpAndSettle();
      await openSession(tester, container, OnboardingRequirement.personal);

      container
          .read(goRouterProvider)
          .go(
            OnboardingRoutes.pathFor(
              OnboardingRoutes.done,
              AccountSituation.existingUser,
            ),
          );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.none,
      );
      // La identidad de sesion de `_pumpApp` con `profileSource`.
      expect(
        container
            .read(appPreferencesProvider)
            .hasCompletedOnboarding('V268486930'),
        isTrue,
      );
    });

    testWidgets('una empresa va a su panel, con su nombre y su RIF', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        withSession: false,
        authRepository: pendingRepository(
          const User(
            id: 2,
            username: 'cooperativa',
            roles: [UserRole.contribuyente],
            taxpayer: TaxpayerIdentity(
              rif: 'J400054435',
              displayName: 'COOPERATIVA TECNO 2021 RI',
              personhood: Personhood.legal,
              regimeCode: '00',
            ),
            hasCompletedOnboarding: false,
          ),
        ),
        sessionIdentity: const TaxpayerIdentity(
          rif: 'J400054435',
          displayName: 'COOPERATIVA TECNO 2021 RI',
          personhood: Personhood.legal,
          regimeCode: '00',
        ),
      );

      await openSession(tester, container, OnboardingRequirement.company);

      expect(
        _currentLocation(tester, container),
        '/activate/juridica/existing/panel',
      );
      expect(find.textContaining('COOPERATIVA TECNO 2021 RI'), findsWidgets);
      expect(find.textContaining('J400054435'), findsWidgets);
    });

    testWidgets('al reabrir la app, el perfil restaurado lo desvia', (
      tester,
    ) async {
      final repository = _MockAuthRepository();
      const pending = User(
        id: 1,
        username: 'vriverov',
        roles: [UserRole.contribuyente],
        taxpayer: TaxpayerIdentity(
          rif: 'V178555509',
          displayName: 'VICTOR RIVERO',
          personhood: Personhood.natural,
          regimeCode: '00',
        ),
        hasCompletedOnboarding: false,
      );
      when(repository.currentUser)
          .thenAnswer((_) async => const Success(pending));

      final container = await _pumpApp(
        tester,
        withSession: true,
        authRepository: repository,
        profileSource: const _ProfileSource(),
      );

      expect(_currentLocation(tester, container), personalEntry);
    });
  });
}

/// `onboarding/legal` de demo cuya consulta de activacion (`company-activation`)
/// responde [registration] para cualquier RIF.
///
/// Con [identifiedRif], la identificacion con la clave de demo es la de esa
/// empresa y no la de demo, con un token que sirve para vincular y activar.
class _RegistrationLegal extends FakeLegalOnboardingRepository {
  _RegistrationLegal(this.registration, {this.identifiedRif})
    : super(latency: Duration.zero);

  final CompanyRegistration registration;
  final String? identifiedRif;

  @override
  Future<Result<CompanyRegistration>> companyRegistration(String rif) async =>
      Success(registration);

  @override
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  }) async {
    final rif = identifiedRif;
    if (rif == null) {
      return super.identifyCompany(username: username, password: password);
    }
    final result = await super.identifyCompany(
      username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
      password: password,
    );
    return switch (result) {
      Success(:final value) => Success(
        LegalIdentification(
          token: value.token,
          rif: rif,
          legalName: value.legalName,
          expiresAt: value.expiresAt,
        ),
      ),
      Error(:final failure) => Error(failure),
    };
  }
}

/// Relacion de la persona con la empresa (`relationships/me` y
/// `relationship-requests/me`): responde [standing]. Las cedulas de prueba
/// siguen simuladas.
class _StandingAccess implements CompanyAccessRepository {
  _StandingAccess(this.standing, {this.role});

  final CompanyAccessStanding standing;
  final String? role;
  final requested = <String>[];

  @override
  CompanyAccessStanding? standingFor(String number) =>
      const DemoCompanyAccessRepository().standingFor(number);

  @override
  CompanyTestPerson? testPersonFor(String number) =>
      const DemoCompanyAccessRepository().testPersonFor(number);

  @override
  Future<Result<List<CatalogOption>>> requestableRoles() async =>
      const Success([CatalogOption(code: '06', label: 'Autorizado')]);

  @override
  Future<Result<CompanyStanding>> standingIn(String companyRif) async =>
      Success(CompanyStanding(standing, role: role));

  @override
  Future<Result<AccessRequestResult>> requestAccess({
    required String companyRif,
    required CatalogOption role,
  }) async {
    requested.add(companyRif);
    return Success(AccessRequestSent(role.label));
  }

  @override
  Future<Result<InvitationAnswer>> answerInvitation(
    int requestId, {
    required bool accept,
  }) async => const Success(InvitationAnswer.answered);
}

/// Llave del dispositivo que no hace nada: borrar es lo unico que se usa.
class _NoDeviceKey implements DeviceKeyService {
  int deletes = 0;

  @override
  Future<DeviceKeyResult<String>> createKey({required String reason}) async =>
      const DeviceKeyUnavailable();

  @override
  Future<DeviceKeyResult<String>> sign(
    String message, {
    required String reason,
  }) async => const DeviceKeyUnavailable();

  @override
  Future<void> deleteKey() async => deletes++;

  @override
  Future<bool> isKeyValid() async => true;
}

class _SpyPasswordChange implements PasswordChangeRepository {
  static const wrong = 'Clave incorrecta, verifica e intenta de nuevo.';

  final calls = <(String, String)>[];

  @override
  Future<Result<void>> change({
    required String currentPassword,
    required String newPassword,
  }) async {
    calls.add((currentPassword, newPassword));
    return switch (currentPassword) {
      'Actual_123' => const Success(null),
      // El freno de la clave actual: 3 errores en la hora.
      'Frenada_123' => const Error(
        RateLimitedFailure(
          message: 'Ha superado el número de intentos permitidos.',
          code: CurrentPasswordLockCodes.tooManyAttempts,
        ),
      ),
      _ => const Error(
        ValidationFailure(
          message: wrong,
          code: CurrentPasswordLockCodes.wrongPassword,
        ),
      ),
    };
  }

  /// Cuantas veces se pidio la fecha del ultimo cambio.
  int lastChangedCalls = 0;

  @override
  Future<Result<DateTime?>> lastChangedAt() async {
    lastChangedCalls++;
    return const Success(null);
  }
}

/// Lleva [finder] al centro de su lista y lo toca: al borde de abajo puede
/// quedar detras de la barra de pestañas.
Future<void> _centerAndTap(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Vincular con una empresa a la que la persona ya tiene acceso.
class _MemberLink extends DemoCompanyLinkRepository {
  const _MemberLink();

  @override
  Future<Result<CompanyLookup>> lookup(String rif) async => const Success(
    CompanyLookupFound(
      name: DemoCompanyLinkRepository.demoName,
      relation: LinkRelation.member,
    ),
  );
}

/// Enlaces externos en memoria: anota lo que se abre.
class _UpdateLinks implements ExternalLinkService {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }

  @override
  Future<bool> dial(String number) async => false;
}
