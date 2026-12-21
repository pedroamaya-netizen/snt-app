import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity_bypass/identity_bypass.dart';
import 'package:seniat/core/identity_bypass/identity_bypass_providers.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/router/account_recovery_routes.dart';
import 'package:seniat/core/router/app_router.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/home/data/home_repository_impl.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';
import 'package:seniat/features/onboarding/data/fake_new_person_repository.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/presentation/identity_check_feedback.dart';
import 'package:seniat/features/onboarding/presentation/identity_verification_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';
import 'package:seniat/features/onboarding/presentation/screens/activate_account_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/biometrics_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/create_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/information_review_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/nationality_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/new_account_intro_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_login_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/personal_data_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/step_result_screen.dart';
import 'package:seniat/features/onboarding/presentation/widgets/new_file_messages.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/screens/cedula_scan_screen.dart';

import '../../support/captcha_gate_on.dart';
import '../../support/fake_runtime_environment.dart';
import '../../support/in_memory_device_flags.dart';
import '../../support/in_memory_secure_storage.dart';
import '../../support/tiny_png.dart';

// Orden del wizard de persona natural, verificado contra el router real.

/// Sin sesion abierta por defecto: las pantallas de ingreso consultan
/// `session/active` antes de `signin`, y un mock sin respuesta reventaria.
class _MockAuthRepository extends Mock implements AuthRepository {
  _MockAuthRepository() {
    when(
      () => hasActiveSession(any()),
    ).thenAnswer((_) async => const Success(false));
  }
}

const _user = User(
  id: 1,
  username: 'v1111111111',
  roles: [UserRole.contribuyente],
);

/// SAIME que, re-consultado, sigue sin informar los datos: el caso de hoy.
class _SaimeWithoutData implements IdentityVerificationRepository {
  @override
  Future<Result<FaceVerification>> start(IdentityDocument document) =>
      throw UnimplementedError();

  @override
  Future<Result<FaceVerification>> status(String code) async =>
      Success(_approvedWithout());
}

FaceVerification _approvedWithout() => const FaceVerification(
  code: 'saime-code',
  status: FaceVerificationStatus.closed,
  result: FaceVerificationResult.verified,
  rawStatus: 'Closed',
  rawResult: 'Verified',
);

/// Cierre que rechaza el usuario por sus reglas.
class _ClosingWithInvalidUsername extends FakeNewPersonRepository {
  _ClosingWithInvalidUsername() : super(latency: Duration.zero);

  @override
  Future<NewPersonCompletion> complete({
    required String sessionToken,
    required String password,
    required String username,
  }) async => const NewPersonUsernameInvalid();
}

/// Cierre que crea la cuenta pero no devuelve la sesion.
class _ClosingWithoutSession extends FakeNewPersonRepository {
  _ClosingWithoutSession() : super(latency: Duration.zero);

  @override
  Future<NewPersonCompletion> complete({
    required String sessionToken,
    required String password,
    required String username,
  }) async => const NewPersonCompleted(rif: FakeNewPersonRepository.demoRif);
}

/// Registro que informa el RIF ya asignado sin cuenta (`nextAction:
/// COMPLETE`): la cuenta se crea con `completion`.
class _RegistrationRifWithoutAccount extends FakeNewPersonRepository {
  _RegistrationRifWithoutAccount() : super(latency: Duration.zero);

  @override
  Future<Result<NewPersonRegistration>> register({
    required String sessionToken,
    required FiscalAddress address,
    String? nationalityCode,
    PersonalData? personalData,
  }) async => const Success(
    NewPersonRegistrationRifWithoutAccount(
      FakeNewPersonRepository.rifWithoutAccountRif,
    ),
  );
}

/// Desafio siempre listo: "Verificar identidad" monta el captcha.
class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: kTinyPng);
}

class _MockSignin extends Mock implements BiometricSignin {}

/// Ingreso biometrico que registra cualquier equipo.
_MockSignin _enrollingSignin() {
  final signin = _MockSignin();
  when(signin.canUnlock).thenAnswer((_) async => false);
  when(signin.record).thenAnswer((_) async => null);
  when(() => signin.keepOnlyFor(any())).thenAnswer((_) async {});
  when(
    () => signin.enroll(
      username: any(named: 'username'),
      password: any(named: 'password'),
    ),
  ).thenAnswer(
    (_) async => BiometricEnrolled(
      BiometricCredential(id: 'c', blocked: false, createdAt: DateTime(2026)),
    ),
  );
  return signin;
}

/// Monta la app con el router real, ya con sesion, sobre storage en memoria.
Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  NewPersonRepository? newPerson,
  OnboardingSessionRepository? sessions,
  TaxpayerUpdateRepository? updates,
  IdentityVerificationRepository? saime,
  IdentityBypass? bypass,
  User user = _user,
  BiometricSignin? signin,
}) async {
  final repository = _MockAuthRepository();
  when(repository.currentUser).thenAnswer((_) async => Success(user));
  when(() => repository.userFor(any())).thenAnswer(
    (_) async => Success(user),
  );

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      biometricSigninProvider.overrideWithValue(signin ?? _enrollingSignin()),
      // El alta de la biometria consulta el entorno antes de crear la llave.
      runtimeEnvironmentServiceProvider.overrideWithValue(
        FakeRuntimeEnvironment(),
      ),
      environmentPrompterProvider.overrideWithValue(FakeEnvironmentPrompter()),
      // Bienvenida ya vista: llegan al login desde el splash.
      deviceFlagsProvider.overrideWithValue(InMemoryDeviceFlags.welcomeSeen()),
      authRepositoryProvider.overrideWithValue(repository),
      homeRepositoryProvider.overrideWithValue(
        const DemoHomeRepository(latency: Duration.zero),
      ),
      newPersonRepositoryProvider.overrideWithValue(
        newPerson ?? FakeNewPersonRepository(latency: Duration.zero),
      ),
      identityVerificationRepositoryProvider.overrideWithValue(
        saime ?? _SaimeWithoutData(),
      ),
      captchaProvider.overrideWith(_ReadyCaptcha.new),
      // Con el aviso encendido, como si el backend ya hubiera pedido el
      // captcha: los recorridos de estos tests lo escriben.
      captchaGateProvider.overrideWith(CaptchaGateOn.new),
      captchaRepositoryProvider.overrideWithValue(
        FakeCaptchaRepository(latency: Duration.zero),
      ),
      onboardingSessionRepositoryProvider.overrideWithValue(
        sessions ?? FakeOnboardingSessionRepository(latency: Duration.zero),
      ),
      if (updates != null)
        demoTaxpayerUpdateRepositoryProvider.overrideWithValue(updates),
      if (bypass != null) identityBypassProvider.overrideWithValue(bypass),
    ],
  );
  addTearDown(container.dispose);

  await container
      .read(appPreferencesProvider)
      .saveNotificationChoice(categories: const {});
  await container.read(sessionControllerProvider).restore();
  await container.read(appPreferencesProvider).restore();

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
  await tester.pumpAndSettle();
  return container;
}

/// Ruta en la que esta parado el router, leida del ultimo match: un `push` no
/// mueve `currentConfiguration.uri`.
/// Emulador: la captura aprueba sin abrir BCS.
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

String _location(ProviderContainer container) => container
    .read(goRouterProvider)
    .routerDelegate
    .currentConfiguration
    .last
    .matchedLocation;

Future<void> _go(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  container.read(goRouterProvider).go(location);
  await tester.pumpAndSettle();
}

String _path(String pattern, [AccountSituation? situation]) =>
    OnboardingRoutes.pathFor(
      pattern,
      situation ?? AccountSituation.existingUser,
    );

void main() {
  setUpAll(() {
    registerFallbackValue(const AuthTokens(accessToken: ''));
  });

  /// "Soy nuevo" parado en la clave, con el domicilio registrado y la
  /// sesion del proceso: lo que deja la revision.
  void seedAtPassword(ProviderContainer container) {
    container.read(onboardingProvider.notifier)
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
      ..setEmail('a@b.test')
      ..debugSeed(
        (data) => data.copyWith(
          addressConfirmed: true,
          onboardingSession: const OnboardingSession(
            token: 'tok',
            expiresAt: null,
            email: SessionContact(confirmed: true),
            phone: SessionContact(confirmed: true),
            nextStep: OnboardingNextStep.readyToRegister,
          ),
        ),
      );
  }

  testWidgets(
    'en "soy nuevo", la clave cierra el proceso y entra con la sesion',
    (tester) async {
      final container = await _pumpApp(tester);
      seedAtPassword(container);

      await _go(
        tester,
        container,
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );
      // El RIF se asigna al cerrar: antes no se muestra ninguno.
      expect(find.text(FakeNewPersonRepository.demoRif), findsNothing);
      final feedback = await tester.runAsync(
        () => tester
            .widget<CreateCredentialsScreen>(
              find.byType(CreateCredentialsScreen),
            )
            .onSubmit('Abc_1234', 'msalas85'),
      );

      expect(feedback, isNull);
      final data = container.read(onboardingProvider);
      expect(data.assignedRif, 'V000000019');
      // El usuario es el que eligio la persona, no el RIF (12/11).
      expect(data.createdUsername, 'msalas85');
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
    },
  );

  testWidgets(
    'en "soy nuevo", un cierre sin sesion avisa y ofrece el login con el '
    'usuario elegido',
    (tester) async {
      final container = await _pumpApp(
        tester,
        newPerson: _ClosingWithoutSession(),
      );
      seedAtPassword(container);
      await _go(
        tester,
        container,
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );

      final feedback = await tester.runAsync(
        () => tester
            .widget<CreateCredentialsScreen>(
              find.byType(CreateCredentialsScreen),
            )
            .onSubmit('Abc_1234', 'msalas85'),
      );
      expect(feedback?.message, contains('Tu cuenta quedó creada'));
      // Es la unica salida: sin este tipo, la pantalla no ofrece el login.
      expect(feedback, isA<AlreadyRegisteredFeedback>());

      tester
          .widget<CreateCredentialsScreen>(find.byType(CreateCredentialsScreen))
          .onGoToLogin!();
      await tester.pumpAndSettle();
      expect(
        _location(container),
        _path(OnboardingRoutes.login, AccountSituation.newUser),
      );
      // Sin `username` en la respuesta, el elegido: `signin` ya no acepta el
      // RIF (backend `feat/username-instead-of-rif`).
      expect(find.text('msalas85'), findsOneWidget);
      expect(find.text('V000000019'), findsNothing);
    },
  );

  testWidgets('la clave revisa el usuario contra el proceso', (tester) async {
    final newPerson = FakeNewPersonRepository(latency: Duration.zero);
    final container = await _pumpApp(tester, newPerson: newPerson);
    seedAtPassword(container);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.credentials, AccountSituation.newUser),
    );

    await tester.enterText(
      find.byKey(const Key('credentials_username_field')),
      'msalas1985',
    );
    await tester.pumpAndSettle();

    expect(newPerson.calls.last, endsWith(':msalas1985'));
    expect(
      find.text('Ese usuario ya existe. Prueba con otro.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('credentials_suggestion_msalas85')),
      findsOneWidget,
    );
  });

  testWidgets('el usuario que el cierre rechaza por sus reglas va al campo', (
    tester,
  ) async {
    final container = await _pumpApp(
      tester,
      newPerson: _ClosingWithInvalidUsername(),
    );
    seedAtPassword(container);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.credentials, AccountSituation.newUser),
    );

    final feedback = await tester.runAsync(
      () => tester
          .widget<CreateCredentialsScreen>(find.byType(CreateCredentialsScreen))
          .onSubmit('Abc_1234', 'msalas85'),
    );

    expect(feedback, isA<UsernameInvalidFeedback>());
  });

  /// "Soy nuevo" parado en el login de respaldo: el cierre creo la cuenta pero
  /// no devolvio la sesion. La pila es la que arma la app: el flujo apilado
  /// sobre el login y el login abierto con `go` desde la clave.
  Future<ProviderContainer> atLoginAfterSignUp(
    WidgetTester tester, {
    User user = _user,
  }) async {
    final container = await _pumpApp(
      tester,
      newPerson: _ClosingWithoutSession(),
      user: user,
    );
    seedAtPassword(container);

    final router = container.read(goRouterProvider);
    for (final location in [
      Routes.activate,
      OnboardingRoutes.situation,
      _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
      _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
    ]) {
      unawaited(router.push(location));
      await tester.pumpAndSettle();
    }
    unawaited(
      router.push(
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => tester
          .widget<CreateCredentialsScreen>(find.byType(CreateCredentialsScreen))
          .onSubmit('Abc_1234', 'msalas85'),
    );
    tester
        .widget<CreateCredentialsScreen>(find.byType(CreateCredentialsScreen))
        .onGoToLogin!();
    await tester.pumpAndSettle();
    expect(
      _location(container),
      _path(OnboardingRoutes.login, AccountSituation.newUser),
    );
    return container;
  }

  void expectLeftTheFlow(ProviderContainer container, String location) {
    expect(_location(container), location);
    expect(find.byType(CreateCredentialsScreen), findsNothing);
    final data = container.read(onboardingProvider);
    expect(data.createdUsername, isNull, reason: 'el flujo quedó cargado');
    expect(data.assignedRif, isNull);
  }

  testWidgets(
    'en "soy nuevo", tras crear la cuenta el atrás del sistema sale al inicio',
    (tester) async {
      final container = await atLoginAfterSignUp(tester);

      // Sin el PopScope nadie lo atiende y en Android se cierra la app.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();

      expectLeftTheFlow(container, Routes.login);
    },
  );

  testWidgets(
    'en "soy nuevo", tras crear la cuenta la flecha sale al inicio',
    (tester) async {
      final container = await atLoginAfterSignUp(tester);

      tester
          .widget<OnboardingLoginScreen>(find.byType(OnboardingLoginScreen))
          .onBack!();
      await tester.pumpAndSettle();

      expectLeftTheFlow(container, Routes.login);
    },
  );

  /// Lo que hace el login del flujo al entrar: abre la sesion y le pasa a
  /// la ruta el requisito de onboarding del token.
  Future<void> signInFromFlow(
    WidgetTester tester,
    ProviderContainer container,
    OnboardingRequirement onboarding,
  ) async {
    await tester.runAsync(
      () => container
          .read(authProvider.notifier)
          .adoptSession(const AuthTokens(accessToken: 'a')),
    );
    tester
        .widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin))
        .onAuthenticated(onboarding);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'en "soy nuevo", entrar con la cuenta recién creada sigue a la biometría',
    (tester) async {
      final container = await atLoginAfterSignUp(
        tester,
        user: const User(
          id: 7,
          username: 'msalas85',
          roles: [UserRole.contribuyente],
        ),
      );

      await signInFromFlow(tester, container, OnboardingRequirement.none);

      expect(
        _location(container),
        _path(OnboardingRoutes.biometrics, AccountSituation.newUser),
      );
    },
  );

  // QA, 23/11 (v0.15.0+25): el cierre fallo por el correo, entro por el
  // enlace con la cuenta que ya tenia y la app le dijo «Tu cuenta está
  // lista» y lo llevo al Inicio, saltandose su onboarding pendiente.
  testWidgets(
    'en "soy nuevo", entrar con otra cuenta sigue su onboarding pendiente',
    (tester) async {
      final container = await atLoginAfterSignUp(tester);

      await signInFromFlow(tester, container, OnboardingRequirement.personal);

      expect(_location(container), AccountRecoveryRoutes.pendingLookup);
    },
  );

  testWidgets(
    'en "soy nuevo", el login del flujo retiene la clave solo si sigue a la '
    'biometría',
    (tester) async {
      final container = await atLoginAfterSignUp(
        tester,
        user: const User(
          id: 7,
          username: 'msalas85',
          roles: [UserRole.contribuyente],
        ),
      );
      tester
          .widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin))
          .onPassword!('Abc_1234');

      await signInFromFlow(tester, container, OnboardingRequirement.none);

      expect(
        container.read(pendingBiometricPasswordProvider).take(),
        'Abc_1234',
      );
    },
  );

  testWidgets(
    'el login de persona del flujo reclama el teléfono para quien entra (D3)',
    (tester) async {
      await atLoginAfterSignUp(tester);

      expect(
        tester
            .widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin))
            .claimsDevice,
        isTrue,
      );
    },
  );

  testWidgets(
    'en "soy nuevo", entrar con otra cuenta no deja la clave retenida',
    (tester) async {
      final container = await atLoginAfterSignUp(tester);
      tester
          .widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin))
          .onPassword!('Otra_1234');

      await signInFromFlow(tester, container, OnboardingRequirement.personal);

      expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
    },
  );

  testWidgets(
    'en "soy nuevo", entrar con otra cuenta ya al día va a su Inicio',
    (tester) async {
      final container = await atLoginAfterSignUp(tester);

      await signInFromFlow(tester, container, OnboardingRequirement.none);

      expectLeftTheFlow(container, Routes.home);
    },
  );

  testWidgets(
    'en "soy nuevo", volver al login desde la biometría y salir lleva al '
    'Inicio con la sesión',
    (tester) async {
      final container = await atLoginAfterSignUp(tester);
      await tester.runAsync(
        () => container
            .read(sessionControllerProvider)
            .onAuthenticated(
              const AuthTokens(accessToken: 'a'),
              onboarding: OnboardingRequirement.none,
            ),
      );
      await tester.pumpAndSettle();
      unawaited(
        container
            .read(goRouterProvider)
            .push(_path(OnboardingRoutes.biometrics, AccountSituation.newUser)),
      );
      // La biometria muestra un spinner mientras consulta el sensor:
      // `pumpAndSettle` no terminaria nunca.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // El primer atrás cierra la biometría; el segundo sale del login.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        _location(container),
        _path(OnboardingRoutes.login, AccountSituation.newUser),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expectLeftTheFlow(container, Routes.home);
    },
  );

  testWidgets('el fin sin sesion ni empresa no siembra un token de demo', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.done, AccountSituation.newUser),
    );
    final home = find.byKey(const Key('success_go_home'));
    await tester.ensureVisible(home);
    await tester.tap(home);
    await tester.pumpAndSettle();

    expect(
      await container.read(tokenStoreProvider).readAccessToken(),
      isNull,
      reason: 'ningun personal-demo-access',
    );
    expect(_location(container), Routes.login);
  });

  testWidgets('Soy nuevo abre la intro y la cedula manual', (tester) async {
    final container = await _pumpApp(tester);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.newAccountIntro, AccountSituation.newUser),
    );
    expect(find.byType(NewAccountIntroScreen), findsOneWidget);
    expect(find.text('Crea tu cuenta digital'), findsOneWidget);
    await tester.tap(find.byKey(const Key('new_account_start')));
    await tester.pumpAndSettle();
    expect(find.byType(CedulaScanScreen), findsOneWidget);
    expect(find.text('Paso 1 de 5'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cedula_manual_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cedula_number_field')), findsOneWidget);
    expect(find.byKey(const Key('login_captcha_field')), findsOneWidget);
  });

  testWidgets('cedula nueva abre sesion y sigue a prueba de vida', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    // La vista del escaneo no muestra el captcha: se carga a mano.
    container.listen(captchaProvider, (_, _) {});
    await tester.runAsync(() => container.read(captchaProvider.future));
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
    );
    final outcome = await tester.runAsync(
      () => tester
          .widget<CedulaScanScreen>(find.byType(CedulaScanScreen))
          .onContinue('V', '12345678', 'ABC123'),
    );
    await tester.pumpAndSettle();

    expect(outcome, isNull);
    expect(container.read(onboardingProvider).onboardingSession, isNotNull);
    expect(
      _location(container),
      _path(OnboardingRoutes.liveness, AccountSituation.newUser),
    );
    expect(find.byType(LivenessConsentScreen), findsOneWidget);
    expect(find.text('Paso 1 de 5'), findsOneWidget);
  });

  testWidgets('cedula con cuenta lleva al login, no a reactivar', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    // La vista del escaneo no muestra el captcha: se carga a mano.
    container.listen(captchaProvider, (_, _) {});
    await tester.runAsync(() => container.read(captchaProvider.future));
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
    );
    await tester.runAsync(
      () => tester
          .widget<CedulaScanScreen>(find.byType(CedulaScanScreen))
          .onContinue('V', '11111111', 'ABC123'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StepResultScreen), findsOneWidget);
    expect(find.text('Ya tienes una cuenta'), findsOneWidget);
    expect(find.text(hasAccountMessage), findsOneWidget);
    expect(find.text('Reactivar mi cuenta'), findsNothing);
    expect(container.read(onboardingProvider).onboardingSession, isNull);

    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(_location(container), Routes.login);
    // Sale del flujo: lo reunido no queda para la proxima vez.
    expect(container.read(onboardingProvider).situation, isNull);
  });

  testWidgets('cedula E abre el proceso', (tester) async {
    final container = await _pumpApp(tester);
    container.listen(captchaProvider, (_, _) {});
    await tester.runAsync(() => container.read(captchaProvider.future));
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
    );
    final message = await tester.runAsync(
      () => tester
          .widget<CedulaScanScreen>(find.byType(CedulaScanScreen))
          .onContinue('E', '81234567', 'ABC123'),
    );
    expect(message, isNull);
    expect(container.read(onboardingProvider).onboardingSession, isNotNull);
  });

  testWidgets(
    'cedula con RIF sin cuenta abre normal y sigue a la prueba de vida',
    (
      tester,
    ) async {
      // Desde el 2026-11-11 la apertura no da 409: el RIF aparece al registrar.
      final container = await _pumpApp(tester);
      container.listen(captchaProvider, (_, _) {});
      await tester.runAsync(() => container.read(captchaProvider.future));
      await _go(
        tester,
        container,
        _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
      );
      await tester.runAsync(
        () => tester
            .widget<CedulaScanScreen>(find.byType(CedulaScanScreen))
            .onContinue('V', '22222222', 'ABC123'),
      );
      await tester.pumpAndSettle();

      expect(
        _location(container),
        _path(OnboardingRoutes.liveness, AccountSituation.newUser),
      );
    },
  );

  testWidgets('"Saltar verificación" de "Soy nuevo" sigue a «Tu cuenta»', (
    tester,
  ) async {
    final newPerson = FakeNewPersonRepository(latency: Duration.zero);
    final bypass = _RecordingBypass();
    final container = await _pumpApp(
      tester,
      newPerson: newPerson,
      bypass: bypass,
    );
    // Como al tocar "Soy nuevo": la confirmacion va al proceso de persona
    // nueva solo con esta situacion.
    container
        .read(onboardingProvider.notifier)
        .selectSituation(AccountSituation.newUser);
    container.listen(captchaProvider, (_, _) {});
    await tester.runAsync(() => container.read(captchaProvider.future));
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
    );
    await tester.runAsync(
      () => tester
          .widget<CedulaScanScreen>(find.byType(CedulaScanScreen))
          .onContinue('V', '12345678', 'ABC123'),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('liveness_skip_button')));
    await tester.tap(find.byKey(const Key('liveness_skip_button')));
    await tester.pumpAndSettle();

    expect(bypass.forced, ['V-12345678']);
    expect(newPerson.calls, ['open:V-12345678', 'identity']);
    expect(
      _location(container),
      _path(OnboardingRoutes.account, AccountSituation.newUser),
    );
  });

  testWidgets('new person shows Tu cuenta after liveness', (tester) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
      ..debugSeed(
        (data) => data.copyWith(
          onboardingSession: const OnboardingSession(
            token: 'tok',
            expiresAt: null,
            email: SessionContact(confirmed: false),
            phone: SessionContact(confirmed: false),
            nextStep: OnboardingNextStep.unknown,
          ),
        ),
      );
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.livenessCapture, AccountSituation.newUser),
    );

    tester
        .widget<LivenessCaptureScreen>(
          find.byType(LivenessCaptureScreen),
        )
        .onOutcome(LivenessOutcome.success);
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.account, AccountSituation.newUser),
    );
    expect(
      container.read(onboardingProvider).identity?.fullName,
      FakeNewPersonRepository.demoName,
    );
    // «Tu cuenta», con el primer nombre que trajo el SAIME.
    expect(find.text('Mariana, vamos a crear tu cuenta'), findsOneWidget);
    expect(find.text('Paso 1 de 5'), findsOneWidget);

    await tester.tap(find.byKey(const Key('activation_case_continue')));
    await tester.pumpAndSettle();
    expect(
      _location(container),
      _path(OnboardingRoutes.email, AccountSituation.newUser),
    );
  });

  testWidgets(
    'foreign new person goes nationality then address then password',
    (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(onboardingProvider.notifier)
        ..selectSituation(AccountSituation.newUser)
        ..setValidatedIdNumber(nationality: 'E', idNumber: '81234567');
      await _go(
        tester,
        container,
        _path(OnboardingRoutes.phoneOtp, AccountSituation.newUser),
      );
      await _afterOtp(tester);
      await tester.pumpAndSettle();
      // Sin datos personales: el SAIME los trae; la nacionalidad sí la exige
      // el registro de una cédula E.
      expect(
        _location(container),
        _path(OnboardingRoutes.nationality, AccountSituation.newUser),
      );
      expect(find.text('Paso 4 de 5'), findsOneWidget);

      tester
          .widget<NationalityScreen>(find.byType(NationalityScreen))
          .onContinue(const CatalogOption(code: 'CO', label: 'COLOMBIA'));
      await tester.pumpAndSettle();
      expect(
        _location(container),
        _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
      );
      expect(container.read(onboardingProvider).nationalityCountry?.code, 'CO');

      tester
          .widget<AddressFormScreen>(find.byType(AddressFormScreen))
          .onConfirmed!();
      await tester.pumpAndSettle();
      expect(
        _location(container),
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );
    },
  );

  testWidgets('correo, telefono, domicilio y clave son pasos 2 a 5', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    for (final (route, step) in [
      (OnboardingRoutes.email, 2),
      (OnboardingRoutes.phone, 3),
      (OnboardingRoutes.addressForm, 4),
      (OnboardingRoutes.credentials, 5),
    ]) {
      await _go(tester, container, _path(route, AccountSituation.newUser));
      expect(find.text('Paso $step de 5'), findsOneWidget, reason: route);
      expect(find.text('Activa tu cuenta'), findsWidgets, reason: route);
    }
  });

  testWidgets('expired session in Soy nuevo returns to Activa tu cuenta', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    // Sin proceso abierto, como cuando el token vencio.
    container.read(onboardingProvider.notifier)
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678');
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.email, AccountSituation.newUser),
    );

    await tester
        .widget<ContactInputScreen>(find.byType(ContactInputScreen))
        .onSubmit('ana@correo.com');
    await tester.pumpAndSettle();

    expect(_location(container), Routes.activate);
    expect(find.byType(ActivateAccountScreen), findsOneWidget);
  });

  testWidgets('phone goes to address without personal data', (tester) async {
    final container = await _pumpApp(tester);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.phoneOtp, AccountSituation.newUser),
    );
    await _afterOtp(tester);
    await tester.pumpAndSettle();
    expect(
      _location(container),
      _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
    );
    expect(find.text('Paso 4 de 5'), findsOneWidget);
  });

  testWidgets('address goes to password without review', (tester) async {
    final container = await _pumpApp(tester);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
    );
    tester
        .widget<AddressFormScreen>(find.byType(AddressFormScreen))
        .onConfirmed!();
    await tester.pumpAndSettle();
    expect(
      _location(container),
      _path(OnboardingRoutes.credentials, AccountSituation.newUser),
    );
    expect(find.text('Crea tu usuario y tu clave'), findsOneWidget);
    expect(
      find.text('Con ellos entras en la app y en el portal web.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'missing personal data asks for it and resubmits the same address',
    (tester) async {
      final newPerson = _MissingThenSaved();
      final container = await _pumpApp(tester, newPerson: newPerson);
      _seedNewPersonSession(container);
      const address = FiscalAddress(roadName: 'URDANETA');
      container.read(onboardingProvider.notifier).setAddress(address);
      await _go(
        tester,
        container,
        _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
      );

      final form = tester.widget<AddressFormScreen>(
        find.byType(AddressFormScreen),
      );
      expect(await form.onConfirm!(address), isNull);
      form.onConfirmed!();
      await tester.pumpAndSettle();
      expect(
        _location(container),
        _path(OnboardingRoutes.personalData, AccountSituation.newUser),
      );
      expect(find.text('Paso 4 de 5'), findsOneWidget);

      _submitPersonalData(tester);
      await tester.pumpAndSettle();
      expect(newPerson.registered, [
        (roadName: 'URDANETA', withPersonalData: false),
        (roadName: 'URDANETA', withPersonalData: true),
      ]);
      expect(
        _location(container),
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );

      // Vuelve a sus datos y toca «Continuar» otra vez: sigue a la clave,
      // sin reabrir la nacionalidad ni el domicilio. Lo mismo no se reenvia.
      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();
      expect(find.byType(PersonalDataScreen), findsOneWidget);
      _submitPersonalData(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AddressFormScreen), findsNothing);
      expect(
        _location(container),
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );
      expect(newPerson.registered, hasLength(2));

      // Con un dato cambiado si se reenvia, y sigue igual a la clave.
      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();
      unawaited(
        tester
            .widget<PersonalDataScreen>(find.byType(PersonalDataScreen))
            .onContinue(_personalData.copyWith(firstName: 'MARIA')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AddressFormScreen), findsNothing);
      expect(
        _location(container),
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );
      expect(newPerson.registered, hasLength(3));
    },
  );

  testWidgets(
    'an unverified identity at registration restarts with a notice',
    (tester) async {
      // PRE y produccion desde el 2026-11-30: reintentar fallaria igual.
      final container = await _pumpApp(
        tester,
        newPerson: _IdentityInvalidRegistration(),
      );
      _seedNewPersonSession(container);
      const address = FiscalAddress(roadName: 'URDANETA');
      container.read(onboardingProvider.notifier).setAddress(address);
      await _go(
        tester,
        container,
        _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
      );

      final form = tester.widget<AddressFormScreen>(
        find.byType(AddressFormScreen),
      );
      expect(await form.onConfirm!(address), isNotNull);
      await tester.pumpAndSettle();

      expect(_location(container), Routes.activate);
      expect(find.byType(ActivateAccountScreen), findsOneWidget);
      expect(find.text(identityDataInvalidMessage), findsOneWidget);
    },
  );

  testWidgets('complete SAIME data never shows personal data', (tester) async {
    final newPerson = _MissingThenSaved(missingFirst: false);
    final container = await _pumpApp(tester, newPerson: newPerson);
    _seedNewPersonSession(container);
    const address = FiscalAddress(roadName: 'URDANETA');
    container.read(onboardingProvider.notifier).setAddress(address);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
    );

    final form = tester.widget<AddressFormScreen>(
      find.byType(AddressFormScreen),
    );
    expect(await form.onConfirm!(address), isNull);
    form.onConfirmed!();
    await tester.pumpAndSettle();
    expect(find.byType(PersonalDataScreen), findsNothing);
    expect(
      _location(container),
      _path(OnboardingRoutes.credentials, AccountSituation.newUser),
    );
  });

  testWidgets('rif without account goes to password', (tester) async {
    final newPerson = _MissingThenSaved(
      missingFirst: false,
      then: const NewPersonRegistrationRifWithoutAccount('V222222220'),
    );
    final container = await _pumpApp(tester, newPerson: newPerson);
    _seedNewPersonSession(container);
    const address = FiscalAddress(roadName: 'URDANETA');
    container.read(onboardingProvider.notifier).setAddress(address);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
    );

    final form = tester.widget<AddressFormScreen>(
      find.byType(AddressFormScreen),
    );
    expect(await form.onConfirm!(address), isNull);
    form.onConfirmed!();
    await tester.pumpAndSettle();
    expect(
      _location(container),
      _path(OnboardingRoutes.credentials, AccountSituation.newUser),
    );
  });

  testWidgets('con usuario, el correo verificado lleva al teléfono', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setIdentity(OnboardingDemoSource.identity)
      ..setEmail('a@b.test');

    await _go(tester, container, _path(OnboardingRoutes.emailOtp));
    await _afterOtp(tester);
    await tester.pumpAndSettle();

    expect(_location(container), _path(OnboardingRoutes.phone));
  });

  testWidgets('en "soy nuevo", el correo verificado lleva al teléfono', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
      ..setEmail('a@b.test');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.emailOtp, AccountSituation.newUser),
    );
    await _afterOtp(tester);
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.phone, AccountSituation.newUser),
    );
  });

  group('proceso de "ya tengo usuario"', () {
    Future<ProviderContainer> onPath(WidgetTester tester, String path) async {
      final container = await _pumpApp(tester);
      container.read(onboardingProvider.notifier)
        ..selectSituation(AccountSituation.existingUser)
        ..setIdentity(OnboardingDemoSource.identity);
      await _go(tester, container, path);
      return container;
    }

    testWidgets('correo de "ya tengo usuario": Paso 2 de 7 del proceso', (
      tester,
    ) async {
      await onPath(tester, _path(OnboardingRoutes.email));

      expect(find.text('Paso 2 de 7'), findsOneWidget);
      expect(find.text('Actualización de datos'), findsOneWidget);
    });

    testWidgets('el resultado del SAIME vuelve a explicar la prueba', (
      tester,
    ) async {
      final container = await onPath(
        tester,
        OnboardingRoutes.livenessResultPath(
          AccountSituation.existingUser,
          LivenessOutcome.failed,
        ),
      );

      expect(find.text('No hubo coincidencia'), findsOneWidget);
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();

      expect(_location(container), _path(OnboardingRoutes.liveness));
    });

    testWidgets('contactos de una activación llevan su proceso', (
      tester,
    ) async {
      await onPath(
        tester,
        OnboardingRoutes.companyContactPath(
          OnboardingRoutes.email,
          CompanySituation.existingUser,
        ),
      );

      expect(find.byType(ContactInputScreen), findsOneWidget);
      expect(find.text('Acceso empresarial'), findsOneWidget);
      expect(find.text('Paso 4 de 4'), findsOneWidget);
    });

    /// Revision con el camino de correccion de los contactos apilado encima.
    Future<ProviderContainer> correctingContacts(
      WidgetTester tester, {
      required bool reviewInStack,
    }) async {
      final container = await _pumpApp(tester);
      container.read(onboardingProvider.notifier)
        ..selectSituation(AccountSituation.existingUser)
        ..setIdentity(OnboardingDemoSource.identity)
        ..setPhone('04141234567');
      final router = container.read(goRouterProvider);
      final otp = Uri(
        path: _path(OnboardingRoutes.phoneOtp),
        queryParameters: const {'returnTo': 'review'},
      ).toString();
      if (reviewInStack) {
        await _go(tester, container, _path(OnboardingRoutes.addressForm));
        unawaited(router.push(_path(OnboardingRoutes.review)));
        await tester.pumpAndSettle();
        unawaited(router.push(otp));
      } else {
        router.go(otp);
      }
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('corregir un contacto desde la revisión vuelve a ella y el '
        'atrás no cierra la app', (tester) async {
      final container = await correctingContacts(tester, reviewInStack: true);

      await _afterOtp(tester);
      await tester.pumpAndSettle();

      expect(_location(container), _path(OnboardingRoutes.review));
      expect(container.read(goRouterProvider).canPop(), isTrue);
    });

    testWidgets('con la sesión vencida, la revisión se alcanza con go y sigue '
        'funcionando', (tester) async {
      final container = await correctingContacts(tester, reviewInStack: false);

      await _afterOtp(tester);
      await tester.pumpAndSettle();

      expect(_location(container), _path(OnboardingRoutes.review));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('corregir contactos desde la revisión no repite SAIME', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setIdentity(OnboardingDemoSource.identity)
      ..setEmail('a@b.test');

    await _go(
      tester,
      container,
      Uri(
        path: _path(OnboardingRoutes.emailOtp),
        queryParameters: const {'returnTo': 'review'},
      ).toString(),
    );
    await _afterOtp(tester);
    await tester.pumpAndSettle();

    expect(_location(container), _path(OnboardingRoutes.phone));
  });

  testWidgets('revision abre la clave', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..selectSituation(AccountSituation.newUser)
      ..debugSeed(
        (data) => data.copyWith(
          email: const VerifiedContact(value: 'a@b.test', isVerified: true),
          phone: const VerifiedContact(value: '04141234567', isVerified: true),
          addressConfirmed: true,
        ),
      );
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.review, AccountSituation.newUser),
    );
    final review = tester.widget<InformationReviewScreen>(
      find.byType(InformationReviewScreen),
    );
    expect(review.onEditEmail, isNotNull);
    expect(review.onEditPhone, isNotNull);
    expect(review.onEditAddress, isNotNull);
    review.onContinue();
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.credentials, AccountSituation.newUser),
    );
    expect(find.text('Paso 5 de 5'), findsOneWidget);
  });

  testWidgets(
    'un RIF sin cuenta del registro va directo a la clave y cierra con '
    'completion, sin signup',
    (tester) async {
      final container = await _pumpApp(
        tester,
        newPerson: _RegistrationRifWithoutAccount(),
      );
      seedAtPassword(container);
      container
          .read(onboardingProvider.notifier)
          .debugSeed(
            (data) => data.copyWith(addressConfirmed: false),
          );
      await _go(
        tester,
        container,
        _path(OnboardingRoutes.addressForm, AccountSituation.newUser),
      );

      final form = tester.widget<AddressFormScreen>(
        find.byType(AddressFormScreen),
      );
      form.onReview(const FiscalAddress(roadName: 'URDANETA'));
      final error = await tester.runAsync(
        () => form.onConfirm!(const FiscalAddress(roadName: 'URDANETA')),
      );
      expect(error, isNull);
      form.onConfirmed!();
      await tester.pumpAndSettle();

      expect(
        _location(container),
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );
      // Desde el 12/11 el RIF no es el usuario: la pantalla no lo muestra.
      expect(
        find.text(FakeNewPersonRepository.rifWithoutAccountRif),
        findsNothing,
      );

      final feedback = await tester.runAsync(
        () => tester
            .widget<CreateCredentialsScreen>(
              find.byType(CreateCredentialsScreen),
            )
            .onSubmit('Abc_1234', 'msalas85'),
      );

      expect(feedback, isNull);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
      // La clave recien creada queda en memoria para el paso de biometria.
      expect(
        container.read(pendingBiometricPasswordProvider).take(),
        'Abc_1234',
      );
    },
  );

  testWidgets('la biometria registra el equipo con la clave retenida, sin '
      'pedirla', (tester) async {
    final signin = _enrollingSignin();
    final container = await _pumpApp(tester, signin: signin);
    // Como al cerrar «Soy nuevo»: la sesion de la cuenta recien creada.
    await tester.runAsync(
      () => container
          .read(authProvider.notifier)
          .adoptSession(const AuthTokens(accessToken: 'a')),
    );
    container.read(pendingBiometricPasswordProvider).hold('Abc_1234');
    await _goWithoutSettle(
      tester,
      container,
      _path(OnboardingRoutes.biometrics, AccountSituation.newUser),
    );

    final outcome = await tester.runAsync(
      () => tester
          .widget<BiometricsScreen>(find.byType(BiometricsScreen))
          .activate(),
    );

    expect(outcome, isA<BiometricEnrolled>());
    verify(
      () => signin.enroll(username: _user.username, password: 'Abc_1234'),
    ).called(1);
    expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
  });

  testWidgets('reiniciar el onboarding descarta la clave retenida', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(pendingBiometricPasswordProvider).hold('Abc_1234');

    container.read(onboardingProvider.notifier).reset();

    expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
  });

  testWidgets('reiniciar la recuperación descarta la clave retenida', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(pendingBiometricPasswordProvider).hold('Abc_1234');

    container.read(accountRecoveryFlowProvider.notifier).reset();

    expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
  });

  testWidgets('«Ahora no» descarta la clave retenida', (tester) async {
    final container = await _pumpApp(tester);
    container.read(pendingBiometricPasswordProvider).hold('Abc_1234');
    await _goWithoutSettle(
      tester,
      container,
      _path(OnboardingRoutes.biometrics, AccountSituation.newUser),
    );

    tester
        .widget<BiometricsScreen>(find.byType(BiometricsScreen))
        .onFinished(false);
    await tester.pumpAndSettle();

    expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
  });

  testWidgets('clave creada sigue a biometria y listo', (tester) async {
    final container = await _pumpApp(tester);
    await _go(
      tester,
      container,
      _path(OnboardingRoutes.credentials, AccountSituation.newUser),
    );
    tester
        .widget<CreateCredentialsScreen>(
          find.byType(CreateCredentialsScreen),
        )
        .onCreated();
    // La biometria muestra un spinner mientras consulta el sensor:
    // `pumpAndSettle` no terminaria nunca.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(BiometricsScreen), findsOneWidget);
    tester
        .widget<BiometricsScreen>(
          find.byType(BiometricsScreen),
        )
        .onFinished(false);
    await tester.pumpAndSettle();
    expect(
      _location(container),
      _path(OnboardingRoutes.done, AccountSituation.newUser),
    );
  });
}

/// Lo que hace el OTP al confirmar el dato, sin escribir un codigo: el aviso
/// verde ya no es una pantalla, y a donde sigue lo decide el router.
Future<void> _afterOtp(WidgetTester tester) async {
  tester
      .widget<OtpVerificationScreen>(find.byType(OtpVerificationScreen))
      .onVerified!();
  await tester.pump();
}

/// Datos personales de prueba.
final _personalData = PersonalData(
  firstName: 'Ana',
  firstSurname: 'Pérez',
  birthDate: DateTime(1990, 2, 28),
  sex: Sex.female,
  maritalStatus: MaritalStatus.single,
);

/// Entrega los datos de [_personalData] desde "Sus datos personales".
void _submitPersonalData(WidgetTester tester) => tester
    .widget<PersonalDataScreen>(find.byType(PersonalDataScreen))
    .onContinue(_personalData);

/// Navega a [path] sin `pumpAndSettle`: la biometria muestra un spinner
/// mientras consulta el sensor y el reposo no llegaria nunca.
Future<void> _goWithoutSettle(
  WidgetTester tester,
  ProviderContainer container,
  String path,
) async {
  container.read(goRouterProvider).go(path);
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Proceso de «Soy nuevo» ya abierto, como lo deja la cedula.
void _seedNewPersonSession(ProviderContainer container) {
  container.read(onboardingProvider.notifier)
    ..selectSituation(AccountSituation.newUser)
    ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
    ..debugSeed(
      (data) => data.copyWith(
        onboardingSession: const OnboardingSession(
          token: 'tok',
          expiresAt: null,
          email: SessionContact(confirmed: true),
          phone: SessionContact(confirmed: true),
          nextStep: OnboardingNextStep.unknown,
        ),
      ),
    );
}

/// Registro que rechaza la identidad, como PRE y produccion desde el
/// 2026-11-30 con una certificacion que no esta verificada.
class _IdentityInvalidRegistration extends FakeNewPersonRepository {
  _IdentityInvalidRegistration() : super(latency: Duration.zero);

  @override
  Future<Result<NewPersonRegistration>> register({
    required String sessionToken,
    required FiscalAddress address,
    String? nationalityCode,
    PersonalData? personalData,
  }) async => const Error(
    ValidationFailure(
      message:
          'No se pudieron leer sus datos personales de la verificación de '
          'identidad. Comience de nuevo o comuníquese con soporte.',
      code: identityDataInvalidCode,
    ),
  );
}

/// Registro que, con [missingFirst], responde la primera vez que al SAIME le
/// falto la fecha de nacimiento, y despues [then]. Anota cada envio.
class _MissingThenSaved extends FakeNewPersonRepository {
  _MissingThenSaved({
    this.missingFirst = true,
    this.then = const NewPersonRegistrationSaved(),
  }) : super(latency: Duration.zero);

  final bool missingFirst;
  final NewPersonRegistration then;
  final registered = <({String? roadName, bool withPersonalData})>[];

  @override
  Future<Result<NewPersonRegistration>> register({
    required String sessionToken,
    required FiscalAddress address,
    String? nationalityCode,
    PersonalData? personalData,
  }) async {
    registered.add((
      roadName: address.roadName,
      withPersonalData: personalData != null,
    ));
    if (missingFirst && registered.length == 1) {
      return const Success(
        NewPersonRegistrationMissingPersonalData('birthDate'),
      );
    }
    return Success(then);
  }
}
