import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/phone_link_store.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/error/situation_blocked.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/environment_notice.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/auth/data/auth_repository_impl.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/auth/presentation/screens/login_screen.dart';
import 'package:seniat/features/auth/presentation/widgets/active_session_sheet.dart';
import 'package:seniat/features/auth/presentation/widgets/unofficial_app_notice.dart';

import '../../../support/app_icon_finder.dart';
import '../../../support/captcha_gate_on.dart';
import '../../../support/fake_runtime_environment.dart';
import '../../../support/in_memory_secure_storage.dart';
import '../../../support/load_app_fonts.dart';
import '../../../support/tiny_png.dart';

/// Sin sesion abierta por defecto: las pantallas de ingreso consultan
/// `session/active` antes de `signin`, y un mock sin respuesta reventaria.
class MockAuthRepository extends Mock implements AuthRepository {
  MockAuthRepository() {
    when(
      () => hasActiveSession(any()),
    ).thenAnswer((_) async => const Success(false));
  }
}

class MockCaptchaRepository extends Mock implements CaptchaRepository {}

/// Biometria falsa: hay sensor registrado y la huella pasa.
class _AvailableBiometrics implements BiometricService {
  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.available;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricConfirmed();
}

class _NotEnrolledBiometrics implements BiometricService {
  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.notEnrolled;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricCancelled();
}

class _MockSignin extends Mock implements BiometricSignin {}

/// Firma de la app fija, para probar la copia no oficial.
class _FixedSignature extends AppSignature {
  _FixedSignature(this._status);

  final AppSignatureStatus _status;

  @override
  AppSignatureStatus build() => _status;
}

const _user = User(
  id: 1,
  username: 'vgonzalez12345678',
  roles: [UserRole.contribuyente],
);
const _tokens = AuthTokens(accessToken: 'jwt-1');

/// Captcha falso con un desafio siempre listo, para que la pantalla no dependa
/// de la red al montarse.
class _FakeCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async => CaptchaChallenge(
    token: 'captcha-1',
    image: kTinyPng,
  );

  @override
  Future<void> refresh() async {}
}

final Finder _usernameField = find.byKey(const Key('login_username_field'));
final Finder _passwordField = find.byKey(const Key('login_password_field'));
final Finder _captchaField = find.byKey(const Key('login_captcha_field'));
final Finder _submitButton = find.byKey(const Key('login_submit_button'));
final Finder _biometricsButton = find.byKey(
  const Key('login_biometrics_button'),
);
final Finder _linkedBiometricLink = find.byKey(
  const Key('linked_biometric_link'),
);
final Finder _rememberCheckbox = find.byKey(
  const Key('login_remember_checkbox'),
);
final Finder _demoCredentials = find.byKey(
  const Key('login_demo_credentials'),
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const AuthTokens(accessToken: 'fallback'));
  });

  late MockAuthRepository repository;
  late MockCaptchaRepository captcha;
  late InMemorySecureStorage storage;
  late _MockSignin signin;
  late FakeRuntimeEnvironment runtime;
  late FakeEnvironmentPrompter prompter;

  setUp(() {
    runtime = FakeRuntimeEnvironment();
    prompter = FakeEnvironmentPrompter();
    signin = _MockSignin();
    when(signin.canUnlock).thenAnswer((_) async => false);
    when(signin.record).thenAnswer((_) async => null);
    when(signin.keyStillValid).thenAnswer((_) async => true);
    when(() => signin.keepOnlyFor(any())).thenAnswer((_) async {});
    repository = MockAuthRepository();
    captcha = MockCaptchaRepository();
    storage = InMemorySecureStorage();

    // El captcha se verifica antes de mandar las credenciales en **todos** los
    // envios: sin este stub, ningun test de esta pantalla llegaria a `login`.
    when(
      () => captcha.verifyCaptcha(
        token: any(named: 'token'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => const Success(true));

    // Tras un login exitoso el notifier pide el perfil, con el token nuevo
    // y antes de guardarlo.
    when(
      () => repository.userFor(any()),
    ).thenAnswer((_) async => const Success(_user));
    when(
      () => repository.currentUser(),
    ).thenAnswer((_) async => const Success(_user));
  });

  /// Completa los tres campos del formulario con datos validos.
  ///
  /// El captcha es obligatorio desde que el backend lo exige: un envio sin el
  /// se queda en la validacion local y nunca llega al repositorio.
  Future<void> fillForm(
    WidgetTester tester, {
    String username = 'msalas1985',
    String password = 'x',
    String captcha = 'GYQ8JZ',
  }) async {
    await tester.enterText(_usernameField, username);
    await tester.enterText(_passwordField, password);
    await tester.enterText(_captchaField, captcha);
  }

  Future<ProviderContainer> pumpLogin(
    WidgetTester tester, {
    bool showDemoHelpers = false,
    BiometricService? biometrics,
    String? rememberedUsername,
    bool autoPromptUsed = false,
    LoginScreen? screen,
    bool withCaptcha = true,
    DateTime Function()? clock,
    String? appVersion = '0.22.0',
    AppSignatureStatus? signature,
    Set<EnvironmentSignal>? environment,
  }) async {
    final container = ProviderContainer(
      overrides: [
        // El entorno en memoria: limpio salvo que el test diga otra cosa.
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        environmentPrompterProvider.overrideWithValue(prompter),
        isProdBuildProvider.overrideWithValue(false),
        if (clock != null) signInClockProvider.overrideWithValue(clock),
        // Siempre sobreescrita: el canal de `package_info_plus` no existe en
        // los tests. Con la version puesta, los tests de layout la incluyen.
        appVersionProvider.overrideWith((ref) async => appVersion),
        // Encendido salvo que el test diga otra cosa: casi todos escriben el
        // codigo. El camino sin aviso tiene su grupo.
        if (withCaptcha) captchaGateProvider.overrideWith(CaptchaGateOn.new),
        secureStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(repository),
        captchaRepositoryProvider.overrideWithValue(captcha),
        demoHelpersEnabledProvider.overrideWithValue(showDemoHelpers),
        captchaProvider.overrideWith(_FakeCaptcha.new),
        if (biometrics != null)
          biometricServiceProvider.overrideWithValue(biometrics),
        biometricSigninProvider.overrideWithValue(signin),
        if (signature != null)
          appSignatureProvider.overrideWith(() => _FixedSignature(signature)),
      ],
    );
    addTearDown(container.dispose);
    // Lo que deja `bootstrap()` antes del primer frame.
    if (environment != null) {
      container.read(environmentCheckProvider.notifier).resolve(environment);
    }
    if (autoPromptUsed) {
      container.read(biometricAutoPromptProvider.notifier).markUsed();
    }

    await container.read(sessionControllerProvider).restore();
    if (rememberedUsername != null) {
      await container
          .read(appPreferencesProvider)
          .saveRememberedUsername(rememberedUsername);
    }
    await container.read(appPreferencesProvider).restore();

    // `captchaProvider` es autoDispose. Al reemplazar el arbol —los tests que
    // montan la pantalla dos veces— Riverpod agenda su destruccion con un
    // timer, y el test termina con un timer pendiente. Manteniendo una
    // suscripcion viva en el container no hay nada que agendar, y el container
    // se libera igual en el tearDown.
    container.listen(captchaProvider, (_, _) {});

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: screen ?? const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return container;
  }

  group('LoginScreen: contenido', () {
    test('usa el encabezado azul de marca, con la luz arriba', () {
      // La luz del prototipo (`#4E5BA3` al 55 %) mezclada sobre `brand950`.
      expect(AppColors.headerGradient.colors, const [
        Color(0xFF323A72),
        AppColors.brand950,
      ]);
      expect(AppColors.headerGradient.stops, const [0, 0.62]);
    });

    testWidgets('muestra la version de la app debajo de la tarjeta', (
      tester,
    ) async {
      await pumpLogin(tester);

      final label = find.byKey(const Key('app_version_label'));
      expect(find.text('Versión 0.22.0'), findsOneWidget);
      // Sin el build: solo el numero de la tienda.
      expect(find.textContaining('33'), findsNothing);
      final card = tester.getRect(find.byKey(const Key('login_submit_button')));
      expect(tester.getRect(label).top, greaterThan(card.bottom));
    });

    testWidgets('sin version leida no se muestra el pie', (tester) async {
      await pumpLogin(tester, appVersion: null);

      expect(find.byKey(const Key('app_version_label')), findsNothing);
      expect(find.textContaining('Versión'), findsNothing);
    });

    testWidgets('el encabezado cubre todo el ancho', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(
        left: 8,
        top: 47,
        right: 8,
        bottom: 34,
      );
      addTearDown(tester.view.reset);

      await pumpLogin(tester);

      final rect = tester.getRect(find.byKey(const Key('login_header')));
      expect(rect.left, 0);
      expect(rect.right, 390);
    });

    testWidgets('"Activa tu cuenta" va sobre el azul, '
        'antes del formulario', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);

      await pumpLogin(tester);

      final motto = tester.getRect(
        find.text('La llave de tu formalización aduanera y tributaria'),
      );
      final account = tester.getRect(
        find.byKey(const Key('login_create_account')),
      );
      final title = tester.getRect(find.text('Inicia sesión'));
      final header = tester.getRect(find.byKey(const Key('login_header')));

      expect(account.top, greaterThan(motto.bottom));
      expect(account.bottom, lessThan(title.top));
      expect(header.bottom, greaterThan(account.bottom));
    });

    testWidgets('muestra los textos del diseño', (tester) async {
      await pumpLogin(tester);

      for (final text in [
        'SeniatApp',
        'La llave de tu formalización aduanera y tributaria',
        'Inicia sesión',
        'Ingresa tu usuario y la clave de tu cuenta',
        'Usuario',
        'Contraseña',
        'Código de verificación',
        'Recordarme',
        '¿Olvidaste tu contraseña?',
        'Iniciar sesión',
        'Recuperar mis datos',
        'Activa tu cuenta',
        'Con tu cédula, en pocos minutos',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // El usuario ya no es el RIF: sin selector de letra.
      expect(find.text('Tu usuario del SENIAT'), findsOneWidget);
      expect(find.text('Tu contraseña'), findsOneWidget);
    });

    testWidgets('desde la bienvenida abre la activacion una sola vez', (
      tester,
    ) async {
      var opened = 0;
      await pumpLogin(
        tester,
        screen: LoginScreen(
          openActivationRequest: Object(),
          onCreateAccount: () async {
            opened++;
            return 'msalas1985';
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(opened, 1);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _usernameField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'msalas1985',
        reason: 'conserva el usuario que devuelve la activacion',
      );
    });

    testWidgets('sin venir de la bienvenida no abre la activacion', (
      tester,
    ) async {
      var opened = 0;
      await pumpLogin(
        tester,
        screen: LoginScreen(
          onCreateAccount: () async {
            opened++;
            return null;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(opened, 0);
    });

    testWidgets('a recovered user fills the field without remembering it', (
      tester,
    ) async {
      final container = await pumpLogin(
        tester,
        screen: LoginScreen(onForgotInfo: () async => 'msalas1985'),
      );
      await tester.enterText(_passwordField, 'vieja');

      await _tap(tester, find.byKey(const Key('login_forgot_info')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _usernameField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'msalas1985',
      );
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _passwordField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        isEmpty,
      );
      expect(
        container.read(appPreferencesProvider).rememberedUsername,
        isNull,
      );
    });

    testWidgets('a recovered portal user is written in the field', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        screen: LoginScreen(onForgotInfo: () async => 'vgonzalez.gestor'),
      );

      await _tap(tester, find.byKey(const Key('login_forgot_info')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _usernameField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'vgonzalez.gestor',
      );
    });

    testWidgets('a recovery that returns a RIF leaves the field as it was', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        screen: LoginScreen(onForgotPassword: () async => 'V123456783'),
      );
      await tester.enterText(_usernameField, 'msalas1985');

      await _tap(tester, find.byKey(const Key('login_forgot_password')));
      await tester.pumpAndSettle();

      expect(find.text('msalas1985'), findsOneWidget);
      expect(find.text('V123456783'), findsNothing);
    });

    testWidgets('closing a recovery without a user keeps the form', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        screen: LoginScreen(onForgotPassword: () async => null),
      );
      await tester.enterText(_usernameField, '555');

      await _tap(tester, find.byKey(const Key('login_forgot_password')));
      await tester.pumpAndSettle();

      expect(find.text('555'), findsOneWidget);
    });

    testWidgets('la imagen del captcha se ve entera', (tester) async {
      await pumpLogin(tester);

      final image = tester.widget<Image>(
        find.byKey(const Key('login_captcha_image')),
      );
      expect(image.fit, BoxFit.contain);
    });

    testWidgets('a 390 px la imagen del captcha toma todo el ancho libre', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpLogin(tester);

      final imageSize = tester.getSize(
        find.byKey(const Key('login_captcha_image_frame')),
      );
      expect(imageSize, const Size(150, 48));
    });

    testWidgets('el banner de demo solo aparece con las ayudas activas', (
      tester,
    ) async {
      await pumpLogin(tester);
      expect(_demoCredentials, findsNothing);

      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpLogin(tester, showDemoHelpers: true);
      expect(_demoCredentials, findsOneWidget);
      // Se busca dentro del banner: el usuario tambien aparece como hint del
      // campo ("Ej. vgonzalez12345678"), y un finder global hallaria los dos.
      // Y con findRichText porque el banner usa Text.rich para el negrita.
      expect(
        find.descendant(
          of: _demoCredentials,
          matching: find.textContaining(
            'msalas1985',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _demoCredentials,
          matching: find.textContaining('Seniat2025*', findRichText: true),
        ),
        findsOneWidget,
      );
    });

    testWidgets('precarga las credenciales cuando el modo demo esta activo', (
      tester,
    ) async {
      await pumpLogin(tester, showDemoHelpers: true);

      final username = tester.widget<EditableText>(
        find.descendant(
          of: _usernameField,
          matching: find.byType(EditableText),
        ),
      );
      final password = tester.widget<EditableText>(
        find.descendant(
          of: _passwordField,
          matching: find.byType(EditableText),
        ),
      );

      expect(username.controller.text, 'msalas1985');
      expect(password.controller.text, 'Seniat2025*');
    });

    testWidgets(
      'la cuenta digital se puede activar con el lector de pantalla',
      (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpLogin(
          tester,
          screen: LoginScreen(onCreateAccount: () async => null),
        );

        final data = tester
            .getSemantics(
              find.bySemanticsLabel('Activa tu cuenta'),
            )
            .getSemanticsData();
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        semantics.dispose();
      },
    );

    testWidgets('"Activa tu cuenta" lleva a activar la cuenta', (
      tester,
    ) async {
      var opened = 0;
      await pumpLogin(
        tester,
        screen: LoginScreen(
          onCreateAccount: () async {
            opened++;
            return null;
          },
        ),
      );

      await _tap(tester, find.byKey(const Key('login_create_account')));

      expect(opened, 1);
    });

    testWidgets('una cuenta reactivada vuelve con su usuario escrito', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        screen: LoginScreen(onCreateAccount: () async => 'msalas1985'),
      );

      await _tap(tester, find.byKey(const Key('login_create_account')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _usernameField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'msalas1985',
      );
    });
  });

  group('LoginScreen: validacion local', () {
    bool submitEnabled(WidgetTester tester) =>
        tester.widget<AppButton>(_submitButton).onPressed != null;

    testWidgets('"Iniciar sesión" queda apagado hasta tener los tres datos', (
      tester,
    ) async {
      await pumpLogin(tester);
      expect(submitEnabled(tester), isFalse);

      await tester.enterText(_usernameField, '123456783');
      await tester.enterText(_passwordField, 'x');
      await tester.pump();
      expect(submitEnabled(tester), isFalse, reason: 'falta el captcha');

      await tester.enterText(_captchaField, 'ABC');
      await tester.pump();
      expect(submitEnabled(tester), isFalse, reason: 'captcha de 3');

      await tester.enterText(_captchaField, 'GYQ8JZ');
      await tester.pump();
      expect(submitEnabled(tester), isTrue);
    });

    testWidgets('un usuario en blanco no habilita el envio', (
      tester,
    ) async {
      await pumpLogin(tester);

      await fillForm(tester, username: '   ');
      await tester.pump();

      expect(submitEnabled(tester), isFalse);
      verifyNever(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      );
    });
  });

  group('LoginScreen: usuario', () {
    testWidgets('el campo acepta el usuario del portal', (tester) async {
      await pumpLogin(tester);

      await tester.enterText(_usernameField, 'vgonzalez12345678');
      await tester.pump();

      expect(find.text('vgonzalez12345678'), findsOneWidget);
    });

    testWidgets('envia el usuario con su caja: el backend lo compara exacto', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester);

      await fillForm(tester, username: 'vGonzalez12345678');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => repository.login(
          username: 'vGonzalez12345678',
          password: 'x',
          captchaToken: any(named: 'captchaToken'),
        ),
      ).called(1);
    });
  });

  group('LoginScreen: captcha por riesgo (2026-11-23)', () {
    Future<void> fillCredentials(WidgetTester tester) async {
      await tester.enterText(_usernameField, 'msalas1985');
      await tester.enterText(_passwordField, 'Seniat2025*');
      await tester.pump();
    }

    bool captchaHasFocus(WidgetTester tester) => tester
        .widget<EditableText>(
          find.descendant(
            of: _captchaField,
            matching: find.byType(EditableText),
          ),
        )
        .focusNode
        .hasFocus;

    void stubLoginFails(Failure failure) {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => Error(failure));
    }

    testWidgets('sin el aviso no hay captcha y bastan usuario y clave', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester, withCaptcha: false);

      expect(_captchaField, findsNothing);
      await fillCredentials(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => repository.login(
          username: 'msalas1985',
          password: 'Seniat2025*',
        ),
      ).called(1);
      verifyNever(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      );
    });

    testWidgets('un rechazo con captchaRequired muestra el captcha con el '
        'foco y deja el error donde estaba', (tester) async {
      stubLoginFails(
        const UnauthorizedFailure(
          message: AuthRepositoryImpl.wrongCredentialsMessage,
          code: 'USER_INCORRECT_PASSWORD',
          captchaRequired: true,
        ),
      );
      await pumpLogin(tester, withCaptcha: false);

      await fillCredentials(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(_captchaField, findsOneWidget);
      expect(captchaHasFocus(tester), isTrue);
      expect(find.text(LoginScreen.wrongCredentials), findsOneWidget);

      // El proximo intento espera el codigo.
      await tester.enterText(_passwordField, 'Seniat2025*');
      await tester.pump();
      expect(
        tester.widget<AppButton>(_submitButton).onPressed,
        isNull,
      );
      await tester.enterText(_captchaField, 'GYQ8JZ');
      await tester.pump();
      expect(
        tester.widget<AppButton>(_submitButton).onPressed,
        isNotNull,
      );
      // El aviso se apaga solo: sin esto queda su timer pendiente.
      await tester.pump(CaptchaGate.window);
    });

    testWidgets('CAPTCHA_REQUIRED pinta su texto bajo el captcha', (
      tester,
    ) async {
      stubLoginFails(
        const ValidationFailure(
          message: RiskCaptcha.requiredMessage,
          fieldErrors: {
            'captcha': [RiskCaptcha.requiredMessage],
          },
          code: RiskCaptcha.requiredCode,
          captchaRequired: true,
        ),
      );
      await pumpLogin(tester, withCaptcha: false);

      await fillCredentials(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('login_captcha_error_message')),
          matching: find.text(RiskCaptcha.requiredMessage),
        ),
        findsOneWidget,
      );
      expect(find.byType(InfoBanner), findsNothing);
      await tester.pump(CaptchaGate.window);
    });
  });

  group('LoginScreen: envio', () {
    testWidgets('con los dos campos llenos llama al repositorio', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: 'msalas1985',
          password: 'Seniat2025*',
          captchaToken: 'captcha-1',
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester);

      await fillForm(tester, password: 'Seniat2025*');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => repository.login(
          username: 'msalas1985',
          password: 'Seniat2025*',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
    });

    testWidgets('recorta espacios del usuario antes de enviarlo', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester);

      await fillForm(tester, username: ' msalas1985 ');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => repository.login(
          username: 'msalas1985',
          password: 'x',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
    });

    testWidgets('con "Recordar usuario" marcado lo propaga', (tester) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      final container = await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _rememberCheckbox);
      await tester.pumpAndSettle();
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        container.read(appPreferencesProvider).rememberedUsername,
        'msalas1985',
      );
    });

    testWidgets('ancla el 401 al campo del usuario, con el texto del diseño', (
      tester,
    ) async {
      // `login?estado=error` del prototipo: el mensaje va bajo el usuario, no
      // en una alerta suelta, y es el del diseno aunque el backend mande otro.
      const message = LoginScreen.wrongCredentials;
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error(UnauthorizedFailure(message: 'otro texto')),
      );
      await pumpLogin(tester);

      await fillForm(tester, password: '12345');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: _usernameField, matching: find.text(message)),
        findsOneWidget,
      );
    });

    testWidgets('ningun fallo del backend se queda mudo', (tester) async {
      // Regresion. La condicion del banner excluia todo `ValidationFailure`
      // dando por hecho que iba anclado a un campo via `fieldErrors`; pero este
      // backend nunca manda errores por campo, asi que **cualquier 400 se veia
      // como un formulario que no reacciona**: ni banner, ni texto bajo el
      // campo, ni nada. Es lo que se reporto desde la app.
      for (final mensaje in const [
        'captcha invalido',
        'You must provide the password.',
        'token expirado, abc-123',
      ]) {
        when(
          () => repository.login(
            username: any(named: 'username'),
            password: any(named: 'password'),
            captchaToken: any(named: 'captchaToken'),
          ),
        ).thenAnswer(
          (_) async => Error<AuthTokens>(ValidationFailure(message: mensaje)),
        );
        await pumpLogin(tester);

        await fillForm(tester);
        await _tap(tester, _submitButton);
        await tester.pumpAndSettle();

        expect(
          find.textContaining(mensaje),
          findsAtLeastNWidgets(1),
          reason: 'el usuario tiene que enterarse de que fallo: $mensaje',
        );
      }
    });

    testWidgets('una situacion bloqueada va a la alerta, no a los campos '
        '(APLICACION-85)', (tester) async {
      // 403 TAXPAYER_SITUATION_BLOCKED: la clave era correcta, pero la
      // situacion del contribuyente no le deja entrar.
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(
          UnauthorizedFailure(
            message: SituationBlocked.message,
            code: SituationBlocked.code,
          ),
        ),
      );
      await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(find.text(SituationBlocked.message), findsOneWidget);
      expect(find.text(LoginScreen.wrongCredentials), findsNothing);
    });

    testWidgets('el error de credenciales va bajo el campo de usuario', (
      tester,
    ) async {
      // El comp lo ancla ahi, con su icono: es el primer campo del formulario y
      // el lugar donde la mirada vuelve a empezar. El repositorio ya tradujo el
      // 404/429 del backend a `UnauthorizedFailure`.
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(
          UnauthorizedFailure(
            message: AuthRepositoryImpl.wrongCredentialsMessage,
          ),
        ),
      );
      await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: _usernameField,
          matching: find.text(LoginScreen.wrongCredentials),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _passwordField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        isEmpty,
        reason: 'la clave rechazada se borra',
      );
      expect(
        findAppIcon(LucideIcons.circleAlert),
        findsOneWidget,
        reason: 'el mensaje lleva su icono, y no se duplica en el banner',
      );
    });

    testWidgets('corregir un campo borra el error y deja reintentar', (
      tester,
    ) async {
      // Regresion del deadlock. `AppTextField` pinta el error del backend con
      // `forceErrorText`, y mientras ese valor no sea nulo Flutter **saltea la
      // validacion y `Form.validate()` devuelve siempre `false`**: el envio
      // cortaba antes de llamar al repositorio, el estado nunca cambiaba y el
      // error nunca se iba. Corregir la clave no servia de nada.
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(
          UnauthorizedFailure(
            message: AuthRepositoryImpl.wrongCredentialsMessage,
          ),
        ),
      );
      await pumpLogin(tester);

      await fillForm(tester, username: '999999999');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();
      expect(
        find.text(LoginScreen.wrongCredentials),
        findsOneWidget,
        reason: 'precondicion: el error se ve',
      );

      await tester.enterText(_usernameField, '123456783');
      await tester.pumpAndSettle();

      expect(
        find.text(LoginScreen.wrongCredentials),
        findsNothing,
        reason: 'al corregir el campo el error se va',
      );

      await tester.enterText(_passwordField, 'x');
      await tester.enterText(_captchaField, 'GYQ8JZ');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).called(2);
    });

    testWidgets('sin conexion: "Reintentar" vuelve con el usuario y reenvia', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(NetworkFailure()),
      );
      await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Sin conexión'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('login_retry_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('msalas1985'),
        findsOneWidget,
        reason: 'el usuario queda',
      );
      await tester.enterText(_passwordField, 'x');
      await tester.enterText(_captchaField, 'GYQ8JZ');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).called(2);
    });

    testWidgets('el atras del sistema en "Sin conexión" vuelve al formulario', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Error<AuthTokens>(NetworkFailure()));
      await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión'), findsOneWidget);

      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(handled, isTrue, reason: 'la app no se cierra');
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.text('msalas1985'), findsOneWidget);
    });

    testWidgets('muchos rechazos no inventan un bloqueo', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(UnauthorizedFailure()),
      );
      await pumpLogin(tester);

      // Solo el 423 del servidor bloquea: contar en el telefono afirmaria un
      // bloqueo que no existe.
      for (var i = 0; i < 6; i++) {
        await fillForm(tester);
        await _tap(tester, _submitButton);
        await tester.pumpAndSettle();
      }

      expect(find.text('Cuenta bloqueada'), findsNothing);
      expect(find.byKey(const Key('sign_in_lock_banner')), findsNothing);
      expect(find.text('Inicia sesión'), findsOneWidget);
    });

    testWidgets('un 429 generico sale en la alerta, no a pantalla completa', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(RateLimitedFailure()),
      );
      await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(
        find.text(
          'Hiciste demasiados intentos. Vuelve a intentarlo más tarde.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cuenta bloqueada'), findsNothing);
      expect(find.text('Desbloquear mi cuenta'), findsNothing);
      expect(find.byKey(const Key('sign_in_lock_banner')), findsNothing);
    });

    testWidgets('la lista blanca sale en la alerta, no bajo el usuario', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(
          UnknownFailure(
            message: AuthRepositoryImpl.notInvitedMessage,
            code: AuthRepositoryImpl.notInvitedCode,
          ),
        ),
      );
      await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(InfoBanner),
          matching: find.text(AuthRepositoryImpl.notInvitedMessage),
        ),
        findsOneWidget,
      );
      // La clave estaba bien: no se le dice que la revise.
      expect(find.text(LoginScreen.wrongCredentials), findsNothing);
      expect(find.byKey(const Key('sign_in_lock_banner')), findsNothing);
    });

    testWidgets('el error del captcha tampoco traba el formulario', (
      tester,
    ) async {
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(false));
      await pumpLogin(tester);

      await fillForm(tester, captcha: 'AAAAAA');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();
      expect(find.text(AuthNotifier.wrongCaptchaMessage), findsOneWidget);
      expect(
        find.text('msalas1985'),
        findsOneWidget,
        reason: 'un captcha rechazado no borra el usuario',
      );
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _passwordField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'x',
        reason: 'ni la clave',
      );

      final imageRect = tester.getRect(
        find.byKey(const Key('login_captcha_image_frame')),
      );
      final fieldRect = tester.getRect(_captchaField);
      final errorRect = tester.getRect(
        find.byKey(const Key('login_captcha_error_message')),
      );
      expect(errorRect.left, imageRect.left);
      expect(errorRect.right, fieldRect.right);
      expect(
        find.descendant(
          of: _captchaField,
          matching: find.text(AuthNotifier.wrongCaptchaMessage),
        ),
        findsNothing,
        reason: 'el mensaje usa toda la fila y no solo el ancho del campo',
      );

      await tester.enterText(_captchaField, 'GYQ8JZ');
      await tester.pumpAndSettle();

      expect(find.text(AuthNotifier.wrongCaptchaMessage), findsNothing);
    });

    testWidgets('respeta los errores por campo del backend', (tester) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            fieldErrors: {
              'password': ['La clave venció. Actualízala en el portal.'],
            },
          ),
        ),
      );
      await pumpLogin(tester);

      await fillForm(tester);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: _passwordField,
          matching: find.text('La clave venció. Actualízala en el portal.'),
        ),
        findsOneWidget,
      );
    });
  });

  group('LoginScreen: sesion abierta en la app', () {
    setUp(() {
      when(
        () => repository.hasActiveSession(any()),
      ).thenAnswer((_) async => const Success(true));
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
    });

    /// Abre la hoja. No sirve `pumpAndSettle`: detras de la hoja el boton
    /// sigue con su spinner, que no termina nunca de animarse.
    Future<void> submitAndOpenSheet(WidgetTester tester) async {
      await fillForm(tester);
      await _tap(tester, _submitButton);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    void verifyNoSignin() => verifyNever(
      () => repository.login(
        username: any(named: 'username'),
        password: any(named: 'password'),
        captchaToken: any(named: 'captchaToken'),
      ),
    );

    testWidgets('avisa antes de mandar las credenciales', (tester) async {
      await pumpLogin(tester);

      await submitAndOpenSheet(tester);

      expect(find.text(ActiveSessionSheet.title), findsOneWidget);
      expect(find.text(ActiveSessionSheet.message), findsOneWidget);
      verify(() => repository.hasActiveSession('msalas1985')).called(1);
      verifyNoSignin();
    });

    testWidgets('«Continuar» entra', (tester) async {
      await pumpLogin(tester);

      await submitAndOpenSheet(tester);
      await tester.tap(find.byKey(ActiveSessionSheet.continueKey));
      await tester.pumpAndSettle();

      expect(find.text(ActiveSessionSheet.title), findsNothing);
      verify(
        () => repository.login(
          username: 'msalas1985',
          password: 'x',
          captchaToken: 'captcha-1',
        ),
      ).called(1);
    });

    testWidgets('«Cancelar» vuelve al formulario sin error ni captcha '
        'escrito', (tester) async {
      await pumpLogin(tester);

      await submitAndOpenSheet(tester);
      await tester.tap(find.byKey(ActiveSessionSheet.cancelKey));
      await tester.pumpAndSettle();

      verifyNoSignin();
      expect(find.text(ActiveSessionSheet.title), findsNothing);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _captchaField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        isEmpty,
      );
      expect(
        find.text(AuthRepositoryImpl.wrongCredentialsMessage),
        findsNothing,
      );
    });

    testWidgets('cerrar la hoja tocando afuera es cancelar', (tester) async {
      await pumpLogin(tester);

      await submitAndOpenSheet(tester);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      verifyNoSignin();
      expect(find.text(ActiveSessionSheet.title), findsNothing);
    });
  });

  group('LoginScreen: bloqueo temporal (423)', () {
    final lockBanner = find.byKey(const Key('sign_in_lock_banner'));
    late DateTime now;

    setUp(() => now = DateTime(2026, 11, 25, 10, 15, 40));

    void stubLocked() {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(
          RateLimitedFailure(
            message: SignInLockoutCodes.message,
            code: SignInLockoutCodes.locked,
            retryAfter: Duration(minutes: 5),
          ),
        ),
      );
    }

    bool submitEnabled(WidgetTester tester) =>
        tester.widget<AppButton>(_submitButton).onPressed != null;

    /// Recibe el 423 con el usuario `exicol` y vuelve a completar la clave y
    /// el captcha, que el envio borro: asi el boton solo depende del bloqueo.
    Future<ProviderContainer> lockedLogin(
      WidgetTester tester, {
      LoginScreen? screen,
    }) async {
      stubLocked();
      final container = await pumpLogin(
        tester,
        clock: () => now,
        screen: screen,
      );
      await fillForm(tester, username: 'exicol');
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();
      await fillForm(tester, username: 'exicol');
      await tester.pump();
      return container;
    }

    /// Sin esto el timer del bloqueo queda pendiente al terminar el test.
    void endLock(ProviderContainer container) =>
        container.read(signInLockoutProvider.notifier).clear();

    testWidgets('muestra el aviso sobre el formulario y deshabilita el envío', (
      tester,
    ) async {
      final container = await lockedLogin(tester);

      expect(lockBanner, findsOneWidget);
      expect(
        find.textContaining('Podrás intentar de nuevo en 5:00.'),
        findsOneWidget,
      );
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.text(SignInLockoutCodes.message), findsNothing);
      expect(find.text('Cuenta bloqueada'), findsNothing);
      expect(find.text('Desbloquear mi cuenta'), findsNothing);
      expect(submitEnabled(tester), isFalse);

      endLock(container);
    });

    testWidgets('el enlace de biometría sigue habilitado', (tester) async {
      when(signin.canUnlock).thenAnswer((_) async => true);
      when(signin.record).thenAnswer(
        (_) async => const BiometricDeviceRecord(
          credentialId: 'cred-1',
          username: 'msalas1985',
        ),
      );
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      final container = await pumpLogin(
        tester,
        clock: () => now,
        autoPromptUsed: true,
      );
      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('linked_password_link')));
      await tester.pumpAndSettle();

      container
          .read(signInLockoutProvider.notifier)
          .lock('msalas1985', const Duration(minutes: 5));
      await tester.enterText(_passwordField, 'x');
      await tester.pump();

      expect(lockBanner, findsOneWidget);
      expect(submitEnabled(tester), isFalse);
      expect(
        tester.widget<AppTextLink>(_linkedBiometricLink).onPressed,
        isNotNull,
      );

      endLock(container);
    });

    testWidgets('otro usuario no queda bloqueado', (tester) async {
      final container = await lockedLogin(tester);

      await tester.enterText(_usernameField, 'EXICOL');
      await tester.pump();
      expect(lockBanner, findsNothing);
      expect(submitEnabled(tester), isTrue);

      await tester.enterText(_usernameField, 'exicol');
      await tester.pump();
      expect(lockBanner, findsOneWidget);
      expect(submitEnabled(tester), isFalse);

      endLock(container);
    });

    testWidgets('al vencer se va el aviso, vuelve el envío y no aparece el '
        'error del 423', (tester) async {
      await lockedLogin(tester);

      now = now.add(const Duration(minutes: 5));
      await tester.pump(const Duration(minutes: 5));
      await tester.pump();

      expect(lockBanner, findsNothing);
      expect(submitEnabled(tester), isTrue);
      expect(find.text(SignInLockoutCodes.message), findsNothing);
      expect(find.byType(InfoBanner), findsNothing);
    });

    testWidgets('con el timer atrasado, al llegar a cero vuelve el envío', (
      tester,
    ) async {
      await lockedLogin(tester);

      // El telefono durmio 5 minutos: el reloj avanzo y el timer de 5
      // minutos no disparo. Solo corre el segundero del aviso.
      now = now.add(const Duration(minutes: 5));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(lockBanner, findsNothing);
      expect(submitEnabled(tester), isTrue);
    });

    testWidgets('sobrevive a abrir y volver de "Olvidé mi contraseña"', (
      tester,
    ) async {
      final container = await lockedLogin(
        tester,
        screen: LoginScreen(onForgotPassword: () async => null),
      );

      await _tap(tester, find.byKey(const Key('login_forgot_password')));
      await tester.pumpAndSettle();

      expect(lockBanner, findsOneWidget);
      expect(submitEnabled(tester), isFalse);

      endLock(container);
    });
  });

  group('LoginScreen: biometria', () {
    const record = BiometricDeviceRecord(
      credentialId: 'cred-1',
      username: 'msalas1985',
    );

    void withBiometrics() {
      when(signin.canUnlock).thenAnswer((_) async => true);
      when(signin.record).thenAnswer((_) async => record);
    }

    testWidgets('sin biometria activa no se ofrece la llave de acceso', (
      tester,
    ) async {
      await pumpLogin(tester);

      expect(_biometricsButton, findsNothing);
      expect(find.text('Ingresar con llave de acceso'), findsNothing);
      verifyNever(signin.unlock);
    });

    testWidgets('con biometria activa muestra tarjeta vinculada y la pide una '
        'vez por arranque', (tester) async {
      withBiometrics();
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());

      final container = await pumpLogin(tester);

      expect(find.byKey(const Key('linked_login_card')), findsOneWidget);
      expect(find.text('Ingresar como'), findsOneWidget);
      expect(find.text('ms*****5'), findsOneWidget);
      verify(signin.unlock).called(1);
      // Cancelar el aviso no es un error.
      expect(find.text(LoginScreen.wrongCredentials), findsNothing);
      expect(container.read(authProvider).hasError, isFalse);

      // Otro montaje en el mismo proceso (tras cerrar sesion) no la lanza.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();
      verifyNever(signin.unlock);
    });

    testWidgets('el ingreso vinculado muestra la version de la app', (
      tester,
    ) async {
      withBiometrics();
      await pumpLogin(tester, autoPromptUsed: true);

      expect(find.byKey(const Key('linked_login_home')), findsOneWidget);
      expect(find.text('Versión 0.22.0'), findsOneWidget);
    });

    testWidgets('el boton de la tarjeta vinculada entra con la biometria', (
      tester,
    ) async {
      withBiometrics();
      when(signin.unlock).thenAnswer(
        (_) async => const BiometricUnlocked(
          tokens: AuthTokens(accessToken: 'jwt-bio'),
          username: 'msalas1985',
        ),
      );
      final container = await pumpLogin(tester, autoPromptUsed: true);
      verifyNever(signin.unlock);

      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();

      verify(signin.unlock).called(1);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-bio',
      );
    });

    testWidgets('una llave revocada avisa con su texto, desaparece y no toca '
        'lo escrito', (tester) async {
      withBiometrics();
      when(signin.unlock).thenAnswer((_) async {
        // BiometricSignin ya borro lo local.
        when(signin.canUnlock).thenAnswer((_) async => false);
        return const BiometricUnlockRevoked(BiometricSignin.changedMessage);
      });
      await pumpLogin(tester, autoPromptUsed: true);
      // Pasar a «Ingresar como …» (cancelando biometria) y luego a contraseña.
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      when(signin.unlock).thenAnswer((_) async {
        when(signin.canUnlock).thenAnswer((_) async => false);
        return const BiometricUnlockRevoked(BiometricSignin.changedMessage);
      });
      await _tap(tester, find.byKey(const Key('linked_password_link')));
      await tester.pumpAndSettle();
      await tester.enterText(_passwordField, 'escrita');

      await _tap(tester, _linkedBiometricLink);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('login_biometric_changed_banner')),
        findsOneWidget,
      );
      expect(find.text(LoginScreen.wrongCredentials), findsNothing);
      expect(_biometricsButton, findsNothing);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _passwordField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'escrita',
        reason: 'no se toca lo que la persona escribio',
      );
    });

    testWidgets('ingreso vinculado: ida y vuelta con contraseña conserva el '
        'usuario', (tester) async {
      withBiometrics();
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      await pumpLogin(tester, autoPromptUsed: true);

      expect(find.byKey(const Key('linked_login_home')), findsOneWidget);
      expect(find.byKey(const Key('login_create_account')), findsNothing);

      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('linked_login_card')), findsOneWidget);

      await _tap(tester, find.byKey(const Key('linked_password_link')));
      await tester.pumpAndSettle();
      // La contraseña va en la misma tarjeta: sin el formulario completo.
      expect(find.byKey(const Key('linked_login_card')), findsOneWidget);
      expect(find.byKey(const Key('linked_password_form')), findsOneWidget);
      expect(find.text('ms*****5'), findsOneWidget);
      expect(find.text('Ingresar como'), findsOneWidget);
      expect(_usernameField, findsNothing);
      expect(find.text('Inicia sesión'), findsNothing);
      expect(find.byKey(const Key('linked_biometric_circle')), findsNothing);
      expect(_linkedBiometricLink, findsOneWidget);
      expect(find.text('Desvincular este teléfono'), findsOneWidget);

      await _tap(tester, find.byKey(const Key('linked_back_to_home')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('linked_password_form')), findsNothing);
      expect(find.byKey(const Key('linked_biometric_circle')), findsOneWidget);
    });

    testWidgets('ingreso vinculado con contraseña entra con el usuario del '
        'telefono y sin pasar por el formulario', (tester) async {
      withBiometrics();
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester, autoPromptUsed: true);
      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('linked_password_link')));
      await tester.pumpAndSettle();

      bool enabled() =>
          tester.widget<AppButton>(_submitButton).onPressed != null;
      expect(enabled(), isFalse, reason: 'sin clave no se envia');
      await tester.enterText(_passwordField, 'clave-123');
      await tester.pump();
      // Si el backend pidio el captcha, va en la misma tarjeta.
      expect(enabled(), isFalse, reason: 'falta el captcha');
      await tester.enterText(_captchaField, 'GYQ8JZ');
      await tester.pump();
      expect(enabled(), isTrue);
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => repository.login(
          username: 'msalas1985',
          password: 'clave-123',
          captchaToken: any(named: 'captchaToken'),
        ),
      ).called(1);
    });

    testWidgets('ingreso vinculado con contraseña: la lista blanca sale en '
        'la alerta', (tester) async {
      withBiometrics();
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(
          UnknownFailure(
            message: AuthRepositoryImpl.notInvitedMessage,
            code: AuthRepositoryImpl.notInvitedCode,
          ),
        ),
      );
      await pumpLogin(tester, autoPromptUsed: true);
      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('linked_password_link')));
      await tester.pumpAndSettle();
      await tester.enterText(_passwordField, 'clave-123');
      await tester.enterText(_captchaField, 'GYQ8JZ');
      await tester.pump();
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(InfoBanner),
          matching: find.text(AuthRepositoryImpl.notInvitedMessage),
        ),
        findsOneWidget,
      );
      expect(find.text(LoginScreen.wrongCredentials), findsNothing);
    });

    testWidgets('ingreso vinculado con contraseña: la situacion bloqueada '
        'sale en la alerta (APLICACION-85)', (tester) async {
      withBiometrics();
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer(
        (_) async => const Error<AuthTokens>(
          UnauthorizedFailure(
            message: SituationBlocked.message,
            code: SituationBlocked.code,
          ),
        ),
      );
      await pumpLogin(tester, autoPromptUsed: true);
      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('linked_password_link')));
      await tester.pumpAndSettle();
      await tester.enterText(_passwordField, 'clave-123');
      await tester.enterText(_captchaField, 'GYQ8JZ');
      await tester.pump();
      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(InfoBanner),
          matching: find.text(SituationBlocked.message),
        ),
        findsOneWidget,
      );
      expect(find.text(LoginScreen.wrongCredentials), findsNothing);
    });

    testWidgets(
      'biometria cambiada al abrir muestra aviso con usuario puesto',
      (
        tester,
      ) async {
        when(signin.record).thenAnswer((_) async => record);
        when(signin.keyStillValid).thenAnswer((_) async {
          when(signin.canUnlock).thenAnswer((_) async => false);
          when(signin.record).thenAnswer((_) async => null);
          return false;
        });
        await pumpLogin(tester, autoPromptUsed: true);

        expect(find.text('Accesos rápidos desactivados'), findsOneWidget);
        expect(find.text('msalas1985'), findsOneWidget);
        expect(find.byKey(const Key('linked_login_home')), findsNothing);
        expect(find.byKey(const Key('linked_login_card')), findsNothing);
      },
    );

    testWidgets('una situacion bloqueada con la llave no desvincula el '
        'telefono (APLICACION-85)', (tester) async {
      withBiometrics();
      when(signin.unlock).thenAnswer(
        (_) async => const BiometricUnlockFailed(
          UnauthorizedFailure(
            message: SituationBlocked.message,
            code: SituationBlocked.code,
          ),
        ),
      );
      final store = PhoneLinkStore(storage);
      await store.saveReceipt('msalas1985', const {'rif': 'V123456789'});
      await pumpLogin(tester, autoPromptUsed: true);

      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();

      expect(find.text(SituationBlocked.message), findsOneWidget);
      // La llave sigue siendo de esta persona: no es un rechazo de la llave.
      expect(find.byKey(const Key('linked_login_card')), findsOneWidget);
      expect(find.byKey(const Key('linked_password_primary')), findsNothing);
      expect(await store.savedReceipt('msalas1985'), isNotNull);
    });

    testWidgets('tres fallos biometricos cambian el principal a contraseña', (
      tester,
    ) async {
      withBiometrics();
      when(signin.unlock).thenAnswer(
        (_) async => const BiometricUnlockFailed(
          UnknownFailure(message: 'No pudimos usar la biometría.'),
        ),
      );
      await pumpLogin(tester, autoPromptUsed: true);

      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await _tap(tester, find.byKey(const Key('linked_biometric_circle')));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('linked_password_primary')), findsOneWidget);
      expect(
        find.textContaining('Usa tu contraseña para continuar'),
        findsOneWidget,
      );
    });

    testWidgets(
      'sin red desde ingreso vinculado muestra franja y deja Mi RIF',
      (
        tester,
      ) async {
        withBiometrics();
        when(signin.unlock).thenAnswer(
          (_) async => const BiometricUnlockFailed(NetworkFailure()),
        );
        var rifOpened = 0;
        await pumpLogin(
          tester,
          autoPromptUsed: true,
          biometrics: _AvailableBiometrics(),
          screen: LoginScreen(onOpenSavedRif: () => rifOpened++),
        );

        await _tap(tester, find.byKey(const Key('linked_biometric_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('linked_offline_strip')), findsOneWidget);
        expect(find.byKey(const Key('linked_login_card')), findsOneWidget);

        await _tap(tester, find.byKey(const Key('linked_back_to_home')));
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const Key('quick_access_rif')));
        await tester.pumpAndSettle();
        expect(rifOpened, 1);
      },
    );

    testWidgets(
      'Mi RIF sin biometria configurada pide la contraseña',
      (tester) async {
        withBiometrics();
        var passwordRif = 0;
        var savedRif = 0;
        await pumpLogin(
          tester,
          autoPromptUsed: true,
          biometrics: _NotEnrolledBiometrics(),
          screen: LoginScreen(
            onOpenSavedRif: () => savedRif++,
            onQuickRifWithPassword: () => passwordRif++,
          ),
        );

        await _tap(tester, find.byKey(const Key('quick_access_rif')));
        await tester.pumpAndSettle();

        expect(savedRif, 0);
        expect(passwordRif, 1);
        expect(find.byKey(const Key('linked_password_form')), findsOneWidget);
      },
    );

    group('vinculado sin biometria («Ahora no», 30/11)', () {
      setUp(() async {
        await PhoneLinkStore(storage).setPasswordLinkedUser('msalas1985');
      });

      testWidgets('abre el ingreso vinculado sin pedir la huella', (
        tester,
      ) async {
        await pumpLogin(tester, biometrics: _AvailableBiometrics());

        expect(find.byKey(const Key('linked_login_home')), findsOneWidget);
        verifyNever(signin.unlock);

        await _tap(tester, find.byKey(const Key('linked_biometric_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('linked_password_form')), findsOneWidget);
        expect(find.byKey(const Key('linked_password_purpose')), findsNothing);
        expect(find.byKey(const Key('linked_biometric_link')), findsNothing);
        verifyNever(signin.unlock);
      });

      testWidgets('Mi RIF pide la contraseña para ver el RIF', (tester) async {
        var passwordRif = 0;
        var savedRif = 0;
        await pumpLogin(
          tester,
          biometrics: _AvailableBiometrics(),
          screen: LoginScreen(
            onOpenSavedRif: () => savedRif++,
            onQuickRifWithPassword: () => passwordRif++,
          ),
        );

        await _tap(tester, find.byKey(const Key('quick_access_rif')));
        await tester.pumpAndSettle();

        expect(savedRif, 0);
        expect(passwordRif, 1);
        expect(
          find.text('Escribe tu contraseña para ver tu RIF.'),
          findsOneWidget,
        );
        expect(find.text('Continuar'), findsOneWidget);
      });

      testWidgets('Volver regresa al inicio y olvida el destino', (
        tester,
      ) async {
        var cancelled = 0;
        await pumpLogin(
          tester,
          biometrics: _AvailableBiometrics(),
          screen: LoginScreen(
            onQuickRifWithPassword: () {},
            onCancelQuickInvoice: () => cancelled++,
          ),
        );

        await _tap(tester, find.byKey(const Key('quick_access_rif')));
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const Key('linked_back_to_home')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('linked_login_home')), findsOneWidget);
        expect(cancelled, 1);
      });

      testWidgets('desvincular no pide la huella y vuelve al formulario', (
        tester,
      ) async {
        await pumpLogin(tester, biometrics: _AvailableBiometrics());

        await _tap(tester, find.byKey(const Key('linked_biometric_button')));
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const Key('linked_unlink_link')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('unlink_confirm')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('unlink_done')));
        await tester.pumpAndSettle();

        verifyNever(signin.unlinkWithBiometrics);
        expect(find.byKey(const Key('linked_login_home')), findsNothing);
        expect(await PhoneLinkStore(storage).passwordLinkedUser(), isNull);
      });
    });

    testWidgets('desvincular desde el login vuelve al formulario vacio', (
      tester,
    ) async {
      withBiometrics();
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      when(
        signin.unlinkWithBiometrics,
      ).thenAnswer((_) async => const BiometricUnlinked());
      await pumpLogin(tester, autoPromptUsed: true);

      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('linked_unlink_link')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('unlink_confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('unlink_done')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('linked_login_card')), findsNothing);
      expect(find.byKey(const Key('linked_login_home')), findsNothing);
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(_biometricsButton, findsNothing);
    });

    testWidgets('el login con clave reclama el telefono para quien entra', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester);
      await fillForm(tester);

      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(() => signin.keepOnlyFor(_user.username)).called(1);
    });

    testWidgets('un RIF recordado de antes del 12/11 no se escribe', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        biometrics: _AvailableBiometrics(),
        rememberedUsername: 'V123456783',
      );

      expect(find.text('V123456783'), findsNothing);
      expect(find.text('123456783'), findsNothing);
    });

    testWidgets('precarga un usuario del portal recordado', (
      tester,
    ) async {
      await pumpLogin(tester, rememberedUsername: 'vgonzalez12345678');

      expect(find.text('vgonzalez12345678'), findsOneWidget);
      expect(tester.widget<AppCheckbox>(_rememberCheckbox).value, isTrue);
    });
  });

  for (final status in [
    AppSignatureStatus.unofficial,
    AppSignatureStatus.unknown,
  ]) {
    group('LoginScreen: copia no oficial (${status.name})', () {
      final notice = find.byType(UnofficialAppNotice);

      testWidgets('muestra el aviso en la tarjeta y no deja iniciar sesion', (
        tester,
      ) async {
        await pumpLogin(tester, signature: status);
        expect(notice, findsOneWidget);
        expect(find.text(UnofficialAppNotice.title), findsOneWidget);

        await fillForm(tester);
        await tester.pump();

        expect(tester.widget<AppButton>(_submitButton).onPressed, isNull);
        verifyNever(
          () => repository.login(
            username: any(named: 'username'),
            password: any(named: 'password'),
          ),
        );
      });

      testWidgets('vinculado: aviso, boton de huella apagado y sin '
          'autoarranque', (tester) async {
        when(signin.canUnlock).thenAnswer((_) async => true);
        when(signin.record).thenAnswer(
          (_) async => const BiometricDeviceRecord(
            credentialId: 'cred-1',
            username: 'msalas1985',
          ),
        );

        await pumpLogin(tester, signature: status);

        // El autoarranque no corrio: nunca se pidio la huella.
        verifyNever(signin.unlock);
        expect(notice, findsOneWidget);
        final button = find.byKey(const Key('linked_biometric_button'));
        expect(tester.widget<AppButton>(button).onPressed, isNull);
        await tester.tap(button, warnIfMissed: false);
        await tester.pumpAndSettle();
        verifyNever(signin.unlock);
      });

      testWidgets('se ve sin desbordes a 320 px y texto al 160 %', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final container = ProviderContainer(
          overrides: [
            secureStorageProvider.overrideWithValue(storage),
            authRepositoryProvider.overrideWithValue(repository),
            demoHelpersEnabledProvider.overrideWithValue(true),
            appSignatureProvider.overrideWith(() => _FixedSignature(status)),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light,
              builder: (context, child) => MediaQuery.withClampedTextScaling(
                minScaleFactor: 1.6,
                maxScaleFactor: 1.6,
                child: child!,
              ),
              home: const LoginScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(notice, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }

  group('LoginScreen: entorno comprometido (SEG-APP-003-01)', () {
    const record = BiometricDeviceRecord(
      credentialId: 'cred-1',
      username: 'msalas1985',
    );
    final notice = find.byType(EnvironmentBlockedNotice);

    void verifyNoSignin() => verifyNever(
      () => repository.login(
        username: any(named: 'username'),
        password: any(named: 'password'),
        captchaToken: any(named: 'captchaToken'),
      ),
    );

    testWidgets('con hooking muestra el aviso con SEG-01 y no deja iniciar '
        'sesion', (tester) async {
      await pumpLogin(tester, environment: {EnvironmentSignal.hooking});

      expect(notice, findsOneWidget);
      expect(find.text('Código: SEG-01'), findsOneWidget);

      await fillForm(tester);
      await tester.pump();

      expect(tester.widget<AppButton>(_submitButton).onPressed, isNull);
      verifyNoSignin();
    });

    testWidgets('con la copia no oficial y hooking solo se ve el aviso de '
        'la copia', (tester) async {
      await pumpLogin(
        tester,
        signature: AppSignatureStatus.unofficial,
        environment: {EnvironmentSignal.hooking},
      );

      expect(find.text(UnofficialAppNotice.title), findsOneWidget);
      expect(notice, findsNothing);
    });

    testWidgets('Frida tardio: abre limpio, el envio se frena y el aviso '
        'aparece', (tester) async {
      await pumpLogin(tester);
      expect(notice, findsNothing);

      await fillForm(tester);
      await tester.pump();
      runtime.signals = {EnvironmentSignal.hooking};
      await _tap(tester, _submitButton);
      await tester.pump();

      expect(prompter.blocked, [
        const EnvironmentBlocked(EnvironmentSignal.hooking),
      ]);
      verifyNoSignin();
      expect(notice, findsOneWidget);
      expect(tester.widget<AppButton>(_submitButton).onPressed, isNull);
    });

    testWidgets('vinculado con hooking: aviso, boton apagado y sin '
        'autoarranque', (tester) async {
      when(signin.canUnlock).thenAnswer((_) async => true);
      when(signin.record).thenAnswer((_) async => record);

      await pumpLogin(tester, environment: {EnvironmentSignal.hooking});

      verifyNever(signin.unlock);
      expect(notice, findsOneWidget);
      final button = find.byKey(const Key('linked_biometric_button'));
      expect(tester.widget<AppButton>(button).onPressed, isNull);
    });

    testWidgets('el boton queda apagado y cargando desde el toque, antes de '
        'que responda el entorno, y un doble toque entra una vez', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester);
      await fillForm(tester);
      await tester.pump();
      final gate = Completer<void>();
      runtime.gate = gate;

      await _tap(tester, _submitButton);
      await tester.pump();

      // El entorno todavia no respondio.
      expect(runtime.calls, 1);
      final button = tester.widget<AppButton>(_submitButton);
      expect(button.isLoading, isTrue);
      expect(button.onPressed, isNull);

      await tester.tap(_submitButton, warnIfMissed: false);
      await tester.pump();
      gate.complete();
      await tester.pumpAndSettle();

      expect(runtime.calls, 1);
      verify(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).called(1);
    });

    testWidgets('vinculado: un doble toque a la huella pide la biometria una '
        'vez', (tester) async {
      when(signin.canUnlock).thenAnswer((_) async => true);
      when(signin.record).thenAnswer((_) async => record);
      when(
        signin.unlock,
      ).thenAnswer((_) async => const BiometricUnlockCancelled());
      await pumpLogin(tester, autoPromptUsed: true);
      final gate = Completer<void>();
      runtime.gate = gate;

      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pump();
      // El primer toque pasa a «Ingresar como …»; el segundo va a su huella.
      final circle = find.byKey(const Key('linked_biometric_circle'));
      expect(circle, findsOneWidget);
      await tester.tap(circle, warnIfMissed: false);
      await tester.pump();
      gate.complete();
      await tester.pumpAndSettle();

      expect(runtime.calls, 1);
      verify(signin.unlock).called(1);
    });

    for (final (name, signals, rootAnswer) in [
      ('hooking', {EnvironmentSignal.hooking}, false),
      ('root cancelado', {EnvironmentSignal.root}, false),
    ]) {
      testWidgets('con $name el captcha escrito se conserva', (tester) async {
        await pumpLogin(tester);
        await fillForm(tester);
        await tester.pump();
        runtime.signals = signals;
        prompter.rootAnswer = rootAnswer;

        await _tap(tester, _submitButton);
        await tester.pumpAndSettle();

        verifyNever(
          () => captcha.verifyCaptcha(
            token: any(named: 'token'),
            code: any(named: 'code'),
          ),
        );
        expect(_captchaText(tester), 'GYQ8JZ');
      });
    }

    testWidgets('con root aceptado el intento usa el captcha y lo limpia', (
      tester,
    ) async {
      when(
        () => repository.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_tokens));
      await pumpLogin(tester);
      await fillForm(tester);
      await tester.pump();
      runtime.signals = {EnvironmentSignal.root};
      prompter.rootAnswer = true;

      await _tap(tester, _submitButton);
      await tester.pumpAndSettle();

      verify(
        () => captcha.verifyCaptcha(token: 'captcha-1', code: 'GYQ8JZ'),
      ).called(1);
      expect(_captchaText(tester), isEmpty);
    });

    testWidgets('vinculado con root: sin autoarranque y la huella no se pide '
        'si se cancela el aviso', (tester) async {
      when(signin.canUnlock).thenAnswer((_) async => true);
      when(signin.record).thenAnswer((_) async => record);
      runtime.signals = {EnvironmentSignal.root};

      final container = await pumpLogin(
        tester,
        environment: {EnvironmentSignal.root},
      );

      // El aviso de root no se acepto: la biometria no arranca sola.
      verifyNever(signin.unlock);
      expect(prompter.rootCalls, 0);
      expect(container.read(biometricAutoPromptProvider), isFalse);

      await _tap(tester, find.byKey(const Key('linked_biometric_button')));
      await tester.pumpAndSettle();

      expect(prompter.rootCalls, 1);
      verifyNever(signin.unlock);
    });
  });

  group('LoginScreen: responsive', () {
    // Con el captcha el login se desplaza: el encabezado, "Activa tu cuenta"
    // y la tarjeta del formulario no entran en un telefono chico. Lo que se
    // cuida es que nada desborde y que todo se alcance, en los tamanos de
    // referencia y con sus areas seguras reales.
    const referencia = <String, (Size, FakeViewPadding)>{
      'Android chico 360x640': (
        Size(360, 640),
        FakeViewPadding(top: 24),
      ),
      'iPhone SE 375x667': (
        Size(375, 667),
        FakeViewPadding(top: 20),
      ),
      'iPhone 14 390x844': (
        Size(390, 844),
        FakeViewPadding(top: 47, bottom: 34),
      ),
      'Android grande 412x915': (
        Size(412, 915),
        FakeViewPadding(top: 40, bottom: 24),
      ),
    };

    for (final caso in referencia.entries) {
      final (size, padding) = caso.value;

      testWidgets('todo se alcanza sin desbordes en ${caso.key}', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = padding;
        addTearDown(tester.view.reset);

        await pumpLogin(tester);

        final last = find.text('Recuperar mis datos');
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(last).bottom,
          lessThanOrEqualTo(size.height - padding.bottom),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('mantiene visible cada campo cuando aparece el teclado', (
      tester,
    ) async {
      const screenSize = Size(360, 640);
      const keyboardHeight = 300.0;
      final keyboardTop = screenSize.height - keyboardHeight;

      tester.view.physicalSize = screenSize;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight);
      addTearDown(tester.view.reset);

      await pumpLogin(tester);

      for (final field in [_usernameField, _passwordField, _captchaField]) {
        await tester.showKeyboard(field);
        await tester.pumpAndSettle();

        expect(
          tester.getRect(field).bottom,
          lessThanOrEqualTo(keyboardTop),
          reason: 'el teclado tapa $field',
        );
      }
    });

    testWidgets('a 320px con texto al 160 % y teclado abierto, "Iniciar '
        'sesión" se alcanza', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: _minimalContainer(repository, storage),
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.6,
              maxScaleFactor: 1.6,
              child: child!,
            ),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(_submitButton);
      await tester.pumpAndSettle();
      expect(tester.getRect(_submitButton).bottom, lessThanOrEqualTo(340));
      expect(tester.takeException(), isNull);
    });

    testWidgets('si sobra alto, crece hasta su tope sobre la tarjeta de la '
        'cuenta y el resto queda abajo', (tester) async {
      tester.view.physicalSize = const Size(600, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpLogin(tester);

      final header = tester.getRect(find.byKey(const Key('login_header')));
      final motto = tester.getRect(
        find.text('La llave de tu formalización aduanera y tributaria'),
      );
      final account = tester.getRect(
        find.byKey(const Key('login_create_account')),
      );
      final title = tester.getRect(find.text('Inicia sesión'));

      expect(header.top, 0);
      // 4 % del alto con tope de 40, mas el sobrante con tope de 40.
      expect(account.top - motto.bottom, moreOrLessEquals(80, epsilon: 1));
      // El azul termina dentro del formulario, no en el fondo de la pantalla.
      expect(header.bottom, lessThan(title.bottom + 112));
      expect(1400 - header.bottom, greaterThan(400));
    });

    testWidgets('entra en 320x640 con tipografia al 160%', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: _minimalContainer(repository, storage),
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.6,
              maxScaleFactor: 1.6,
              child: child!,
            ),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}

/// Container minimo para el test de layout, sin restaurar nada.
ProviderContainer _minimalContainer(
  AuthRepository repository,
  InMemorySecureStorage storage,
) {
  return ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(repository),
      demoHelpersEnabledProvider.overrideWithValue(true),
    ],
  );
}

/// Lo escrito en el campo del captcha.
String _captchaText(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(of: _captchaField, matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// Toca [finder] despues de llevarlo a la vista. El login se desplaza: en la
/// pantalla de prueba los botones quedan por debajo del borde.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}
