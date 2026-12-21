import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/router/app_router.dart';
import 'package:seniat/core/router/company_routes.dart';
import 'package:seniat/core/router/recovery_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/recovery/data/fake_password_recovery_repository.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';
import 'package:seniat/features/recovery/presentation/widgets/no_code_sheet.dart';
import 'package:seniat/features/recovery/presentation/widgets/resend_captcha_sheet.dart';
import 'package:seniat/features/welcome/presentation/screens/splash_screen.dart';

import '../../support/app_icon_finder.dart';
import '../../support/captcha_gate_on.dart';
import '../../support/fake_runtime_environment.dart';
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

class _FakeCaptcha extends Captcha {
  /// Renovaciones pedidas, compartidas entre instancias: el provider es
  /// autoDispose y una instancia nueva perderia el contador.
  static int refreshCount = 0;

  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async => refreshCount++;
}

class _MockSignin extends Mock implements BiometricSignin {}

/// Ingreso biometrico sin llave en este telefono.
_MockSignin _noBiometrics() {
  final signin = _MockSignin();
  when(signin.canUnlock).thenAnswer((_) async => false);
  when(signin.record).thenAnswer((_) async => null);
  when(signin.forgetLocal).thenAnswer((_) async {});
  when(() => signin.forgetFor(any())).thenAnswer((_) async {});
  return signin;
}

/// La app real, sin sesion, parada en el login al que lleva el splash: asi la
/// pila es la de verdad y volver atras se puede comprobar.
Future<ProviderContainer> _pumpAtLogin(
  WidgetTester tester, {
  BiometricSignin? signin,
  bool withCaptcha = true,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      identityRecoveryRepositoryProvider.overrideWithValue(null),
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      biometricSigninProvider.overrideWithValue(signin ?? _noBiometrics()),
      // Bienvenida ya vista: llegan al login desde el splash.
      deviceFlagsProvider.overrideWithValue(InMemoryDeviceFlags.welcomeSeen()),
      authRepositoryProvider.overrideWithValue(_MockAuthRepository()),
      captchaProvider.overrideWith(_FakeCaptcha.new),
      // Con el aviso encendido, como si el backend ya hubiera pedido el
      // captcha: los recorridos de estos tests lo escriben.
      if (withCaptcha) captchaGateProvider.overrideWith(CaptchaGateOn.new),
      captchaRepositoryProvider.overrideWithValue(
        FakeCaptchaRepository(latency: Duration.zero),
      ),
      demoHelpersEnabledProvider.overrideWithValue(false),
      passwordRecoveryRepositoryProvider.overrideWithValue(
        FakePasswordRecoveryRepository(delay: Duration.zero),
      ),
      // El entorno limpio y en memoria: el login lo consulta antes de abrir
      // una recuperacion, y el canal nativo no existe en los tests.
      runtimeEnvironmentServiceProvider.overrideWithValue(
        FakeRuntimeEnvironment(),
      ),
    ],
  );
  addTearDown(container.dispose);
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
  // El splash espera con un temporizador: `pumpAndSettle` no lo ve.
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  return container;
}

Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(EditableText));

Future<void> _tapKey(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _identify(
  WidgetTester tester,
  String username, {
  String link = 'login_forgot_password',
}) async {
  await _tapKey(tester, link);
  // Desde el 12/11 se identifica con el usuario, nunca con el RIF.
  await tester.enterText(_field(const Key('recovery_username')), username);
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('login_captcha_field')),
      matching: find.byType(EditableText),
    ),
    'GYQ8JZ',
  );
  await tester.pump();
  await _tapKey(tester, 'recovery_search_button');
}

Future<void> _typePassword(WidgetTester tester, String password) async {
  await tester.enterText(_field(const Key('recovery_new_password')), password);
  await tester.enterText(
    _field(const Key('recovery_confirm_password')),
    password,
  );
  await tester.pump();
  await _tapKey(tester, 'recovery_password_submit');
}

String _loginUsername(WidgetTester tester) => tester
    .widget<EditableText>(_field(const Key('login_username_field')))
    .controller
    .text;

/// "Olvidé mi contraseña" hasta la pantalla de metodo.
Future<void> _identifyForPassword(WidgetTester tester, String username) =>
    _identify(tester, username);

/// Envia por [channel] y escribe el codigo bueno.
Future<void> _sendAndVerify(
  WidgetTester tester, {
  String channel = 'recovery_channel_email',
}) async {
  await _tapKey(tester, channel);
  await _tapKey(tester, 'recovery_send_code');
  await _enterCode(tester);
}

/// Escribe el captcha en la hoja del reenvio y envia.
Future<void> _confirmResendCaptcha(WidgetTester tester) async {
  expect(find.text(ResendCaptchaSheet.title), findsOneWidget);
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('login_captcha_field')),
      matching: find.byType(EditableText),
    ),
    'GYQ8JZ',
  );
  await tester.pump();
  await tester.tap(find.byKey(const Key('resend_captcha_submit')));
  await tester.pumpAndSettle();
}

Future<void> _enterCode(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('otp_field')),
    FakePasswordRecoveryRepository.demoCode,
  );
  // La recuperacion verifica sola al completar los seis digitos.
  await tester.pumpAndSettle();
}

/// Cambio de clave con la sesion: solo captcha, codigo y clave nueva.
Future<Object?> _changeFromSession(
  WidgetTester tester,
  ProviderContainer container, {
  required bool duringOnboarding,
}) async {
  container
      .read(passwordRecoveryFlowProvider.notifier)
      .start(
        account: FakePasswordRecoveryRepository.demoUser,
        duringOnboarding: duringOnboarding,
      );
  Object? result = 'sin cerrar';
  unawaited(
    container
        .read(goRouterProvider)
        .push<Object?>(Routes.forgotPassword)
        .then((value) => result = value),
  );
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('login_captcha_field')),
      matching: find.byType(EditableText),
    ),
    'GYQ8JZ',
  );
  await tester.pump();
  await _tapKey(tester, 'recovery_search_button');
  await _sendAndVerify(tester);
  await _typePassword(tester, 'Abc_1235');
  expect(find.text('Contraseña actualizada'), findsOneWidget);
  if (duringOnboarding) {
    expect(find.text('Volver al perfil'), findsNothing);
    await tester.tap(find.text('Volver a la actualización'));
  } else {
    await tester.tap(find.text('Volver al perfil'));
  }
  await tester.pumpAndSettle();
  return result;
}

Future<void> _tapBack(WidgetTester tester) async {
  await tester.tap(findAppIcon(LucideIcons.chevronLeft).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('desde el proceso, al terminar cierra con passwordChanged', (
    tester,
  ) async {
    final container = await _pumpAtLogin(tester);

    final result = await _changeFromSession(
      tester,
      container,
      duringOnboarding: true,
    );

    expect(result, RecoveryRoutes.passwordChanged);
    expect(
      container.read(passwordRecoveryFlowProvider).duringOnboarding,
      isFalse,
    );
  });

  testWidgets('desde el Perfil cierra con el mismo aviso y su botón', (
    tester,
  ) async {
    final container = await _pumpAtLogin(tester);

    final result = await _changeFromSession(
      tester,
      container,
      duringOnboarding: false,
    );

    expect(result, RecoveryRoutes.passwordChanged);
  });

  test('forgot info routes are public', () {
    expect(Routes.isPublic(Routes.forgotInfo), isTrue);
    expect(Routes.isPublic('${Routes.forgotInfo}/questions'), isTrue);
    expect(Routes.isPublic('${Routes.forgotPassword}/password'), isTrue);
    expect(Routes.isPublic('/forgot-infox'), isFalse);
  });

  testWidgets('password recovery goes from the code to the new password and '
      'ends at the login with the user', (
    tester,
  ) async {
    final signin = _noBiometrics();
    final container = await _pumpAtLogin(tester, signin: signin);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    expect(find.text('¿Dónde recibo el código?'), findsOneWidget);
    expect(
      find.text('Selecciona tu correo o teléfono registrado.'),
      findsOneWidget,
    );
    expect(find.text(FakePasswordRecoveryRepository.demoEmail), findsOneWidget);
    expect(find.text(FakePasswordRecoveryRepository.demoPhone), findsOneWidget);
    expect(
      find.text('¿Ya no tienes ese correo ni ese teléfono?'),
      findsOneWidget,
    );

    await _tapKey(tester, 'recovery_channel_email');
    await _tapKey(tester, 'recovery_send_code');
    expect(find.text('Ingresa el código'), findsOneWidget);
    expect(find.textContaining('Código enviado a '), findsOneWidget);
    expect(find.text('Pega el código'), findsOneWidget);
    await _enterCode(tester);

    expect(find.text('Crea tu nueva clave'), findsOneWidget);
    expect(
      find.text('La usarás con tu usuario en la app y en el portal web.'),
      findsOneWidget,
    );
    expect(find.text('Entre 8 y 16 caracteres'), findsOneWidget);
    expect(find.textContaining('RIF'), findsNothing);
    await _typePassword(tester, 'Abc_1235');

    // El backend desactiva la biometria de esa cuenta al cambiarle la clave:
    // aqui se olvida, solo si la llave es de la cuenta recuperada.
    verify(
      () => signin.forgetFor(FakePasswordRecoveryRepository.demoUser),
    ).called(1);
    expect(find.text('Contraseña actualizada'), findsOneWidget);
    expect(find.text('Completado'), findsOneWidget);
    expect(
      find.text('Ya puedes iniciar sesión con tu usuario y tu nueva clave.'),
      findsOneWidget,
    );
    expect(find.textContaining('RIF'), findsNothing);
    await tester.tap(find.text('Volver al inicio de sesión'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    // Vuelve con el usuario: solo falta la clave nueva.
    expect(_loginUsername(tester), FakePasswordRecoveryRepository.demoUser);
    expect(container.read(passwordRecoveryFlowProvider).resetToken, isNull);
  });

  testWidgets('the company password goes from the company access and back '
      'without writing its RIF', (tester) async {
    final signin = _noBiometrics();
    final container = await _pumpAtLogin(tester, signin: signin);
    // El acceso de la empresa ya no tiene entrada desde el login (diseno
    // del 26/11), pero su recuperacion de clave sigue en el codigo.
    container.read(companyOnboardingProvider.notifier)
      ..reset()
      ..selectSituation(CompanySituation.existingUser);
    unawaited(
      container
          .read(goRouterProvider)
          .push(
            CompanyRoutes.pathFor(
              CompanyRoutes.login,
              CompanySituation.existingUser,
            ),
          ),
    );
    await tester.pumpAndSettle();
    await _tapKey(tester, 'company_access_forgot_password');

    expect(find.text('Recupera la clave de la empresa'), findsWidgets);
    expect(find.text('Usuario de la empresa'), findsWidgets);
    expect(
      find.text('¿Olvidaste todos los datos de la empresa?'),
      findsOneWidget,
    );
    await tester.enterText(
      _field(const Key('recovery_username')),
      FakePasswordRecoveryRepository.companyUser,
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('login_captcha_field')),
        matching: find.byType(EditableText),
      ),
      'GYQ8JZ',
    );
    await tester.pump();
    await _tapKey(tester, 'recovery_search_button');

    expect(
      find.text('Elige el correo o el teléfono registrados de la empresa.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('company_activate_person')), findsNothing);
    await _tapKey(tester, 'company_no_access');
    expect(find.byKey(const Key('company_activate_person')), findsOneWidget);

    await _sendAndVerify(tester);
    expect(find.text('Crea la nueva clave de la empresa'), findsOneWidget);
    // Sin razon social ni RIF: el backend ya no dice de quien es la cuenta.
    expect(find.textContaining('J-00000001'), findsNothing);
    await _typePassword(tester, 'Abc_1235');

    expect(find.text('Clave de la empresa actualizada'), findsOneWidget);
    // La clave de la empresa no es la de la persona: su biometria sigue.
    verifyNever(() => signin.forgetFor(any()));
    expect(
      find.text(
        'Ya puedes ingresar con el usuario de la empresa y la nueva clave. '
        'Te enviamos un aviso al correo registrado.',
      ),
      findsOneWidget,
    );
    await _tapKey(tester, 'step_result_action');

    expect(find.text('Acceso empresarial'), findsWidgets);
    expect(
      tester
          .widget<EditableText>(_field(const Key('company_access_username')))
          .controller
          .text,
      isEmpty,
    );
  });

  testWidgets('the resend runs out and the last code still works', (
    tester,
  ) async {
    await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    await _tapKey(tester, 'recovery_channel_email');
    await _tapKey(tester, 'recovery_send_code');

    for (var resend = 0; resend < 3; resend++) {
      await tester.pump(const Duration(seconds: 61));
      await _tapKey(tester, 'otp_resend_button');
      await _confirmResendCaptcha(tester);
    }
    await tester.pump(const Duration(seconds: 61));
    // Sin reenvios no se pide el captcha: el aviso sale directo.
    await _tapKey(tester, 'otp_resend_button');
    expect(find.text(ResendCaptchaSheet.title), findsNothing);
    expect(
      find.text(PasswordRecoveryFlow.noResendsLeftMessage),
      findsOneWidget,
    );

    await _enterCode(tester);
    expect(find.text('Crea tu nueva clave'), findsOneWidget);
  });

  testWidgets('closing the captcha sheet sends nothing', (tester) async {
    await _pumpAtLogin(tester);
    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    await _tapKey(tester, 'recovery_channel_email');
    await _tapKey(tester, 'recovery_send_code');

    await tester.pump(const Duration(seconds: 61));
    await _tapKey(tester, 'otp_resend_button');
    expect(find.text(ResendCaptchaSheet.title), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text(ResendCaptchaSheet.title), findsNothing);
    expect(find.text('Ingresa el código'), findsOneWidget);
    expect(find.text('Enviamos un código nuevo'), findsNothing);
  });

  testWidgets('another method after a send asks for the captcha', (
    tester,
  ) async {
    await _pumpAtLogin(tester);
    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    await _tapKey(tester, 'recovery_channel_email');
    await _tapKey(tester, 'recovery_send_code');
    expect(find.text('Ingresa el código'), findsOneWidget);

    await tester.tap(find.text('Cambiar método'));
    await tester.pumpAndSettle();
    await _tapKey(tester, 'recovery_channel_sms');
    // Con la hoja abierta el boton de abajo sigue cargando: sin
    // `pumpAndSettle`, que esperaria al indicador para siempre.
    await tester.tap(find.byKey(const Key('recovery_send_code')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(ResendCaptchaSheet.title), findsOneWidget);
    await _confirmResendCaptcha(tester);

    expect(
      find.textContaining(FakePasswordRecoveryRepository.demoPhone),
      findsOneWidget,
    );
    await _enterCode(tester);
    expect(find.text('Crea tu nueva clave'), findsOneWidget);
  });

  testWidgets('an email-only taxpayer cannot pick SMS', (tester) async {
    await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.emailOnlyUser,
    );
    expect(find.text('No tienes un celular registrado.'), findsOneWidget);

    await _tapKey(tester, 'recovery_channel_sms');
    await _tapKey(tester, 'recovery_send_code');

    expect(find.text('Ingresa el código'), findsOneWidget);
    expect(
      find.textContaining(FakePasswordRecoveryRepository.demoEmail),
      findsOneWidget,
    );
  });

  testWidgets('an expired permit restarts the password recovery with a new '
      'captcha', (tester) async {
    final container = await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.expiredUser,
    );
    await _sendAndVerify(tester);
    await _typePassword(tester, 'Abc_1235');

    expect(find.text('Tu recuperación venció'), findsOneWidget);
    final refreshesBefore = _FakeCaptcha.refreshCount;
    await tester.tap(find.text('Comenzar de nuevo'));
    await tester.pumpAndSettle();

    expect(_FakeCaptcha.refreshCount, greaterThan(refreshesBefore));
    expect(find.byKey(const Key('recovery_search_button')), findsOneWidget);
    expect(find.text('Recuperación de acceso'), findsOneWidget);
    expect(container.read(passwordRecoveryFlowProvider).token, isNull);
  });

  testWidgets('a phone-only user finishes by SMS', (tester) async {
    await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.phoneOnlyUser,
    );
    await _sendAndVerify(tester, channel: 'recovery_channel_sms');
    await _typePassword(tester, 'Abc_1235');

    expect(find.text('Contraseña actualizada'), findsOneWidget);
  });

  testWidgets('"Recuperar mis datos" from the method opens the new flow', (
    tester,
  ) async {
    await _pumpAtLogin(tester);
    await _identifyForPassword(tester, FakePasswordRecoveryRepository.demoUser);

    await _tapKey(tester, 'recovery_lost_contacts');

    expect(find.text('Recupera tus datos de acceso'), findsOneWidget);
  });

  testWidgets('the code step has the two links and no verify button', (
    tester,
  ) async {
    await _pumpAtLogin(tester);
    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    await _tapKey(tester, 'recovery_channel_email');
    await _tapKey(tester, 'recovery_send_code');

    expect(find.byKey(const Key('otp_verify_button')), findsNothing);
    expect(find.text('Cambiar método'), findsOneWidget);
    expect(find.text('Reenviar en 60 s'), findsOneWidget);
  });

  group('«¿No te llegó el código?» (backend, 2026-12-04)', () {
    /// Un usuario que no existe abre una sesion senuelo: llega al codigo
    /// como cualquiera, y el codigo nunca llega.
    Future<void> reachCodeAsUnknown(WidgetTester tester) async {
      await _pumpAtLogin(tester);
      await _identifyForPassword(tester, 'nadie99');
      expect(find.text('Usuario no encontrado.'), findsNothing);
      await _tapKey(tester, 'recovery_channel_email');
      await _tapKey(tester, 'recovery_send_code');
      expect(
        find.textContaining(FakePasswordRecoveryRepository.decoyEmail),
        findsOneWidget,
      );
    }

    testWidgets('the sheet offers both exits to a person', (tester) async {
      await reachCodeAsUnknown(tester);

      await _tapKey(tester, 'otp_no_code');

      expect(find.byType(NoCodeSheet), findsOneWidget);
      expect(find.byKey(NoCodeSheet.recoverDataKey), findsOneWidget);
      expect(find.byKey(NoCodeSheet.assistedKey), findsOneWidget);
    });

    testWidgets('the assisted channel ends the flow with its message', (
      tester,
    ) async {
      await reachCodeAsUnknown(tester);
      await _tapKey(tester, 'otp_no_code');

      await tester.tap(find.byKey(NoCodeSheet.assistedKey));
      await tester.pumpAndSettle();

      expect(find.byType(NoCodeSheet), findsNothing);
      expect(find.text('Dirígete al canal asistido'), findsOneWidget);
      expect(
        find.text(RecoveryRoutes.noCodeAssistedMessage),
        findsOneWidget,
      );
    });

    testWidgets('"Recuperar mis datos" from the sheet opens the new flow', (
      tester,
    ) async {
      await reachCodeAsUnknown(tester);
      await _tapKey(tester, 'otp_no_code');

      await tester.tap(find.byKey(NoCodeSheet.recoverDataKey));
      await tester.pumpAndSettle();

      expect(find.text('Recupera tus datos de acceso'), findsOneWidget);
    });
  });

  testWidgets('"Recuperar mis datos" opens the new flow', (tester) async {
    await _pumpAtLogin(tester);
    await _tapKey(tester, 'login_forgot_password');

    await _tapKey(tester, 'recovery_recover_data');

    expect(find.text('Recupera tus datos de acceso'), findsOneWidget);
  });

  testWidgets('back on the new password asks before leaving', (tester) async {
    await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    await _sendAndVerify(tester);

    await _tapBack(tester);
    expect(find.text('¿Salir de la recuperación?'), findsOneWidget);
    await _tapKey(tester, 'recovery_exit_cancel');
    expect(find.text('Crea tu nueva clave'), findsOneWidget);

    // El atras del sistema pregunta igual que la flecha.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('¿Salir de la recuperación?'), findsOneWidget);
    await _tapKey(tester, 'recovery_exit_confirm');

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
  });

  testWidgets('system back on the password done screen goes to the login', (
    tester,
  ) async {
    final container = await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    await _sendAndVerify(tester);
    await _typePassword(tester, 'Abc_1235');
    expect(find.text('Contraseña actualizada'), findsOneWidget);

    // La clave ya cambio: volver a la clave nueva solo llevaria a "venció".
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    expect(container.read(passwordRecoveryFlowProvider).resetToken, isNull);
  });

  testWidgets('system back on an ended screen does its action', (
    tester,
  ) async {
    await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.expiredUser,
    );
    await _sendAndVerify(tester);
    await _typePassword(tester, 'Abc_1235');
    expect(find.text('Tu recuperación venció'), findsOneWidget);
    final refreshesBefore = _FakeCaptcha.refreshCount;

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Igual que "Comenzar de nuevo": la identificacion, con captcha nuevo.
    expect(find.byKey(const Key('recovery_search_button')), findsOneWidget);
    expect(_FakeCaptcha.refreshCount, greaterThan(refreshesBefore));
  });

  testWidgets('a repeated password stays on the new password', (tester) async {
    await _pumpAtLogin(tester);

    await _identifyForPassword(
      tester,
      FakePasswordRecoveryRepository.demoUser,
    );
    await _sendAndVerify(tester);
    await _typePassword(
      tester,
      FakePasswordRecoveryRepository.demoRepeatedPassword,
    );

    expect(
      find.text('La clave nueva no puede ser igual a la actual.'),
      findsOneWidget,
    );
    expect(find.text('Crea tu nueva clave'), findsOneWidget);
  });
}
