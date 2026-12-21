import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/password_login_marker.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/preferences/app_preferences.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';

import '../../../support/captcha_gate_on.dart';
import '../../../support/fake_runtime_environment.dart';
import '../../../support/in_memory_device_flags.dart';
import '../../../support/in_memory_secure_storage.dart';
import '../../../support/taxpayer_fixtures.dart';
import '../../../support/tiny_png.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

/// Persona natural con el onboarding pendiente.
const _pendingPerson = User(
  id: 7,
  username: 'vriverov',
  roles: [UserRole.contribuyente],
  hasCompletedOnboarding: false,
);

class MockCaptchaRepository extends Mock implements CaptchaRepository {}

class _MockSignin extends Mock implements BiometricSignin {}

/// Contador de renovaciones del captcha, compartido entre instancias.
///
/// Vive fuera del notifier porque `captchaProvider` es `autoDispose`: cuando se
/// queda sin oyentes —por ejemplo durante un login lento— Riverpod lo destruye
/// y al volver a leerlo crea una instancia nueva. Un contador dentro del
/// notifier se perderia ahi, y ademas Riverpod prohibe reutilizar la misma
/// instancia en dos construcciones.
class _CaptchaSpy {
  int refreshCount = 0;
}

/// Captcha falso con un desafio siempre listo.
///
/// Cuenta los `refresh()` porque una de las reglas del flujo es justamente
/// cuando se pide un desafio nuevo: `signin` consume el token, y no renovarlo
/// haria fallar el intento siguiente por una razon que el usuario no ve.
class _FakeCaptcha extends Captcha {
  _FakeCaptcha(this.spy);

  final _CaptchaSpy spy;

  @override
  Future<CaptchaChallenge> build() async => _challenge;

  @override
  Future<void> refresh() async {
    spy.refreshCount++;
  }
}

/// Captcha que nunca carga, para el caso de intentar entrar sin desafio.
class _BrokenCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      throw const FailureException(NetworkFailure());

  @override
  Future<void> refresh() async {}
}

final _challenge = CaptchaChallenge(
  token: 'captcha-1',
  image: kTinyPng,
);

const _user = User(
  id: 1,
  username: 'v1111111111',
  roles: [UserRole.contribuyente],
);
const _tokens = AuthTokens(accessToken: 'jwt-1');

/// Espera a que el `build()` asincronico del notifier termine, sin propagar el
/// error cuando el estado resultante es `AsyncError`.
///
/// Se lee `.future` y no se hace `pump`: con el retry automatico de Riverpod
/// desactivado (`_noAutoRetry`), `.future` completa con el error en vez de
/// quedar pendiente para siempre esperando un reintento.
Future<void> _settle(ProviderContainer container) async {
  try {
    await container.read(authProvider.future);
  } on Object {
    // El caso de error es justamente lo que el test verifica despues.
  }
}

void main() {
  setUpAll(() => registerFallbackValue(_tokens));

  late MockAuthRepository repository;
  late MockCaptchaRepository captchaRepository;
  late InMemorySecureStorage storage;
  late _MockSignin signin;
  late _CaptchaSpy captcha;
  late FakeRuntimeEnvironment runtime;
  late FakeEnvironmentPrompter prompter;

  /// Tokens cuya sesion se cerro en el servidor (`POST /api/auth/logout`).
  late List<String> revoked;

  setUp(() {
    repository = MockAuthRepository();
    captchaRepository = MockCaptchaRepository();
    storage = InMemorySecureStorage();
    captcha = _CaptchaSpy();
    revoked = [];
    signin = _MockSignin();
    when(signin.canUnlock).thenAnswer((_) async => false);
    when(signin.record).thenAnswer((_) async => null);
    when(() => signin.keepOnlyFor(any())).thenAnswer((_) async {});
    when(signin.forgetLocal).thenAnswer((_) async {});
    runtime = FakeRuntimeEnvironment();
    prompter = FakeEnvironmentPrompter();
  });

  /// Container con el repositorio mockeado y un storage en memoria.
  ///
  /// Si [withSession] es true, se deja el token persistido y se restaura la
  /// sesion, como si la app se estuviera reabriendo.
  Future<ProviderContainer> makeContainer({
    bool withSession = false,
    Captcha Function()? captchaOverride,
    bool withCaptcha = true,
  }) async {
    final container = ProviderContainer(
      overrides: [
        // Encendido salvo que el test diga otra cosa: el camino sin aviso
        // tiene su grupo.
        if (withCaptcha) captchaGateProvider.overrideWith(CaptchaGateOn.new),
        secureStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(repository),
        captchaRepositoryProvider.overrideWithValue(captchaRepository),
        sessionRevokerProvider.overrideWithValue((token) async {
          revoked.add(token);
          return true;
        }),
        captchaProvider.overrideWith(
          captchaOverride ?? () => _FakeCaptcha(captcha),
        ),
        biometricSigninProvider.overrideWithValue(signin),
        // El entorno en memoria: limpio salvo que el test diga otra cosa.
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        environmentPrompterProvider.overrideWithValue(prompter),
        isProdBuildProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);

    if (withSession) {
      await container.read(tokenStoreProvider).save(_tokens);
    }
    await container.read(sessionControllerProvider).restore();
    await container.read(appPreferencesProvider).restore();

    return container;
  }

  /// Deja el captcha resuelto y devuelve el container listo para un login.
  Future<ProviderContainer> readyToLogin() async {
    final container = await makeContainer();
    await container.read(authProvider.future);
    await container.read(captchaProvider.future);
    return container;
  }

  void stubCaptchaOk() {
    when(
      () => captchaRepository.verifyCaptcha(
        token: any(named: 'token'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => const Success(true));
  }

  /// Responde [result] a `/me`, se pida como se pida: el arranque usa
  /// `currentUser()` y el login y la huella, `userFor(tokens)`.
  void stubProfile(Result<User> result) {
    when(() => repository.currentUser()).thenAnswer((_) async => result);
    when(() => repository.userFor(any())).thenAnswer((_) async => result);
  }

  void stubLogin(Result<AuthTokens> result) {
    when(
      () => repository.login(
        username: any(named: 'username'),
        password: any(named: 'password'),
        captchaToken: any(named: 'captchaToken'),
      ),
    ).thenAnswer((_) async => result);
  }

  Future<bool> doLogin(
    ProviderContainer container, {
    String username = 'vgonzalez12345678',
    String password = 'x',
    String captchaCode = 'GYQ8JZ',
    bool rememberUser = false,
    LoginGate? gate,
    ConfirmSessionReplace? confirmReplace,
    bool claimsDevice = false,
  }) => container
      .read(authProvider.notifier)
      .login(
        username: username,
        password: password,
        captchaCode: captchaCode,
        rememberUser: rememberUser,
        gate: gate,
        confirmReplace: confirmReplace,
        claimsDevice: claimsDevice,
      );

  group('AuthNotifier.build', () {
    test('sin sesion queda unauthenticated y no llama al backend', () async {
      final container = await makeContainer();

      final state = await container.read(authProvider.future);

      expect(state, const AuthState.unauthenticated());
      verifyNever(() => repository.currentUser());
    });

    test('con sesion persistida recupera el usuario', () async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => const Success(_user));
      final container = await makeContainer(withSession: true);

      final state = await container.read(authProvider.future);

      expect(state, const AuthState.authenticated(_user));
      verify(() => repository.currentUser()).called(1);
    });

    test('un 401 al recuperar el perfil limpia la sesion', () async {
      // Con un JWT de 24 h sin refresh, este es el camino normal de "paso un
      // dia desde el ultimo login", no una anomalia.
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => const Error(UnauthorizedFailure()));
      final container = await makeContainer(withSession: true);

      final state = await container.read(authProvider.future);

      expect(state, const AuthState.unauthenticated());
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
      expect(await container.read(tokenStoreProvider).read(), isNull);
    });

    test('un fallo de red NO borra la sesion', () async {
      // Abrir la app sin conexion no puede expulsar al usuario: lo mandaria a
      // un login que tampoco puede completar. La sesion se conserva y el error
      // se expone para que la pantalla ofrezca reintentar.
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      final container = await makeContainer(withSession: true);

      container.listen(authProvider, (_, _) {});
      await _settle(container);

      expect(container.read(authProvider).hasError, isTrue);
      expect(
        failureOf(container.read(authProvider).error!),
        isA<NetworkFailure>(),
      );
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
        reason: 'la sesion sigue valida; lo que falta es el perfil',
      );
      expect(
        await container.read(tokenStoreProvider).read(),
        isNotNull,
        reason: 'el token no se toca',
      );
    });

    test('un 5xx tampoco borra la sesion', () async {
      when(() => repository.currentUser()).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 503)),
      );
      final container = await makeContainer(withSession: true);

      container.listen(authProvider, (_, _) {});
      await _settle(container);

      expect(container.read(authProvider).hasError, isTrue);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
    });
  });

  group('AuthNotifier.reloadUser', () {
    const withCompany = User(
      id: 1,
      username: 'v1111111111',
      roles: [UserRole.contribuyente],
      links: SessionLinks(
        companies: [
          SessionCompany(
            rif: 'J000000022',
            legalName: 'ORINOCO CA',
            relations: ['SOCIO'],
          ),
        ],
      ),
    );

    test('publica las empresas nuevas sin pasar por la carga', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);
      final states = <AsyncValue<AuthState>>[];
      container.listen(authProvider, (_, next) => states.add(next));
      stubProfile(const Success(withCompany));

      final reloaded = await container.read(authProvider.notifier).reloadUser();

      expect(reloaded, isTrue);
      expect(states.whereType<AsyncLoading<AuthState>>(), isEmpty);
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(withCompany),
      );
    });

    test('un fallo deja el usuario que habia', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);
      stubProfile(const Error(NetworkFailure()));

      final reloaded = await container.read(authProvider.notifier).reloadUser();

      expect(reloaded, isFalse);
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
    });

    test('otra persona no se publica', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);
      stubProfile(
        const Success(
          User(id: 2, username: 'v2', roles: [UserRole.contribuyente]),
        ),
      );

      final reloaded = await container.read(authProvider.notifier).reloadUser();

      expect(reloaded, isFalse);
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
    });

    test('sin sesion no hace nada', () async {
      final container = await makeContainer();
      await container.read(authProvider.future);

      final reloaded = await container.read(authProvider.notifier).reloadUser();

      expect(reloaded, isFalse);
      verifyNever(() => repository.currentUser());
    });
  });

  group('AuthNotifier.login: captcha', () {
    test('verifica el captcha antes de mandar las credenciales', () async {
      // Si se invirtiera el orden, un codigo mal transcrito gastaria un intento
      // de login y el backend consumiria el desafio igual.
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
      final container = await readyToLogin();

      await doLogin(container);

      verifyInOrder([
        () =>
            captchaRepository.verifyCaptcha(token: 'captcha-1', code: 'GYQ8JZ'),
        () => repository.login(
          username: 'vgonzalez12345678',
          password: 'x',
          captchaToken: 'captcha-1',
        ),
      ]);
    });

    test('un codigo incorrecto no llega a mandar las credenciales', () async {
      when(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(false));
      final container = await readyToLogin();

      await doLogin(container);

      verifyNever(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      );
      final error = failureOf(container.read(authProvider).error!);
      expect(error.message, AuthNotifier.wrongCaptchaMessage);
    });

    test('un codigo incorrecto NO cambia la imagen', () async {
      // El token sigue vivo del lado del servidor. Cambiarle el desafio a quien
      // solo se equivoco al transcribirlo es hostil.
      when(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(false));
      final container = await readyToLogin();

      await doLogin(container);

      expect(captcha.refreshCount, 0);
    });

    test('un desafio vencido si pide uno nuevo', () async {
      when(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          ValidationFailure(message: 'token expirado, captcha-1'),
        ),
      );
      final container = await readyToLogin();

      await doLogin(container);

      expect(captcha.refreshCount, 1);
      expect(container.read(authProvider).hasError, isTrue);
    });

    test('renueva el desafio incluso cuando el login sale bien', () async {
      // `signin` consume el token pase lo que pase: sin renovarlo, el siguiente
      // intento fallaria por un desafio que ya no existe.
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
      final container = await readyToLogin();

      await doLogin(container);

      expect(captcha.refreshCount, 1);
    });

    test('tambien lo renueva cuando las credenciales son malas', () async {
      stubCaptchaOk();
      stubLogin(const Error(UnauthorizedFailure()));
      final container = await readyToLogin();

      await doLogin(container);

      expect(captcha.refreshCount, 1);
    });

    test('sin desafio cargado no se manda nada al backend', () async {
      final container = await makeContainer(
        captchaOverride: _BrokenCaptcha.new,
      );
      await container.read(authProvider.future);
      container.listen(captchaProvider, (_, _) {});

      await doLogin(container);

      verifyNever(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      );
      final error = failureOf(container.read(authProvider).error!);
      expect(error.message, AuthNotifier.missingCaptchaMessage);
    });
  });

  group('AuthNotifier.login: captcha por riesgo (2026-11-23)', () {
    Future<ProviderContainer> readyWithoutCaptcha() async {
      final container = await makeContainer(withCaptcha: false);
      await container.read(authProvider.future);
      return container;
    }

    test('sin el aviso no verifica captcha ni manda token', () async {
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
      final container = await readyWithoutCaptcha();

      final opened = await doLogin(container, captchaCode: '');

      expect(opened, isTrue);
      verifyNever(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      );
      verify(
        () => repository.login(
          username: 'vgonzalez12345678',
          password: 'x',
        ),
      ).called(1);
      // Nadie mostraba un desafio: no hay nada que renovar.
      expect(captcha.refreshCount, 0);
    });

    test('un error con captchaRequired enciende el aviso', () async {
      stubLogin(
        const Error(
          UnauthorizedFailure(
            code: 'USER_INCORRECT_PASSWORD',
            captchaRequired: true,
          ),
        ),
      );
      final container = await readyWithoutCaptcha();

      await doLogin(container, captchaCode: '');

      expect(container.read(captchaGateProvider), isTrue);
      expect(
        failureOf(container.read(authProvider).error!),
        isA<UnauthorizedFailure>(),
      );
    });

    test('un error sin la señal lo deja apagado', () async {
      stubLogin(
        const Error(UnauthorizedFailure(code: 'USER_INCORRECT_PASSWORD')),
      );
      final container = await readyWithoutCaptcha();

      await doLogin(container, captchaCode: '');

      expect(container.read(captchaGateProvider), isFalse);
    });

    test('con el aviso, el 503 que no consume el captcha no lo '
        'renueva', () async {
      stubCaptchaOk();
      stubLogin(
        const Error(
          ServerFailure(
            statusCode: 503,
            code: RiskCaptcha.riskUnavailableCode,
          ),
        ),
      );
      final container = await readyToLogin();

      await doLogin(container);

      verify(
        () => repository.login(
          username: 'vgonzalez12345678',
          password: 'x',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
      expect(captcha.refreshCount, 0);
    });

    test('con el aviso, cualquier otro error renueva el captcha', () async {
      stubCaptchaOk();
      stubLogin(
        const Error(
          UnauthorizedFailure(
            code: 'USER_INCORRECT_PASSWORD',
            captchaRequired: true,
          ),
        ),
      );
      final container = await readyToLogin();

      await doLogin(container);

      expect(captcha.refreshCount, 1);
    });
  });

  group('AuthNotifier.login: bloqueo temporal (423, 2026-11-25)', () {
    const lockedFailure = RateLimitedFailure(
      message: SignInLockoutCodes.message,
      code: SignInLockoutCodes.locked,
      retryAfter: Duration(minutes: 4),
    );

    test('un 423 bloquea al usuario escrito con su retryAfter', () async {
      stubCaptchaOk();
      stubLogin(const Error(lockedFailure));
      final container = await readyToLogin();

      await doLogin(container, username: 'exicol');

      final lock = container.read(signInLockoutProvider);
      expect(lock?.username, 'exicol');
      expect(
        lock!.remaining(DateTime.now()).inSeconds,
        inInclusiveRange(238, 240),
      );
      expect(
        failureOf(container.read(authProvider).error!),
        isA<RateLimitedFailure>(),
      );
    });

    test('un 429 sin USER_ACCOUNT_LOCKED no bloquea', () async {
      stubCaptchaOk();
      stubLogin(
        const Error(
          RateLimitedFailure(
            code: 'TOO_MANY_ATTEMPTS',
            retryAfter: Duration(minutes: 1),
          ),
        ),
      );
      final container = await readyToLogin();

      await doLogin(container, username: 'exicol');

      expect(container.read(signInLockoutProvider), isNull);
    });

    test('un login exitoso limpia el bloqueo', () async {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
      final container = await readyToLogin();
      container
          .read(signInLockoutProvider.notifier)
          .lock('exicol', const Duration(minutes: 5));

      await doLogin(container, username: 'exicol');

      expect(container.read(signInLockoutProvider), isNull);
    });

    test('al vencer el bloqueo se pide otro captcha', () async {
      // El desafio pedido tras el 423 vive lo mismo que el bloqueo: al
      // vencer ya no sirve.
      stubCaptchaOk();
      stubLogin(
        const Error(
          RateLimitedFailure(
            code: SignInLockoutCodes.locked,
            retryAfter: Duration(milliseconds: 50),
          ),
        ),
      );
      final container = await readyToLogin();

      await doLogin(container, username: 'exicol');
      expect(captcha.refreshCount, 1);

      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(container.read(signInLockoutProvider), isNull);
      expect(captcha.refreshCount, 2);
    });

    test(
      'un ingreso exitoso que limpia el bloqueo no pide otro captcha',
      () async {
        stubCaptchaOk();
        stubLogin(const Success(_tokens));
        stubProfile(const Success(_user));
        final container = await readyToLogin();
        container
            .read(signInLockoutProvider.notifier)
            .lock('exicol', const Duration(minutes: 5));

        await doLogin(container, username: 'exicol');

        // Solo el de despues de `signin`.
        expect(captcha.refreshCount, 1);
      },
    );

    test('tras el 423 se pide otro captcha', () async {
      stubCaptchaOk();
      stubLogin(const Error(lockedFailure));
      final container = await readyToLogin();

      await doLogin(container, username: 'exicol');

      expect(captcha.refreshCount, 1);
    });
  });

  group('AuthNotifier.adoptSession', () {
    test('consulta /me y abre la sesion recibida del cierre', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer();
      await _settle(container);

      final failure = await container
          .read(authProvider.notifier)
          .adoptSession(_tokens);

      expect(failure, isNull);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-1',
      );
      verify(() => repository.userFor(_tokens)).called(1);
    });

    test('por defecto olvida el usuario recordado', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer();
      await _settle(container);
      await container
          .read(appPreferencesProvider)
          .saveRememberedUsername('V123456789');

      await container.read(authProvider.notifier).adoptSession(_tokens);

      expect(container.read(appPreferencesProvider).rememberedUsername, isNull);
    });

    test('con keepRemembered conserva el usuario', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer();
      await _settle(container);
      await container
          .read(appPreferencesProvider)
          .saveRememberedUsername('V123456789');

      await container
          .read(authProvider.notifier)
          .adoptSession(_tokens, keepRemembered: true);

      expect(
        container.read(appPreferencesProvider).rememberedUsername,
        'V123456789',
      );
    });

    test('si /me falla devuelve el Failure sin guardar la sesion', () async {
      stubProfile(const Error(NetworkFailure()));
      final container = await makeContainer();
      await _settle(container);

      final failure = await container
          .read(authProvider.notifier)
          .adoptSession(_tokens);

      expect(failure, isA<NetworkFailure>());
      expect(await container.read(tokenStoreProvider).read(), isNull);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
    });
  });

  group('AuthNotifier.login', () {
    test('exito: persiste el token y expone el usuario', () async {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
      final container = await readyToLogin();

      await doLogin(container);

      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-1',
      );
    });

    test('pide el perfil antes de persistir el token', () async {
      // El router tiene que conocer el requisito de onboarding cuando la
      // sesion se abre, y si `/me` falla no tiene que quedar nada guardado.
      // Por eso el perfil se pide con el token nuevo en el header (`userFor`)
      // y recien despues se guarda.
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      String? tokenAlPedirPerfil = 'sin pedir';
      final container = await readyToLogin();
      when(() => repository.userFor(_tokens)).thenAnswer((_) async {
        tokenAlPedirPerfil = await container
            .read(tokenStoreProvider)
            .readAccessToken();
        return const Success(_user);
      });

      await doLogin(container);

      expect(tokenAlPedirPerfil, isNull);
      verifyNever(() => repository.currentUser());
    });

    test('si el perfil falla no se guarda nada', () async {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Error(NetworkFailure()));
      final container = await readyToLogin();

      await doLogin(container, rememberUser: true);

      expect(container.read(authProvider).error, isA<NetworkFailure>());
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        isNull,
      );
      expect(
        revoked,
        [_tokens.accessToken],
        reason:
            'signin ya abrio la sesion en el servidor: sin cerrarla, el '
            'reintento avisaria de una sesion abierta que nadie usa',
      );
    });

    test('credenciales invalidas: queda en error con el Failure', () async {
      stubCaptchaOk();
      stubLogin(
        const Error(
          UnauthorizedFailure(message: 'Credenciales incorrectas.'),
        ),
      );
      final container = await readyToLogin();

      await doLogin(container, password: 'mala');

      final state = container.read(authProvider);
      expect(state.hasError, isTrue);
      expect(state.error, isA<UnauthorizedFailure>());
      expect(failureOf(state.error!).message, 'Credenciales incorrectas.');
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
        reason: 'un login fallido no debe abrir sesion',
      );
    });

    test('pasa por loading antes de resolver', () async {
      stubCaptchaOk();
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return const Success(_tokens);
      });
      stubProfile(const Success(_user));
      final container = await readyToLogin();

      final states = <bool>[];
      container.listen(authProvider, (_, next) => states.add(next.isLoading));

      final future = doLogin(container);

      // Antes del loading va la consulta del entorno, que es asincrona: el
      // loading llega en cuanto termina, antes del signin lento. Que el
      // boton quede apagado desde el toque lo cuida `LoginScreen` (ver
      // «el boton queda apagado y cargando desde el toque» en su test).
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(container.read(authProvider).isLoading, isTrue);
      await future;
      expect(container.read(authProvider).isLoading, isFalse);
      expect(states.first, isTrue, reason: 'el primer cambio es a loading');
    });
  });

  group('AuthNotifier.login: sesion abierta en la app', () {
    /// Respuesta de la hoja, y cuantas veces se abrio.
    var answer = true;
    var asked = 0;
    Future<bool> confirm() async {
      asked++;
      return answer;
    }

    setUp(() {
      answer = true;
      asked = 0;
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
    });

    void stubActive(Result<bool> result) => when(
      () => repository.hasActiveSession(any()),
    ).thenAnswer((_) async => result);

    void verifyNoSignin() => verifyNever(
      () => repository.login(
        username: any(named: 'username'),
        password: any(named: 'password'),
        captchaToken: any(named: 'captchaToken'),
      ),
    );

    test('sin sesion abierta entra sin preguntar', () async {
      stubActive(const Success(false));
      final container = await readyToLogin();

      await doLogin(container, confirmReplace: confirm);

      expect(asked, 0);
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
    });

    test('consulta despues del captcha y antes de signin, con el usuario '
        'tal cual', () async {
      stubActive(const Success(true));
      final container = await readyToLogin();

      await doLogin(
        container,
        username: 'MSalas1985',
        confirmReplace: confirm,
      );

      verifyInOrder([
        () =>
            captchaRepository.verifyCaptcha(token: 'captcha-1', code: 'GYQ8JZ'),
        () => repository.hasActiveSession('MSalas1985'),
        () => repository.login(
          username: 'MSalas1985',
          password: 'x',
          captchaToken: 'captcha-1',
        ),
      ]);
    });

    test('con sesion abierta pregunta, y «Continuar» entra con el mismo '
        'captcha', () async {
      stubActive(const Success(true));
      final container = await readyToLogin();

      await doLogin(container, confirmReplace: confirm);

      expect(asked, 1);
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
      expect(captcha.refreshCount, 1, reason: 'solo el que sigue a signin');
    });

    test(
      '«Cancelar» no manda signin, no deja error y cambia el captcha',
      () async {
        stubActive(const Success(true));
        answer = false;
        final container = await readyToLogin();

        await doLogin(container, confirmReplace: confirm);

        verifyNoSignin();
        final state = container.read(authProvider);
        expect(state.hasError, isFalse);
        expect(state.isLoading, isFalse);
        expect(state.value, const AuthState.unauthenticated());
        expect(
          container.read(sessionControllerProvider).status,
          SessionStatus.unauthenticated,
        );
        expect(captcha.refreshCount, 1);
      },
    );

    test('mientras la hoja esta abierta el estado es loading', () async {
      stubActive(const Success(true));
      final container = await readyToLogin();
      bool? loadingWhileAsking;

      await doLogin(
        container,
        confirmReplace: () async {
          loadingWhileAsking = container.read(authProvider).isLoading;
          return false;
        },
      );

      expect(loadingWhileAsking, isTrue);
    });

    test('«Cancelar» encima de otra sesion vuelve a ella', () async {
      // Quien opera la empresa inicia sesion con su usuario encima de la
      // sesion de la empresa: cancelar no puede dejarla sin usuario.
      stubActive(const Success(true));
      answer = false;
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);
      await container.read(captchaProvider.future);

      await doLogin(container, confirmReplace: confirm);

      verifyNoSignin();
      final state = container.read(authProvider);
      expect(state.hasError, isFalse);
      expect(state.value, const AuthState.authenticated(_user));
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-1',
      );
    });

    test('si la consulta falla entra sin preguntar', () async {
      stubActive(
        const Error(
          ServerFailure(
            message: 'No se pudo verificar la sesión.',
            statusCode: 503,
            code: 'SESSION_STORE_UNAVAILABLE',
          ),
        ),
      );
      final container = await readyToLogin();

      await doLogin(container, confirmReplace: confirm);

      expect(asked, 0);
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
    });

    test('un codigo de captcha mal escrito no consulta ni pregunta', () async {
      when(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(false));
      stubActive(const Success(true));
      final container = await readyToLogin();

      await doLogin(container, confirmReplace: confirm);

      expect(asked, 0);
      verifyNever(() => repository.hasActiveSession(any()));
    });

    test('devuelve si este intento abrio la sesion', () async {
      // El router avanza con esto. Con «Cancelar» encima de otra sesion el
      // estado queda autenticado y sin error: mirarlo haria avanzar sin que
      // nadie haya entrado.
      stubActive(const Success(true));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);
      await container.read(captchaProvider.future);

      answer = false;
      expect(await doLogin(container, confirmReplace: confirm), isFalse);
      expect(container.read(authProvider).value, isA<AuthAuthenticated>());

      answer = true;
      expect(await doLogin(container, confirmReplace: confirm), isTrue);
    });

    test('un login rechazado devuelve false', () async {
      stubActive(const Success(false));
      final container = await readyToLogin();

      stubLogin(const Error(UnauthorizedFailure()));
      expect(await doLogin(container, confirmReplace: confirm), isFalse);

      stubLogin(const Success(_tokens));
      expect(
        await doLogin(
          container,
          confirmReplace: confirm,
          gate: (_, _) => const ValidationFailure(message: 'No'),
        ),
        isFalse,
      );
    });

    test('sin confirmReplace no se consulta', () async {
      final container = await readyToLogin();

      await doLogin(container);

      verifyNever(() => repository.hasActiveSession(any()));
    });
  });

  group('AuthNotifier.dismissError', () {
    test('limpia el error del intento anterior', () async {
      stubCaptchaOk();
      stubLogin(const Error(UnauthorizedFailure()));
      final container = await readyToLogin();
      await doLogin(container);
      expect(container.read(authProvider).hasError, isTrue);

      container.read(authProvider.notifier).dismissError();

      expect(
        container.read(authProvider).value,
        const AuthState.unauthenticated(),
      );
    });

    test('no hace nada si no hay error', () async {
      final container = await readyToLogin();
      final antes = container.read(authProvider);

      container.read(authProvider.notifier).dismissError();

      expect(identical(container.read(authProvider), antes), isTrue);
    });

    test('con sesion abierta no borra el error del perfil', () async {
      // Ahi el error viene de `build()` —falta el perfil, no las credenciales—
      // y borrarlo dejaria a la pantalla afirmando una sesion a medio cargar.
      stubProfile(const Error(NetworkFailure()));
      final container = await makeContainer(withSession: true);
      container.listen(authProvider, (_, _) {});
      await _settle(container);
      expect(container.read(authProvider).hasError, isTrue);

      container.read(authProvider.notifier).dismissError();

      expect(container.read(authProvider).hasError, isTrue);
    });
  });

  group('AuthNotifier: recordar usuario', () {
    setUp(() {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
    });

    test('rememberUser guarda solo el usuario', () async {
      final container = await readyToLogin();

      await doLogin(container, rememberUser: true);

      expect(
        container.read(appPreferencesProvider).rememberedUsername,
        'vgonzalez12345678',
      );
    });

    test('desmarcarlo olvida el usuario y no toca la biometria', () async {
      // La biometria se apaga en Perfil o por D3, no con esta casilla.
      final container = await readyToLogin();
      await doLogin(container, rememberUser: true);

      await doLogin(container);

      expect(
        container.read(appPreferencesProvider).rememberedUsername,
        isNull,
      );
      verifyNever(signin.forgetLocal);
    });
  });

  group('AuthNotifier: la biometria es de quien entra (D3)', () {
    setUp(() {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
    });

    test(
      'el login general reclama el telefono para el usuario de /me',
      () async {
        final container = await readyToLogin();

        await doLogin(container, claimsDevice: true);

        verify(() => signin.keepOnlyFor(_user.username)).called(1);
      },
    );

    test('el login de empresa no toca la biometria de la persona', () async {
      final container = await readyToLogin();

      await doLogin(container);

      verifyNever(() => signin.keepOnlyFor(any()));
    });

    test('un login que no abrio sesion no reclama nada', () async {
      stubProfile(const Error(NetworkFailure()));
      final container = await readyToLogin();

      await doLogin(container, claimsDevice: true);

      verifyNever(() => signin.keepOnlyFor(any()));
    });
  });

  group('AuthNotifier: aviso automatico de biometria', () {
    test('un arranque con sesion lo da por usado: el login que sigue a '
        '«Cerrar sesion» no lo lanza', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer(withSession: true);

      await container.read(authProvider.future);

      expect(container.read(biometricAutoPromptProvider), isTrue);
    });

    test('un arranque sin sesion lo deja para el login', () async {
      final container = await makeContainer();

      await container.read(authProvider.future);

      expect(container.read(biometricAutoPromptProvider), isFalse);
    });
  });

  group('AuthNotifier: ingreso con biometria', () {
    const record = BiometricDeviceRecord(
      credentialId: 'cred-1',
      username: 'v1111111111',
    );

    void stubUnlock(BiometricUnlockOutcome outcome) =>
        when(signin.unlock).thenAnswer((_) async => outcome);

    test('sin registro o sin sensor no se ofrece', () async {
      final container = await readyToLogin();

      expect(
        await container.read(authProvider.notifier).biometricUsername(),
        isNull,
      );
    });

    test('con registro y sensor ofrece el usuario del registro', () async {
      when(signin.canUnlock).thenAnswer((_) async => true);
      when(signin.record).thenAnswer((_) async => record);
      final container = await readyToLogin();

      expect(
        await container.read(authProvider.notifier).biometricUsername(),
        'v1111111111',
      );
    });

    test('abre la sesion con el token del reto firmado', () async {
      when(signin.record).thenAnswer((_) async => record);
      stubUnlock(
        const BiometricUnlocked(
          tokens: AuthTokens(accessToken: 'jwt-bio'),
          username: 'v1111111111',
        ),
      );
      stubProfile(const Success(_user));
      final container = await readyToLogin();

      final opened = await container
          .read(authProvider.notifier)
          .loginWithBiometrics();

      expect(opened, isTrue);
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_user),
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-bio',
      );
      verify(
        () => repository.userFor(const AuthTokens(accessToken: 'jwt-bio')),
      ).called(1);
    });

    test(
      'si /me falla cierra en el servidor la sesion recien abierta',
      () async {
        when(signin.record).thenAnswer((_) async => record);
        stubUnlock(
          const BiometricUnlocked(
            tokens: AuthTokens(accessToken: 'jwt-bio'),
            username: 'v1111111111',
          ),
        );
        stubProfile(const Error(NetworkFailure()));
        final container = await readyToLogin();

        final opened = await container
            .read(authProvider.notifier)
            .loginWithBiometrics();

        expect(opened, isFalse);
        expect(revoked, ['jwt-bio']);
        expect(
          container.read(sessionControllerProvider).status,
          SessionStatus.unauthenticated,
        );
      },
    );

    test('cancelar el aviso no deja error', () async {
      when(signin.record).thenAnswer((_) async => record);
      stubUnlock(const BiometricUnlockCancelled());
      final container = await readyToLogin();

      final opened = await container
          .read(authProvider.notifier)
          .loginWithBiometrics();

      expect(opened, isFalse);
      expect(container.read(authProvider).hasError, isFalse);
      expect(
        container.read(authProvider).value,
        const AuthState.unauthenticated(),
      );
    });

    test(
      'una llave revocada queda como UnauthorizedFailure con su mensaje',
      () async {
        when(signin.record).thenAnswer((_) async => record);
        stubUnlock(
          const BiometricUnlockRevoked(BiometricSignin.changedMessage),
        );
        final container = await readyToLogin();

        await container.read(authProvider.notifier).loginWithBiometrics();

        final failure = failureOf(container.read(authProvider).error!);
        expect(failure, isA<UnauthorizedFailure>());
        expect(failure.message, BiometricSignin.changedMessage);
      },
    );

    test('otro fallo queda como error con ese Failure', () async {
      when(signin.record).thenAnswer((_) async => record);
      stubUnlock(const BiometricUnlockFailed(NetworkFailure()));
      final container = await readyToLogin();

      await container.read(authProvider.notifier).loginWithBiometrics();

      expect(
        failureOf(container.read(authProvider).error!),
        isA<NetworkFailure>(),
      );
    });

    test('con sesion abierta pregunta con el usuario del registro y, si no '
        'confirma, no pide la biometria', () async {
      when(signin.record).thenAnswer((_) async => record);
      when(
        () => repository.hasActiveSession('v1111111111'),
      ).thenAnswer((_) async => const Success(true));
      final container = await readyToLogin();

      final opened = await container
          .read(authProvider.notifier)
          .loginWithBiometrics(confirmReplace: () async => false);

      expect(opened, isFalse);
      verifyNever(signin.unlock);
      expect(container.read(authProvider).hasError, isFalse);
    });

    test('sin registro no hace nada', () async {
      final container = await readyToLogin();

      final opened = await container
          .read(authProvider.notifier)
          .loginWithBiometrics();

      expect(opened, isFalse);
      verifyNever(signin.unlock);
    });
  });

  group('AuthNotifier.logout', () {
    test('borra el token y vuelve a unauthenticated', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).logout();

      expect(
        container.read(authProvider).value,
        const AuthState.unauthenticated(),
      );
      expect(await container.read(tokenStoreProvider).read(), isNull);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
    });

    test('cierra la sesion en el servidor y conserva la biometria', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).logout();

      expect(revoked, [_tokens.accessToken]);
      verifyNever(signin.forgetLocal);
    });

    test('descarta la clave retenida para la biometria', () async {
      stubProfile(const Success(_user));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);
      container.read(pendingBiometricPasswordProvider).hold('Clave1*');

      await container.read(authProvider.notifier).logout();

      expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
    });
  });

  group('AuthNotifier: switch de identidad', () {
    final person = MeResponseDto.fromJson(linkedMeJson).toEntity();
    final company = MeResponseDto.fromJson(switchedMeJson).toEntity();
    const companyTokens = AuthTokens(accessToken: 'jwt-empresa');
    const personTokens = AuthTokens(accessToken: 'jwt-persona');

    test('switch exitoso: token, snapshot y usuario nuevo', () async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(person));
      when(
        () => repository.switchTo(any()),
      ).thenAnswer((_) async => const Success(companyTokens));
      when(
        () => repository.userFor(companyTokens),
      ).thenAnswer((_) async => Success(company));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      final result = await container
          .read(authProvider.notifier)
          .switchTo('J401084400');

      expect(result.isSuccess, isTrue);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-empresa',
      );
      final origin = await container.read(sessionOriginStoreProvider).read();
      expect(origin?.username, 'pnatural');
      expect(origin?.displayName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(origin?.isLegalEntity, isFalse);
      final state = container.read(authProvider).value! as AuthAuthenticated;
      expect(state.user.links.origin?.displayName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(state.user.taxpayer?.rif, 'J401084400');
    });

    test('la empresa activada al final del camino A entra directo', () async {
      // Su token dice que el onboarding esta pendiente, pero la sesion es de
      // switch: la persona ya se identifico. No hace falta marca local.
      final pending = MeResponseDto.fromJson({
        ...switchedMeJson,
        'personalidad': '3',
        'onboarding': false,
      }).toEntity();
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(person));
      when(
        () => repository.switchTo(any()),
      ).thenAnswer((_) async => const Success(companyTokens));
      when(
        () => repository.userFor(companyTokens),
      ).thenAnswer((_) async => Success(pending));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).switchTo('J401084400');

      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.none,
      );
    });

    test(
      'el usuario nuevo ya esta publicado cuando la sesion notifica',
      () async {
        // Quien se reconstruye con la notificacion tiene que ver token e
        // identidad del mismo lado; si no, pediria datos de la empresa
        // creyendo que sigue siendo la persona.
        when(
          () => repository.currentUser(),
        ).thenAnswer((_) async => Success(person));
        when(
          () => repository.switchTo(any()),
        ).thenAnswer((_) async => const Success(companyTokens));
        when(
          () => repository.userFor(companyTokens),
        ).thenAnswer((_) async => Success(company));
        final container = await makeContainer(withSession: true);
        await container.read(authProvider.future);
        String? seenRif;
        container.read(sessionControllerProvider).addListener(() {
          final state = container.read(authProvider).value;
          if (state is AuthAuthenticated) seenRif = state.user.taxpayer?.rif;
        });

        await container.read(authProvider.notifier).switchTo('J401084400');

        expect(seenRif, 'J401084400');
      },
    );

    test('un 403 no toca nada', () async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(person));
      when(() => repository.switchTo(any())).thenAnswer(
        (_) async => const Error(UnauthorizedFailure(message: 'no asociada')),
      );
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      final result = await container
          .read(authProvider.notifier)
          .switchTo('J401084400');

      expect(result.isSuccess, isFalse);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-1',
      );
      expect(await container.read(sessionOriginStoreProvider).read(), isNull);
    });

    test('si /me con el token nuevo falla, no se guarda el token', () async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(person));
      when(
        () => repository.switchTo(any()),
      ).thenAnswer((_) async => const Success(companyTokens));
      when(
        () => repository.userFor(companyTokens),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      final result = await container
          .read(authProvider.notifier)
          .switchTo('J401084400');

      expect(result.isSuccess, isFalse);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-1',
      );
      expect(await container.read(sessionOriginStoreProvider).read(), isNull);
    });

    test('back borra el snapshot y publica al usuario de origen', () async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(company));
      when(
        () => repository.back(),
      ).thenAnswer((_) async => const Success(personTokens));
      when(
        () => repository.userFor(personTokens),
      ).thenAnswer((_) async => Success(person));
      final container = await makeContainer(withSession: true);
      await container
          .read(sessionOriginStoreProvider)
          .save(const SessionOrigin(username: 'pnatural', displayName: 'JOSÉ'));
      await container.read(authProvider.future);

      final result = await container.read(authProvider.notifier).back();

      expect(result.isSuccess, isTrue);
      expect(await container.read(sessionOriginStoreProvider).read(), isNull);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-persona',
      );
      final state = container.read(authProvider).value! as AuthAuthenticated;
      expect(state.user.links.isSwitched, isFalse);
    });

    test(
      'al reabrir dentro de una empresa, el origen sale del snapshot',
      () async {
        when(
          () => repository.currentUser(),
        ).thenAnswer((_) async => Success(company));
        final container = await makeContainer(withSession: true);
        await container
            .read(sessionOriginStoreProvider)
            .save(
              const SessionOrigin(username: 'pnatural', displayName: 'JOSÉ'),
            );

        final state = await container.read(authProvider.future);

        expect((state as AuthAuthenticated).user.links.origin?.label, 'JOSÉ');
      },
    );

    test('sin snapshot, el rotulo cae en el usuario', () async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(company));
      final container = await makeContainer(withSession: true);

      final state = await container.read(authProvider.future);

      expect(
        (state as AuthAuthenticated).user.links.origin?.label,
        'Mi cuenta (pnatural)',
      );
    });

    test('un token sin origen borra un snapshot viejo', () async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(person));
      final container = await makeContainer(withSession: true);
      await container
          .read(sessionOriginStoreProvider)
          .save(const SessionOrigin(username: 'otro'));

      await container.read(authProvider.future);

      expect(await container.read(sessionOriginStoreProvider).read(), isNull);
    });

    test('sin sesion, switch falla sin llamar al backend', () async {
      final container = await makeContainer();
      await container.read(authProvider.future);

      final result = await container
          .read(authProvider.notifier)
          .switchTo('J401084400');

      expect(result.isSuccess, isFalse);
      verifyNever(() => repository.switchTo(any()));
    });
  });

  group('AuthNotifier: requisito de onboarding', () {
    /// Con [switched], la sesion es la de una empresa a la que se cambio una
    /// persona (`signin-switch`): `/me` trae la cuenta de origen.
    User userWith({
      required bool onboarding,
      bool legal = false,
      bool switched = false,
    }) => MeResponseDto.fromJson({
      'userId': 32436195,
      'username': legal ? 'cooperativa' : 'vriverov',
      'roles': const ['CONTRIBUYENTE'],
      'userRif': legal ? 'J400054435' : 'V178555509',
      'nombreCompleto': legal ? 'COOPERATIVA TECNO' : 'VICTOR RIVERO',
      'personalidad': legal ? '3' : '1',
      'onboarding': onboarding,
      if (switched) ...{'origen': 7, 'origenUsername': 'vperez'},
    }).toEntity();

    Future<SessionController> loginAs(User user) async {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(Success(user));
      final container = await readyToLogin();
      await doLogin(container);
      return container.read(sessionControllerProvider);
    }

    test('persona natural sin verificar: onboarding personal', () async {
      final session = await loginAs(userWith(onboarding: false));

      expect(session.status, SessionStatus.authenticated);
      expect(session.onboarding, OnboardingRequirement.personal);
    });

    test('empresa sin verificar: onboarding de empresa', () async {
      final session = await loginAs(
        userWith(onboarding: false, legal: true),
      );

      expect(session.onboarding, OnboardingRequirement.company);
    });

    test('ya verificado: no hace falta', () async {
      final session = await loginAs(userWith(onboarding: true));

      expect(session.onboarding, OnboardingRequirement.none);
    });

    test('la marca local gana sobre un token que todavia dice false', () async {
      // Quien termino el flujo sigue con un JWT emitido antes de verificarse.
      await AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      ).saveOnboardingCompleted('V178555509');

      final session = await loginAs(userWith(onboarding: false));

      expect(session.onboarding, OnboardingRequirement.none);
    });

    test('empresa activada aca: entrando directo pide la cedula', () async {
      // La marca la dejo el camino A al cambiar a la persona a la empresa.
      // Entrar con el usuario de la empresa no dice quien opera.
      await AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      ).saveOnboardingCompleted('J400054435');

      final session = await loginAs(
        userWith(onboarding: false, legal: true),
      );

      expect(session.onboarding, OnboardingRequirement.company);
    });

    test('la empresa a la que se cambio la persona entra directo', () async {
      // La persona ya se identifico: la sesion de switch no necesita marca.
      final session = await loginAs(
        userWith(onboarding: false, legal: true, switched: true),
      );

      expect(session.onboarding, OnboardingRequirement.none);
    });

    test('una empresa no lee el onboarding de /me', () async {
      // Para una J/G el claim es "la cedula paso SAIME", y una empresa nunca
      // pasa: entrar con su usuario siempre pregunta quien opera.
      final session = await loginAs(userWith(onboarding: true, legal: true));

      expect(session.onboarding, OnboardingRequirement.company);
    });

    test('cuando el backend ya lo confirma, la marca se borra', () async {
      await AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      ).saveOnboardingCompleted('V178555509');

      await loginAs(userWith(onboarding: true));
      // El borrado no se espera: se deja correr el microtask.
      await Future<void>.delayed(Duration.zero);

      final reopened = AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      );
      await reopened.restore();
      expect(reopened.hasCompletedOnboarding('V178555509'), isFalse);
    });

    test('al reabrir la app se fija con el perfil restaurado', () async {
      stubProfile(Success(userWith(onboarding: false)));
      final container = await makeContainer(withSession: true);

      await _settle(container);

      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.personal,
      );
    });

    group('reabrir la app dentro de una empresa', () {
      final company = userWith(onboarding: false, legal: true, switched: true);

      test('no se sabe si esta activada: se comprueba', () async {
        stubProfile(Success(company));
        final container = await makeContainer(withSession: true);

        await _settle(container);

        expect(
          container.read(sessionControllerProvider).onboarding,
          OnboardingRequirement.companyActivation,
        );
      });

      test('el usuario de la empresa sigue yendo a su panel', () async {
        stubProfile(Success(userWith(onboarding: false, legal: true)));
        final container = await makeContainer(withSession: true);

        await _settle(container);

        expect(
          container.read(sessionControllerProvider).onboarding,
          OnboardingRequirement.company,
        );
      });

      for (final (name, before) in [
        ('ya comprobada', OnboardingRequirement.none),
        ('sin comprobar', OnboardingRequirement.companyActivation),
      ]) {
        test('releer /me no cambia una $name', () async {
          stubProfile(Success(company));
          final container = await makeContainer(withSession: true);
          await _settle(container);
          final session = container.read(sessionControllerProvider)
            ..updateOnboarding(before);

          expect(
            await container.read(authProvider.notifier).reloadUser(),
            isTrue,
          );

          expect(session.onboarding, before);
        });
      }
    });

    test('la biometria tambien lo fija', () async {
      stubProfile(Success(userWith(onboarding: false)));
      when(signin.record).thenAnswer(
        (_) async =>
            const BiometricDeviceRecord(credentialId: 'c', username: 'u'),
      );
      when(signin.unlock).thenAnswer(
        (_) async => const BiometricUnlocked(
          tokens: AuthTokens(accessToken: 'jwt-bio'),
          username: 'u',
        ),
      );
      final container = await readyToLogin();

      await container.read(authProvider.notifier).loginWithBiometrics();

      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.personal,
      );
    });

    test('el switch fija el de la empresa', () async {
      // En una sesion de empresa el claim es el del RIF de la empresa.
      const companyTokens = AuthTokens(accessToken: 'jwt-empresa');
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      when(
        () => repository.userFor(_tokens),
      ).thenAnswer((_) async => Success(userWith(onboarding: true)));
      when(
        () => repository.switchTo('J400054435'),
      ).thenAnswer((_) async => const Success(companyTokens));
      when(() => repository.userFor(companyTokens)).thenAnswer(
        (_) async => Success(userWith(onboarding: false, legal: true)),
      );
      final container = await readyToLogin();
      await doLogin(container);
      final session = container.read(sessionControllerProvider);
      expect(session.onboarding, OnboardingRequirement.none);

      final result = await container
          .read(authProvider.notifier)
          .switchTo('J400054435');

      expect(result, isA<Success<void>>());
      expect(session.onboarding, OnboardingRequirement.company);
    });
  });

  group('AuthNotifier.login: gate', () {
    // Lo usa el acceso empresarial del onboarding, que no acepta a una persona
    // natural con su propio onboarding pendiente.
    const rejection = ValidationFailure(message: 'Cuenta de otro camino.');

    setUp(() {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_pendingPerson));
    });

    test('recibe la cuenta que entro y su requisito', () async {
      final container = await readyToLogin();
      final seen = <(User, OnboardingRequirement)>[];

      await doLogin(
        container,
        gate: (user, onboarding) {
          seen.add((user, onboarding));
          return null;
        },
      );

      expect(seen, [(_pendingPerson, OnboardingRequirement.personal)]);
    });

    test('si rechaza, la sesion no se abre y no se guarda nada', () async {
      final container = await readyToLogin();

      await doLogin(
        container,
        rememberUser: true,
        gate: (_, _) => rejection,
      );

      final state = container.read(authProvider);
      expect(state.hasError, isTrue);
      expect(failureOf(state.error!).message, rejection.message);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        isNull,
      );
      expect(
        container.read(appPreferencesProvider).rememberedUsername,
        isNull,
        reason: 'una cuenta rechazada no se recuerda',
      );
      verifyNever(() => signin.keepOnlyFor(any()));
      expect(
        revoked,
        [_tokens.accessToken],
        reason: 'y la sesion que abrio signin se cierra en el servidor',
      );
    });

    test('si acepta, el login sigue como siempre', () async {
      final container = await readyToLogin();

      await doLogin(container, gate: (_, _) => null);

      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
      expect(
        container.read(sessionControllerProvider).onboarding,
        OnboardingRequirement.personal,
      );
    });
  });

  group('AuthNotifier.login: con otra sesion abierta', () {
    // El camino A del onboarding de empresa: la empresa ya entro con su
    // cuenta y ahora la persona que la opera inicia sesion con la suya.
    final company = User(
      id: 4,
      username: 'jpendiente',
      roles: const [UserRole.contribuyente],
      taxpayer: TaxpayerIdentity.tryParse(
        rif: 'J000000022',
        displayName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
        personhoodCode: '3',
      ),
      hasCompletedOnboarding: false,
    );
    const rejection = ValidationFailure(message: 'No es tu cuenta.');
    const personTokens = AuthTokens(accessToken: 'jwt-persona');

    /// Sesion de la empresa abierta, con su usuario recordado.
    Future<ProviderContainer> companySession() async {
      when(
        () => repository.currentUser(),
      ).thenAnswer((_) async => Success(company));
      when(
        () => repository.userFor(any()),
      ).thenAnswer((_) async => const Success(_pendingPerson));
      stubCaptchaOk();
      stubLogin(const Success(personTokens));

      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);
      await container.read(captchaProvider.future);
      await container
          .read(appPreferencesProvider)
          .saveRememberedUsername('jpendiente');
      return container;
    }

    test('un login rechazado no toca la sesion abierta', () async {
      final container = await companySession();

      await doLogin(container, rememberUser: true, gate: (_, _) => rejection);

      final session = container.read(sessionControllerProvider);
      expect(session.status, SessionStatus.authenticated);
      expect(session.onboarding, OnboardingRequirement.company);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        _tokens.accessToken,
      );
      expect(
        container.read(appPreferencesProvider).rememberedUsername,
        'jpendiente',
      );
      expect(
        revoked,
        [personTokens.accessToken],
        reason: 'se cierra la sesion de la persona, no la de la empresa',
      );
    });

    test('el error del login rechazado se puede descartar', () async {
      // Sin esto, el error queda pintado para siempre: `dismissError` no
      // borraba nada con sesion abierta, y con `forceErrorText` el
      // formulario no vuelve a enviar.
      final container = await companySession();
      await doLogin(container, gate: (_, _) => rejection);
      expect(container.read(authProvider).hasError, isTrue);

      container.read(authProvider.notifier).dismissError();

      final state = container.read(authProvider);
      expect(state.hasError, isFalse);
      expect(state.value, AuthState.authenticated(company));
    });

    test('un login aceptado reemplaza la sesion abierta', () async {
      final container = await companySession();

      await doLogin(container, gate: (_, _) => null);

      final session = container.read(sessionControllerProvider);
      expect(session.status, SessionStatus.authenticated);
      expect(session.onboarding, OnboardingRequirement.personal);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        personTokens.accessToken,
      );
      expect(
        container.read(authProvider).value,
        const AuthState.authenticated(_pendingPerson),
      );
    });

    test(
      'un login aceptado cierra en el servidor la sesion de la empresa',
      () async {
        // Si quedara abierta, seguiria sirviendo hasta vencer y el proximo
        // ingreso de la empresa avisaria de una sesion abierta.
        final container = await companySession();

        await doLogin(container, gate: (_, _) => null);
        await pumpEventQueue();

        expect(revoked, [_tokens.accessToken]);
      },
    );
  });

  group('AuthNotifier: oferta de accesos rapidos tras clave', () {
    test(
      'el login con clave marca el usuario y limpia biometria cambiada',
      () async {
        stubCaptchaOk();
        stubLogin(const Success(_tokens));
        stubProfile(const Success(_user));
        final container = await readyToLogin();
        final store = container.read(phoneLinkStoreProvider);
        await store.setDisabledByBiometricChange(_user.username);

        final ok = await doLogin(
          container,
          username: _user.username,
          claimsDevice: true,
        );

        expect(ok, isTrue);
        expect(
          container.read(passwordLoginMarkerProvider.notifier).take(),
          _user.username,
        );
        // Consumirlo una vez lo borra.
        expect(
          container.read(passwordLoginMarkerProvider.notifier).take(),
          isNull,
        );
        expect(await store.disabledByBiometricChange(), isNull);
        expect(
          container.read(pendingBiometricPasswordProvider).take(),
          isNotNull,
        );
      },
    );

    test(
      'login sin claimsDevice (operador/onboarding) no marca oferta',
      () async {
        stubCaptchaOk();
        stubLogin(const Success(_tokens));
        stubProfile(const Success(_user));
        final container = await readyToLogin();

        final ok = await doLogin(container, username: _user.username);

        expect(ok, isTrue);
        expect(
          container.read(passwordLoginMarkerProvider.notifier).take(),
          isNull,
        );
      },
    );

    test('entrar con biometria no marca la oferta', () async {
      stubProfile(const Success(_user));
      when(signin.record).thenAnswer(
        (_) async =>
            const BiometricDeviceRecord(credentialId: 'c', username: 'u'),
      );
      when(signin.unlock).thenAnswer(
        (_) async => const BiometricUnlocked(
          tokens: AuthTokens(accessToken: 'jwt-bio'),
          username: 'u',
        ),
      );
      final container = await readyToLogin();

      final ok = await container
          .read(authProvider.notifier)
          .loginWithBiometrics();

      expect(ok, isTrue);
      expect(
        container.read(passwordLoginMarkerProvider.notifier).take(),
        isNull,
      );
    });

    test('un login rechazado por el gate no marca la oferta', () async {
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_pendingPerson));
      final container = await readyToLogin();

      final ok = await doLogin(
        container,
        gate: (_, _) => const ValidationFailure(message: 'Rechazado.'),
      );

      expect(ok, isFalse);
      expect(
        container.read(passwordLoginMarkerProvider.notifier).take(),
        isNull,
      );
    });
  });

  group('AuthNotifier: entorno comprometido (SEG-APP-003-01)', () {
    const record = BiometricDeviceRecord(
      credentialId: 'cred-1',
      username: 'v1111111111',
    );

    var asked = 0;
    Future<bool> confirm() async {
      asked++;
      return true;
    }

    setUp(() {
      asked = 0;
      stubCaptchaOk();
      stubLogin(const Success(_tokens));
      stubProfile(const Success(_user));
      when(
        () => repository.hasActiveSession(any()),
      ).thenAnswer((_) async => const Success(false));
    });

    void verifyNoSignin() {
      verifyNever(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      );
      verifyNever(
        () => captchaRepository.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      );
      verifyNever(() => repository.hasActiveSession(any()));
    }

    test('login con hooking no verifica el captcha, no pregunta por la '
        'sesion y no llama a signin', () async {
      final container = await readyToLogin();
      runtime.signals = {EnvironmentSignal.hooking};

      final opened = await doLogin(container, confirmReplace: confirm);

      expect(opened, isFalse);
      verifyNoSignin();
      expect(asked, 0);
      expect(prompter.blocked, [
        const EnvironmentBlocked(EnvironmentSignal.hooking),
      ]);
      expect(container.read(authProvider).isLoading, isFalse);
    });

    test('login con root y «Cancelar» no sigue', () async {
      final container = await readyToLogin();
      runtime.signals = {EnvironmentSignal.root};

      final opened = await doLogin(container, confirmReplace: confirm);

      expect(opened, isFalse);
      expect(prompter.rootCalls, 1);
      verifyNoSignin();
    });

    test('login con root aceptado sigue el flujo de siempre', () async {
      final container = await readyToLogin();
      runtime.signals = {EnvironmentSignal.root};
      prompter.rootAnswer = true;

      final opened = await doLogin(container, confirmReplace: confirm);

      expect(opened, isTrue);
      expect(prompter.rootCalls, 1);
      verifyInOrder([
        () =>
            captchaRepository.verifyCaptcha(token: 'captcha-1', code: 'GYQ8JZ'),
        () => repository.hasActiveSession('vgonzalez12345678'),
        () => repository.login(
          username: 'vgonzalez12345678',
          password: 'x',
          captchaToken: 'captcha-1',
        ),
      ]);
    });

    test('loginWithBiometrics con hooking no lee el registro ni pide la '
        'biometria', () async {
      when(signin.record).thenAnswer((_) async => record);
      when(signin.unlock).thenAnswer(
        (_) async => const BiometricUnlocked(
          tokens: AuthTokens(accessToken: 'jwt-bio'),
          username: 'v1111111111',
        ),
      );
      final container = await readyToLogin();
      runtime.signals = {EnvironmentSignal.hooking};

      final opened = await container
          .read(authProvider.notifier)
          .loginWithBiometrics(confirmReplace: confirm);

      expect(opened, isFalse);
      verifyNever(signin.record);
      verifyNever(signin.unlock);
      expect(asked, 0);
      expect(prompter.blocked, hasLength(1));
    });

    test('loginWithBiometrics con entorno limpio entra como siempre', () async {
      when(signin.record).thenAnswer((_) async => record);
      when(signin.unlock).thenAnswer(
        (_) async => const BiometricUnlocked(
          tokens: AuthTokens(accessToken: 'jwt-bio'),
          username: 'v1111111111',
        ),
      );
      final container = await readyToLogin();

      final opened = await container
          .read(authProvider.notifier)
          .loginWithBiometrics();

      expect(opened, isTrue);
      expect(runtime.calls, 1);
      expect(prompter.blocked, isEmpty);
    });
  });
}
