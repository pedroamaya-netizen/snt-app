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
import 'package:seniat/core/device/bcs_liveness_service.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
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
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/activation_case_view.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/onboarding/data/fake_new_person_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/presentation/identity_verification_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';
import 'package:seniat/features/onboarding/presentation/screens/activate_account_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/biometrics_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';
import 'package:seniat/features/recovery/data/simulated_account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/process_address_repository.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';
import 'package:seniat/features/welcome/presentation/screens/splash_screen.dart';

import '../../support/app_icon_finder.dart';
import '../../support/captcha_gate_on.dart';
import '../../support/fake_activation_entry_repository.dart';
import '../../support/fake_process_address_repository.dart';
import '../../support/fake_reactivation_repository.dart';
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

/// `/process` sin RIF o sin titular: el reparto prueba «Soy nuevo».
const _notFound = RecoveryRejected<ReactivationTicket>(
  RecoveryRejection.documentNotFound,
  'No existe un usuario registrado con esta cédula.',
);

/// La entrada unica (B-34) respondida con el proceso de la reactivacion: un
/// proceso abierto es una cuenta del portal y «ya completo» es una cuenta
/// activa, como decide el backend. Asi los recorridos de la reactivacion
/// siguen configurandose con [FakeReactivationRepository].
class _EntryOverReactivation implements ActivationEntryRepository {
  _EntryOverReactivation(this._process);

  final FakeReactivationRepository _process;

  @override
  Future<RecoveryReply<ActivationEntry>> open({
    required String serial,
    String? captchaToken,
  }) async {
    final reply = await _process.open(
      serial: serial,
      captchaToken: captchaToken,
    );
    return switch (reply) {
      RecoveryOk(:final value) => RecoveryOk(ActivationPortalAccount(value)),
      RecoveryRejected(reason: RecoveryRejection.alreadyActive) =>
        const RecoveryOk(ActivationAlreadyActive()),
      RecoveryRejected(:final reason, :final message) => RecoveryRejected(
        reason,
        message,
        captchaRequired: reply.captchaRequired,
      ),
      RecoveryFailed(:final failure) => RecoveryFailed(failure),
    };
  }
}

class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async {}
}

class _Emulator implements RuntimeEnvironmentService {
  @override
  Future<bool> isEmulator() async => true;

  @override
  Future<AppSignatureStatus> signatureStatus() async =>
      AppSignatureStatus.official;

  @override
  Future<Set<EnvironmentSignal>> environmentSignals() async => const {};
}

/// Camara de BCS que termina la captura sin abrir nada.
class _DoneBcs implements BcsLivenessService {
  @override
  Future<void> setColors(Color primary, Color onPrimary) async {}

  @override
  Future<BcsVerificationResult> verify(String transactionCode) async =>
      BcsVerificationResult.done;
}

/// SAIME que aprueba en la primera consulta, para los recorridos que no van
/// por el proceso.
class _ApprovingSaime implements IdentityVerificationRepository {
  static FaceVerification _face(String status, String result) =>
      FaceVerification(
        code: 'saime-code',
        status: FaceVerificationStatus.fromName(status),
        result: FaceVerificationResult.fromName(result),
        rawStatus: status,
        rawResult: result,
      );

  @override
  Future<Result<FaceVerification>> start(IdentityDocument document) async =>
      Success(_face('Created', 'None'));

  @override
  Future<Result<FaceVerification>> status(String code) async =>
      Success(_face('Closed', 'Verified'));
}

/// "Saltar verificación" que anota cada cedula forzada y responde [failure]
/// si lo hay.
class _RecordingBypass implements IdentityBypass {
  _RecordingBypass({this.failure});

  final Failure? failure;
  final forced = <String>[];

  @override
  Future<Result<bool>> forceVerified(String nationalId) async {
    forced.add(nationalId);
    final failure = this.failure;
    return failure == null ? const Success(true) : Error(failure);
  }

  /// Los tokens de recuperacion forzados.
  final forcedRecoveries = <String>[];

  @override
  Future<Result<bool>> forceRecoveryVerified(String sessionToken) async {
    forcedRecoveries.add(sessionToken);
    final failure = this.failure;
    return failure == null ? const Success(true) : Error(failure);
  }
}

class _NoSensor implements BiometricService {
  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.unsupported;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricCancelled();
}

/// Telefono con huella registrada.
class _Sensor implements BiometricService {
  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.available;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricConfirmed();
}

class _MockSignin extends Mock implements BiometricSignin {}

/// Ingreso biometrico que registra cualquier equipo.
_MockSignin _enrollingSignin() {
  final signin = _MockSignin();
  when(signin.canUnlock).thenAnswer((_) async => false);
  when(signin.record).thenAnswer((_) async => null);
  when(() => signin.keepOnlyFor(any())).thenAnswer((_) async {});
  when(() => signin.forgetFor(any())).thenAnswer((_) async {});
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

/// Una cedula que no tiene cuenta.
class _NoAccount extends SimulatedAccountRecoveryRepository {
  _NoAccount() : super(delay: Duration.zero);

  @override
  Future<RecoveryReply<RecoveredPerson?>> personFor(
    String serial, {
    required bool verifiedBySaime,
  }) async => const RecoveryOk(null);
}

/// Las escrituras de la cuenta como estan en dev desde 2026-11-11: el
/// correo y el telefono de tax-payer ya no existen; el domicilio si.
class _RetiredContactRoutes implements TaxpayerUpdateRepository {
  final List<String> calls = [];

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async => const Success(null);

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async {
    calls.add('address');
    return const Success(null);
  }
}

Future<ProviderContainer> _pumpAtLogin(
  WidgetTester tester, {
  SimulatedAccountRecoveryRepository? repository,
  FakeReactivationRepository? reactivation,
  FakeReactivationRepository? recovery,
  AuthRepository? auth,
  TaxpayerUpdateRepository? updates,
  IdentityBypass? bypass,
  BiometricService? biometrics,
  BiometricSignin? signin,
  NewPersonRepository? newPerson,
  ActivationEntryRepository? entry,
  bool withEntry = true,
  ProcessAddressRepository? processAddress,
  bool captchaOn = true,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      // Bienvenida ya vista: llegan al login desde el splash.
      deviceFlagsProvider.overrideWithValue(InMemoryDeviceFlags.welcomeSeen()),
      authRepositoryProvider.overrideWithValue(auth ?? _MockAuthRepository()),
      captchaProvider.overrideWith(_ReadyCaptcha.new),
      // Con el aviso encendido, como si el backend ya hubiera pedido el
      // captcha: los recorridos de estos tests lo escriben.
      if (captchaOn) captchaGateProvider.overrideWith(CaptchaGateOn.new),
      captchaRepositoryProvider.overrideWithValue(
        FakeCaptchaRepository(latency: Duration.zero),
      ),
      demoHelpersEnabledProvider.overrideWithValue(false),
      biometricServiceProvider.overrideWithValue(biometrics ?? _NoSensor()),
      biometricSigninProvider.overrideWithValue(signin ?? _enrollingSignin()),
      runtimeEnvironmentServiceProvider.overrideWithValue(_Emulator()),
      emulatorCedulaScanShortcutEnabledProvider.overrideWithValue(true),
      bcsLivenessServiceProvider.overrideWithValue(_DoneBcs()),
      identityVerificationRepositoryProvider.overrideWithValue(
        _ApprovingSaime(),
      ),
      if (bypass != null) identityBypassProvider.overrideWithValue(bypass),
      accountRecoveryRepositoryProvider.overrideWithValue(
        repository ?? SimulatedAccountRecoveryRepository(delay: Duration.zero),
      ),
      reactivationRepositoryProvider.overrideWithValue(reactivation),
      // Sin entrada es el camino de `USE_FAKE_AUTH`: la cadena de aperturas.
      activationEntryRepositoryProvider.overrideWithValue(
        !withEntry
            ? null
            : entry ??
                  (reactivation == null
                      ? null
                      : _EntryOverReactivation(reactivation)),
      ),
      // El domicilio del proceso anota en las llamadas de la reactivacion:
      // asi se ve su orden contra la clave y el cierre.
      processAddressRepositoryProvider.overrideWithValue(
        processAddress ??
            (reactivation == null
                ? null
                : FakeProcessAddressRepository(log: reactivation.calls)),
      ),
      newPersonRepositoryProvider.overrideWithValue(
        newPerson ?? FakeNewPersonRepository(latency: Duration.zero),
      ),
      identityRecoveryRepositoryProvider.overrideWithValue(recovery),
      taxpayerUpdateRepositoryProvider.overrideWithValue(
        updates ?? const DemoTaxpayerUpdateRepository(latency: Duration.zero),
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
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  return container;
}

/// Ruta de la pagina de arriba.
String _currentLocation(WidgetTester tester, ProviderContainer container) =>
    container
        .read(goRouterProvider)
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;

Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(EditableText));

Future<void> _tapKey(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Del login a «Activa tu cuenta» y de ahi, con la cedula [number], al
/// recorrido que toque. Con [captcha] escribe el codigo de la imagen.
Future<void> _activate(
  WidgetTester tester, {
  String number = '12345678',
  bool captcha = true,
}) async {
  if (find.byKey(const Key('activate_number')).evaluate().isEmpty) {
    await _tapKey(tester, 'login_create_account');
  }
  await tester.enterText(_field(const Key('activate_number')), number);
  if (captcha) {
    await tester.enterText(
      find.byKey(const Key('login_captcha_field')),
      'GYQ8JZ',
    );
  }
  await tester.pump();
  await _tapKey(tester, 'activate_continue');
}

/// De «Primero reactiva tu cuenta» de «Recuperar mis datos» a «Activa tu
/// cuenta».
Future<void> _toReactivation(WidgetTester tester) async {
  await _submitCedula(tester);
  await tester.tap(find.text('Reactivar mi cuenta'));
  await tester.pumpAndSettle();
}

/// Del login hasta enviar la cedula. Con [reactivating] entra por "Ya tenía
/// usuario del SENIAT".
Future<void> _submitCedula(
  WidgetTester tester, {
  bool reactivating = false,
}) async {
  if (reactivating) {
    // «Activa tu cuenta» abre el proceso y va directo al rostro.
    await _activate(tester);
    return;
  }
  await _tapKey(tester, 'login_forgot_info');
  expect(find.text('Recupera tus datos de acceso'), findsOneWidget);
  expect(find.text('Paso 1 de 5'), findsOneWidget);
  await _tapKey(tester, 'recover_data_start');

  await _tapKey(tester, 'cedula_manual_button');
  await tester.enterText(_field(const Key('cedula_number_field')), '12345678');
  await tester.enterText(
    find.byKey(const Key('login_captcha_field')),
    'GYQ8JZ',
  );
  await tester.pump();
  await _tapKey(tester, 'cedula_manual_continue');
}

/// Del login hasta "Es usted", escribiendo la cedula. Con [reactivating]
/// entra por "Ya tenía usuario del SENIAT".
Future<void> _toData(WidgetTester tester, {bool reactivating = false}) async {
  await _submitCedula(tester, reactivating: reactivating);

  expect(
    find.text(reactivating ? 'Confirma que eres tú' : 'Confirmación de datos'),
    findsOneWidget,
  );
  // «Activa tu cuenta» numera el rostro como su paso 1.
  expect(find.text('Paso ${reactivating ? 1 : 2} de 5'), findsOneWidget);
  await _tapKey(tester, 'liveness_start_button');
  await _settleCapture(tester);
}

/// La captura aprobada deja ver "Identidad validada" y sigue sola.
Future<void> _settleCapture(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

/// Escribe el codigo de demo y espera a que siga solo.
Future<void> _enterCode(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('otp_field')),
    SimulatedAccountRecoveryRepository.demoCode,
  );
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

/// Avanza el reloj de a 100 ms durante 6 s, con un cuadro en cada paso: deja
/// terminar las transiciones entre una espera de red y la siguiente.
Future<void> _pumpSteps(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _savePassword(WidgetTester tester) async {
  await tester.enterText(
    _field(const Key('recovery_new_password')),
    'Abc_1235',
  );
  await tester.enterText(
    _field(const Key('recovery_confirm_password')),
    'Abc_1235',
  );
  await tester.pump();
  final submit = find.byKey(const Key('recovery_password_submit'));
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  // La confirmacion no avanza sola: «Continuar». Si el cierre pidio otro
  // contacto, no aparece.
  final next = find.byKey(const Key('recovery_password_continue'));
  if (next.evaluate().isNotEmpty) {
    await tester.tap(next);
    await tester.pump();
  }
  // El formulario del domicilio se queda cargando sus catalogos: sin red en
  // el test, `pumpAndSettle` no terminaria.
  await tester.pump(const Duration(seconds: 1));
}

/// Confirma el domicilio por el formulario, sin los catalogos.
Future<void> _confirmAddress(WidgetTester tester) async {
  final form = tester.widget<AddressFormScreen>(find.byType(AddressFormScreen));
  String? error = 'sin responder';
  unawaited(
    form
        .onConfirm!(
          const FiscalAddress(roadName: '9 Corta'),
        )
        .then((value) => error = value),
  );
  await tester.pump(const Duration(milliseconds: 100));
  expect(error, isNull);
  form.onConfirmed!();
  // Un cuadro para montar la pagina nueva y otro para su transicion.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

String _loginNumber(WidgetTester tester) => tester
    .widget<EditableText>(_field(const Key('login_username_field')))
    .controller
    .text;

void main() {
  testWidgets('recorre todo el flujo hasta volver al login con su usuario', (
    tester,
  ) async {
    final container = await _pumpAtLogin(tester);

    await _toData(tester);
    expect(find.text('Hola Mariana'), findsOneWidget);
    expect(find.text('Paso 3 de 5'), findsOneWidget);
    // Su usuario de siempre, nunca el RIF.
    expect(find.text('msalas1985'), findsOneWidget);
    expect(find.text('V123456783'), findsNothing);
    expect(find.text('Confirmar mis datos'), findsOneWidget);

    await _tapKey(tester, 'recovered_continue');
    expect(find.text('Confirma tu correo'), findsOneWidget);
    expect(find.text('Uso otro correo'), findsOneWidget);
    expect(find.text('Demo: use 123456.'), findsOneWidget);

    await _enterCode(tester);
    expect(find.text('Confirma tu teléfono'), findsOneWidget);
    expect(find.text('Paso 4 de 5'), findsOneWidget);

    await _enterCode(tester);
    expect(find.text('Crea tu clave nueva'), findsOneWidget);
    expect(find.text('Paso 5 de 5'), findsOneWidget);
    expect(find.text('Guardar clave'), findsOneWidget);

    await _savePassword(tester);
    // Quien recupera ya hizo el onboarding: sin domicilio.
    expect(find.byType(AddressFormScreen), findsNothing);
    // Sin sensor, la biometria se salta sola, como pide el diseño.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.text('Tu cuenta está lista'), findsOneWidget);
    expect(find.text('Identidad verificada con el SAIME'), findsOneWidget);
    expect(find.text('Correo verificado'), findsOneWidget);
    expect(find.text('Teléfono verificado'), findsOneWidget);

    await _tapKey(tester, 'recover_data_finish');
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    // Vuelve con su usuario de siempre escrito, nunca con el RIF.
    expect(
      _loginNumber(tester),
      SimulatedAccountRecoveryRepository.demoUsername,
    );
    expect(container.read(accountRecoveryFlowProvider).person, isNull);
  });

  testWidgets('"Cambiar" vuelve a sus datos con "Actualizado"', (tester) async {
    final container = await _pumpAtLogin(tester);
    await _toData(tester);

    await _tapKey(tester, 'recovered_change_email');
    expect(find.text('¿Cuál es tu correo?'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'nuevo@correo.com');
    await tester.pump();
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    await _enterCode(tester);

    expect(find.text('Hola Mariana'), findsOneWidget);
    expect(find.text('nuevo@correo.com'), findsOneWidget);
    expect(find.text('Actualizado'), findsOneWidget);
    expect(find.byKey(const Key('recovered_change_email')), findsNothing);
    expect(
      container.read(accountRecoveryFlowProvider).nextChannel?.name,
      'sms',
    );
  });

  testWidgets('"Uso otro correo" sigue con el teléfono', (tester) async {
    await _pumpAtLogin(tester);
    await _toData(tester);
    await _tapKey(tester, 'recovered_continue');

    await tester.tap(find.text('Uso otro correo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'nuevo@correo.com');
    await tester.pump();
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    await _enterCode(tester);

    expect(find.text('Confirma tu teléfono'), findsOneWidget);
  });

  testWidgets('la flecha del código registrado vuelve a sus datos', (
    tester,
  ) async {
    await _pumpAtLogin(tester);
    await _toData(tester);
    await _tapKey(tester, 'recovered_continue');

    await tester.tap(findAppIcon(LucideIcons.chevronLeft).last);
    await tester.pumpAndSettle();

    expect(find.text('Hola Mariana'), findsOneWidget);
  });

  testWidgets('una cédula sin cuenta no sigue', (tester) async {
    await _pumpAtLogin(tester, repository: _NoAccount());
    await _toData(tester);

    expect(find.text('No encontramos tu cuenta'), findsOneWidget);
    expect(find.textContaining('dirígete al canal asistido'), findsOneWidget);

    await tester.tap(find.text('Volver al inicio de sesión'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
  });

  testWidgets('si el rostro no coincide ofrece reintentar, sin reclamo', (
    tester,
  ) async {
    final container = await _pumpAtLogin(tester);
    unawaited(
      container
          .read(goRouterProvider)
          .push(
            AccountRecoveryRoutes.livenessResultPath(LivenessOutcome.failed),
          ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Validación incorrecta'), findsOneWidget);
    expect(find.text('Intentar de nuevo'), findsOneWidget);
    // Sin servicio que reciba el reclamo: daba un numero de caso inventado.
    expect(find.text('Generar un reclamo'), findsNothing);
  });

  group('recuperación real (/api/recovery)', () {
    testWidgets('"Saltar verificación" fuerza la sesión sin la cámara', (
      tester,
    ) async {
      final recovery = FakeReactivationRepository();
      final bypass = _RecordingBypass();
      await _pumpAtLogin(tester, recovery: recovery, bypass: bypass);
      await _submitCedula(tester);

      expect(find.text('Confirmación de datos'), findsOneWidget);
      await _tapKey(tester, 'liveness_skip_button');
      await tester.pumpAndSettle();

      expect(find.text('Hola Ana'), findsOneWidget);
      // Con el token de la recuperacion y no con la cedula: su sesion no es
      // una fila de la inscripcion.
      expect(bypass.forcedRecoveries, ['process-1']);
      expect(bypass.forced, isEmpty);
      expect(recovery.calls, [
        'open:V-12345678:captcha-1',
        'identity:process-1',
      ]);
    });

    testWidgets('un fallo de "Saltar verificación" se muestra y no sigue', (
      tester,
    ) async {
      const message =
          'La recuperación no es válida o ya venció. Comience de nuevo.';
      await _pumpAtLogin(
        tester,
        recovery: FakeReactivationRepository(),
        bypass: _RecordingBypass(
          failure: const ValidationFailure(message: message),
        ),
      );
      await _submitCedula(tester);

      await _tapKey(tester, 'liveness_skip_button');
      await tester.pumpAndSettle();

      expect(find.text('Confirmación de datos'), findsOneWidget);
      expect(find.text(message), findsOneWidget);
    });

    testWidgets('sin la inscripción con identidad lleva a reactivar', (
      tester,
    ) async {
      final recovery = FakeReactivationRepository()
        ..openReply = const RecoveryRejected(
          RecoveryRejection.needsReactivation,
          'Para recuperar tus datos primero debes completar la inscripción '
          'con verificación de identidad.',
        );
      final container = await _pumpAtLogin(tester, recovery: recovery);
      await _submitCedula(tester);

      expect(find.text('Primero reactiva tu cuenta'), findsOneWidget);
      await tester.tap(find.text('Reactivar mi cuenta'));
      await tester.pumpAndSettle();

      // «Activa tu cuenta», como desde el login: sin intro ni escaneo viejos.
      expect(find.byType(ActivateAccountScreen), findsOneWidget);
      expect(find.text('Reactiva tu cuenta digital'), findsNothing);
      expect(_currentLocation(tester, container), Routes.activate);
    });

    testWidgets('"Volver al inicio de sesión" sale del recorrido', (
      tester,
    ) async {
      final recovery = FakeReactivationRepository()
        ..openReply = const RecoveryRejected(
          RecoveryRejection.needsReactivation,
          'Para recuperar tus datos primero debes completar la inscripción '
          'con verificación de identidad.',
        );
      await _pumpAtLogin(tester, recovery: recovery);
      await _submitCedula(tester);

      await tester.tap(find.text('Volver al inicio de sesión'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    });

    // El mismo arreglo que la reactivacion: el cierre de /api/recovery
    // tambien responde 409 si falta un contacto confirmado.
    testWidgets('si al cerrar falta un contacto, lo pide y vuelve a la clave', (
      tester,
    ) async {
      final recovery = FakeReactivationRepository()
        ..completeRepliesFirst = [
          const RecoveryRejected(
            RecoveryRejection.contactsPending,
            'Confirma tu correo electrónico y su teléfono antes de cambiar la '
            'clave.',
          ),
        ];
      final auth = _MockAuthRepository();
      when(() => auth.userFor(FakeReactivationRepository.tokens)).thenAnswer(
        (_) async => const Success(
          User(id: 7, username: 'V178555506', roles: [UserRole.contribuyente]),
        ),
      );
      await _pumpAtLogin(tester, recovery: recovery, auth: auth);

      await _toData(tester);
      await _tapKey(tester, 'recovered_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      expect(find.text('Crea tu clave nueva'), findsOneWidget);

      recovery.confirmedChannels = {RecoveryChannel.email};
      final before = recovery.calls.length;
      await _savePassword(tester);
      await tester.pumpAndSettle();

      expect(find.text('Confirma tu teléfono'), findsOneWidget);
      await _enterCode(tester);
      await _savePassword(tester);

      expect(recovery.calls.sublist(before), [
        'complete:process-1',
        'otp:email:ana@dominio.com',
        'otp:sms:+584141234567',
        'validate:verification-sms:123456',
        'complete:process-1',
      ]);
    });

    // Backend `1b3b9374` (2026-11-12): la identidad trae el usuario titular y
    // ya no el RIF.
    testWidgets('muestra su usuario y cierra sin RIF', (tester) async {
      final recovery = FakeReactivationRepository()
        ..identityReplies = const [
          RecoveryOk(
            IdentityConfirmed(
              RecoveredPerson(
                fullName: 'Ana Maria Perez Gil',
                rif: '',
                email: 'ana@dominio.com',
                phone: '+584141234567',
                username: 'Titular',
              ),
            ),
          ),
        ];
      final auth = _MockAuthRepository();
      when(() => auth.userFor(FakeReactivationRepository.tokens)).thenAnswer(
        (_) async => const Success(
          User(id: 7, username: 'Titular', roles: [UserRole.contribuyente]),
        ),
      );
      final updates = _RetiredContactRoutes();
      final container = await _pumpAtLogin(
        tester,
        recovery: recovery,
        auth: auth,
        updates: updates,
      );

      await _toData(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('recovered_username')),
          matching: find.text('Titular'),
        ),
        findsOneWidget,
      );
      await _tapKey(tester, 'recovered_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      await _savePassword(tester);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(recovery.calls.last, 'complete:process-1');
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
      // /api/recovery solo abre para quien ya hizo el onboarding: con la
      // sesion abierta sigue a la biometria sin pedir ni escribir el
      // domicilio.
      expect(find.byType(AddressFormScreen), findsNothing);
      expect(find.text('Tu cuenta está lista'), findsOneWidget);
      expect(updates.calls, isEmpty);
      // Sin RIF no se marca nada: un RIF vacio no es de nadie.
      expect(
        container.read(appPreferencesProvider).hasCompletedOnboarding(''),
        isFalse,
      );
    });

    testWidgets('el 404 muestra el texto neutro', (tester) async {
      final recovery = FakeReactivationRepository()
        ..openReply = const RecoveryRejected(
          RecoveryRejection.documentNotFound,
          'No se pudo iniciar la recuperación con los datos indicados.',
        );
      await _pumpAtLogin(tester, recovery: recovery);
      await _submitCedula(tester);

      expect(find.text('No encontramos tu cuenta'), findsOneWidget);
      expect(
        find.text(
          'No pudimos iniciar la recuperación con esta cédula. Verifícala o '
          'dirígete al canal asistido.',
        ),
        findsOneWidget,
      );
    });
  });

  group('reactivación ("Ya tenía usuario del SENIAT")', () {
    testWidgets('va contra el proceso y termina con la sesión abierta', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository();
      final auth = _MockAuthRepository();
      when(() => auth.userFor(FakeReactivationRepository.tokens)).thenAnswer(
        (_) async => const Success(
          User(id: 7, username: 'V178555506', roles: [UserRole.contribuyente]),
        ),
      );
      final container = await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        auth: auth,
      );

      await _toData(tester, reactivating: true);
      // «Tu cuenta», recien despues del rostro.
      expect(find.text('Ana, encontramos tu cuenta'), findsOneWidget);
      expect(find.text('Activa tu cuenta'), findsOneWidget);
      expect(find.text('Paso 1 de 5'), findsOneWidget);
      // El proceso de la prueba no devuelve el usuario: no se muestra ninguno.
      expect(find.text('Tu usuario'), findsNothing);

      await _tapKey(tester, 'activation_case_continue');
      // El codigo real no lleva la nota de la demo.
      expect(find.textContaining('Demo: use'), findsNothing);
      await _enterCode(tester);
      await _enterCode(tester);
      // B-36: el domicilio va antes de la clave, guardado con el proceso.
      expect(find.byType(AddressFormScreen), findsOneWidget);
      expect(find.text('Paso 4 de 5'), findsOneWidget);
      await _confirmAddress(tester);
      expect(find.text('Crea tu clave nueva'), findsOneWidget);
      expect(find.text('Paso 5 de 5'), findsOneWidget);
      expect(find.text('Guardar mi clave'), findsOneWidget);
      await _savePassword(tester);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(find.text('Tu cuenta está activa'), findsOneWidget);
      expect(
        find.text(
          'Ana, ya entras en la app y en el portal web con tu usuario y tu '
          'clave.',
        ),
        findsOneWidget,
      );
      for (final achievement in [
        'Identidad confirmada',
        'Correo y teléfono verificados',
        'Domicilio fiscal confirmado',
        'Clave nueva creada',
      ]) {
        expect(find.text(achievement), findsOneWidget, reason: achievement);
      }
      expect(reactivation.calls, [
        'open:V-12345678:captcha-1',
        // La captura crea la verificacion con la referencia del proceso y
        // pregunta la identidad, que ya trae a la persona.
        'face:V-12345678:N-ref-1',
        'identity:process-1',
        'otp:email:ana@dominio.com',
        'validate:verification-email:123456',
        'otp:sms:+584141234567',
        'validate:verification-sms:123456',
        // Precargado y guardado antes del cierre, con el token del proceso.
        'address:load:process-1',
        'address:save:process-1',
        'complete:process-1',
      ]);
      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.authenticated,
      );
      expect(
        container.read(accountRecoveryFlowProvider.notifier).hasSession,
        isTrue,
      );
    });

    testWidgets('la biometria registra el equipo con la clave que acaba de '
        'crear, sin pedirla', (tester) async {
      final reactivation = FakeReactivationRepository();
      final auth = _MockAuthRepository();
      when(() => auth.userFor(FakeReactivationRepository.tokens)).thenAnswer(
        (_) async => const Success(
          User(id: 7, username: 'V178555506', roles: [UserRole.contribuyente]),
        ),
      );
      final signin = _enrollingSignin();
      final container = await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        auth: auth,
        biometrics: _Sensor(),
        signin: signin,
      );

      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      await _confirmAddress(tester);
      await _savePassword(tester);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(BiometricsScreen), findsOneWidget);
      // La clave nueva desactivo en el backend el equipo de la cuenta: la
      // llave vieja se olvida ya, active o no la biometria (con «Ahora no»
      // el login ofreceria un enlace que el backend rechaza).
      verify(() => signin.forgetFor('V178555506')).called(1);
      final outcome = await tester.runAsync(
        () => tester
            .widget<BiometricsScreen>(find.byType(BiometricsScreen))
            .activate(),
      );

      expect(outcome, isA<BiometricEnrolled>());
      verify(
        () => signin.enroll(username: 'V178555506', password: 'Abc_1235'),
      ).called(1);
      expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
    });

    testWidgets('address retry does not close the process', (tester) async {
      const message = 'No pudimos guardar su domicilio. Intente de nuevo.';
      final reactivation = FakeReactivationRepository();
      final address = FakeProcessAddressRepository(log: reactivation.calls)
        ..saveReplies = [
          const RecoveryRejected(RecoveryRejection.addressRejected, message),
        ];
      await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        processAddress: address,
      );
      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);

      final form = tester.widget<AddressFormScreen>(
        find.byType(AddressFormScreen),
      );
      String? error;
      unawaited(
        form.onConfirm!(const FiscalAddress(roadName: '9 Corta')).then(
          (value) => error = value,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(error, message);
      expect(
        reactivation.calls.where((c) => c.startsWith('complete')),
        isEmpty,
      );

      // El mismo envio otra vez: ahora guarda y sigue a la clave.
      await _confirmAddress(tester);
      expect(find.text('Crea tu clave nueva'), findsOneWidget);
      expect(
        reactivation.calls.where((c) => c.startsWith('address:save')),
        hasLength(2),
      );
    });

    testWidgets('expired session on address returns to cedula', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository();
      final address = FakeProcessAddressRepository(log: reactivation.calls)
        ..saveReplies = [
          const RecoveryRejected(
            RecoveryRejection.sessionExpired,
            'La inscripción no es válida o ya venció. Comience de nuevo.',
          ),
        ];
      await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        processAddress: address,
      );
      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);

      final form = tester.widget<AddressFormScreen>(
        find.byType(AddressFormScreen),
      );
      unawaited(form.onConfirm!(const FiscalAddress(roadName: '9 Corta')));
      await tester.pumpAndSettle();

      expect(find.byType(ActivateAccountScreen), findsOneWidget);
      expect(find.text(AccountRecoveryFlow.expiredMessage), findsOneWidget);
    });

    testWidgets('prefill shows a loader until the address arrives', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository();
      final answer = Completer<RecoveryReply<FiscalAddress?>>();
      final address = FakeProcessAddressRepository(log: reactivation.calls)
        ..loadGate = answer;
      await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        processAddress: address,
      );
      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      // El cargador tiene una animacion sin fin: `pumpAndSettle` no
      // terminaria, asi que el segundo codigo avanza a pasos fijos.
      await tester.enterText(
        find.byKey(const Key('otp_field')),
        SimulatedAccountRecoveryRepository.demoCode,
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(find.text('Buscando tu domicilio'), findsOneWidget);
      expect(find.byType(AddressFormScreen), findsNothing);

      answer.complete(const RecoveryOk(FiscalAddress(roadName: 'MIRANDA')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Buscando tu domicilio'), findsNothing);
      expect(
        tester
            .widget<AddressFormScreen>(find.byType(AddressFormScreen))
            .address
            .roadName,
        'MIRANDA',
      );
    });

    testWidgets('expired session on prefill returns to cedula', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository();
      final address = FakeProcessAddressRepository(log: reactivation.calls)
        ..loadReply = const RecoveryRejected(
          RecoveryRejection.sessionExpired,
          'La inscripción no es válida o ya venció. Comience de nuevo.',
        );
      await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        processAddress: address,
      );
      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      await tester.pumpAndSettle();

      expect(find.byType(ActivateAccountScreen), findsOneWidget);
      expect(find.text(AccountRecoveryFlow.expiredMessage), findsOneWidget);
    });

    testWidgets('the address form opens prefilled', (tester) async {
      final reactivation = FakeReactivationRepository();
      final address = FakeProcessAddressRepository(log: reactivation.calls)
        ..current = const FiscalAddress(roadName: 'FRANCISCO DE MIRANDA');
      await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        processAddress: address,
      );
      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);

      expect(
        tester
            .widget<AddressFormScreen>(find.byType(AddressFormScreen))
            .address
            .roadName,
        'FRANCISCO DE MIRANDA',
      );
    });

    testWidgets('un correo cambiado no se reescribe tras el cierre', (
      tester,
    ) async {
      // El cierre del proceso ya guarda los contactos verificados (backend
      // 2f167f92). Volver a escribirlos con tax-payer da 404 desde
      // 2026-11-11 y dejaba a la persona trabada en "Cree su clave nueva".
      final auth = _MockAuthRepository();
      when(() => auth.userFor(FakeReactivationRepository.tokens)).thenAnswer(
        (_) async => const Success(
          User(id: 7, username: 'V178555506', roles: [UserRole.contribuyente]),
        ),
      );
      final updates = _RetiredContactRoutes();
      await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        auth: auth,
        updates: updates,
      );

      await _toData(tester, reactivating: true);
      // «Tu cuenta» no tiene «Cambiar»: el correo se cambia en su paso.
      await _tapKey(tester, 'activation_case_continue');
      await tester.tap(find.text('Uso otro correo'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(EditableText).first,
        'nuevo@correo.com',
      );
      await tester.pump();
      await tester.tap(find.text('Enviar código'));
      await tester.pumpAndSettle();
      await _enterCode(tester);
      await _enterCode(tester);
      await _confirmAddress(tester);
      expect(find.text('Crea tu clave nueva'), findsOneWidget);

      await _savePassword(tester);

      // Ni los contactos ni el domicilio se escriben con el JWT: el proceso
      // ya guardo los dos.
      expect(updates.calls, isEmpty);
    });

    // El codigo del proceso es de un solo intento. Escribir otro sin pedirlo
    // dejaba el correo confirmado solo en la app y el cierre respondia 409.
    testWidgets('tres intentos: reintenta con el mismo código y con el '
        'tercer error pide otro', (tester) async {
      final reactivation = FakeReactivationRepository()
        ..codeExpiresAt = DateTime.now().add(const Duration(minutes: 5))
        ..verifyReply = const RecoveryRejected(
          RecoveryRejection.wrongCode,
          'El código es incorrecto. Te quedan 2 intentos.',
          remainingAttempts: 2,
        );
      await _pumpAtLogin(tester, reactivation: reactivation);

      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      expect(find.text('Tienes 3 intentos.'), findsOneWidget);
      expect(find.byKey(const Key('otp_expiry')), findsOneWidget);
      expect(find.textContaining('Reenviar en'), findsOneWidget);

      await _enterCode(tester);
      expect(
        find.text('El código es incorrecto. Te quedan 2 intentos.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('otp_new_code_hint')), findsNothing);

      reactivation.verifyReply = const RecoveryRejected(
        RecoveryRejection.wrongCode,
        'El código es incorrecto y ya no te quedan intentos. Pide uno nuevo.',
        remainingAttempts: 0,
      );
      await _enterCode(tester);
      expect(find.byKey(const Key('otp_new_code_hint')), findsOneWidget);
      expect(
        reactivation.calls.where((call) => call.startsWith('validate')),
        hasLength(2),
      );

      // Con el codigo gastado no se puede volver a enviar.
      await _enterCode(tester);
      expect(find.text('Confirma tu correo'), findsOneWidget);
      expect(find.text('Confirma tu teléfono'), findsNothing);
      expect(
        reactivation.calls.where((call) => call.startsWith('validate')),
        hasLength(2),
      );
    });

    // El cierre responde 409 si el servidor no tiene los dos contactos
    // confirmados. La app vuelve a pedirlos: el correo que el servidor ya
    // tiene pasa solo y el teléfono pide su código.
    testWidgets('si al cerrar falta un contacto, lo pide y vuelve a la clave', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository()
        ..completeRepliesFirst = [
          const RecoveryRejected(
            RecoveryRejection.contactsPending,
            'Confirma tu correo y su teléfono antes de crear su clave.',
          ),
        ];
      final auth = _MockAuthRepository();
      when(() => auth.userFor(FakeReactivationRepository.tokens)).thenAnswer(
        (_) async => const Success(
          User(id: 7, username: 'V178555506', roles: [UserRole.contribuyente]),
        ),
      );
      await _pumpAtLogin(tester, reactivation: reactivation, auth: auth);

      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      await _confirmAddress(tester);
      expect(find.text('Crea tu clave nueva'), findsOneWidget);

      reactivation.confirmedChannels = {RecoveryChannel.email};
      final before = reactivation.calls.length;
      await _savePassword(tester);
      await tester.pumpAndSettle();

      expect(find.text('Confirma tu teléfono'), findsOneWidget);
      await _enterCode(tester);
      // El domicilio ya quedo guardado: no se pide otra vez.
      expect(find.text('Crea tu clave nueva'), findsOneWidget);
      await _savePassword(tester);

      expect(find.byType(AddressFormScreen), findsNothing);
      expect(reactivation.calls.sublist(before), [
        'complete:process-1',
        'otp:email:ana@dominio.com',
        'otp:sms:+584141234567',
        'validate:verification-sms:123456',
        'complete:process-1',
      ]);
    });

    // La pantalla del codigo ya se fue cuando el envio del telefono responde:
    // la secuencia no puede depender de su `context`.
    testWidgets('un envío lento tras el correo igual sigue al teléfono', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository()
        ..sendDelay = const Duration(seconds: 1);
      await _pumpAtLogin(tester, reactivation: reactivation);

      await _toData(tester, reactivating: true);
      final next = find.byKey(const Key('activation_case_continue'));
      await tester.ensureVisible(next);
      await tester.tap(next);
      await _pumpSteps(tester);
      expect(find.text('Confirma tu correo'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('otp_field')),
        SimulatedAccountRecoveryRepository.demoCode,
      );
      await _pumpSteps(tester);

      expect(find.text('Confirma tu teléfono'), findsOneWidget);
    });

    // La sesion del proceso vence a los 30 minutos. Seguir con su token no
    // sirve: se vuelve a la cedula, donde el captcha abre una nueva.
    testWidgets('si la sesión venció al pedir un código, vuelve a la cédula', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository();
      await _pumpAtLogin(tester, reactivation: reactivation);
      await _toData(tester, reactivating: true);

      reactivation.sendReply = const RecoveryRejected(
        RecoveryRejection.sessionExpired,
        'Su sesión venció. Comience de nuevo con su cédula.',
      );
      await _tapKey(tester, 'activation_case_continue');

      expect(find.byType(ActivateAccountScreen), findsOneWidget);
      expect(find.text(AccountRecoveryFlow.expiredMessage), findsOneWidget);
    });

    testWidgets('si la sesión venció al guardar la clave, vuelve a la cédula', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository()
        ..completeReply = const RecoveryRejected(
          RecoveryRejection.sessionExpired,
          'La inscripción no es válida o ya venció. Comience de nuevo.',
        );
      await _pumpAtLogin(tester, reactivation: reactivation);
      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      await _confirmAddress(tester);

      await _savePassword(tester);
      await tester.pumpAndSettle();

      expect(find.byType(ActivateAccountScreen), findsOneWidget);
      expect(find.text(AccountRecoveryFlow.expiredMessage), findsOneWidget);
    });

    testWidgets('clave creada sin sesión vuelve al login', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository()
        ..completeReply = const RecoveryOk<AuthTokens?>(null);
      final container = await _pumpAtLogin(tester, reactivation: reactivation);

      await _toData(tester, reactivating: true);
      await _tapKey(tester, 'activation_case_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      await _confirmAddress(tester);
      await _savePassword(tester);
      await tester.pumpAndSettle();

      // Sin sesion no hay huella: directo al final. El domicilio ya quedo
      // guardado antes de la clave (B-36), asi que se da por confirmado.
      expect(find.text('Tu cuenta está activa'), findsOneWidget);
      expect(find.text('Domicilio fiscal confirmado'), findsOneWidget);
      await _tapKey(tester, 'recover_data_finish');
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
      expect(_loginNumber(tester), isEmpty);
      expect(container.read(accountRecoveryFlowProvider).person, isNull);
    });

    testWidgets('una cuenta ya reactivada lleva al inicio de sesión', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository()
        ..openReply = const RecoveryRejected(
          RecoveryRejection.alreadyActive,
          'Usted ya completó este proceso. Inicie sesión con su usuario y '
          'clave.',
        );
      await _pumpAtLogin(tester, reactivation: reactivation);
      await _submitCedula(tester, reactivating: true);

      expect(find.text('Tu cuenta ya está activa'), findsOneWidget);
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    });

    testWidgets('una cuenta ya reactivada puede recuperar sus datos', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository()
        ..openReply = const RecoveryRejected(
          RecoveryRejection.alreadyActive,
          'Usted ya completó este proceso. Inicie sesión con su usuario y '
          'clave.',
        );
      final container = await _pumpAtLogin(
        tester,
        reactivation: reactivation,
      );
      await _submitCedula(tester, reactivating: true);

      await tester.tap(find.text('Recuperar mis datos de acceso'));
      await tester.pumpAndSettle();

      expect(find.text('Recupera tus datos de acceso'), findsOneWidget);
      expect(container.read(accountRecoveryFlowProvider).reactivating, isFalse);
    });

    testWidgets('un rostro rechazado no deja seguir', (tester) async {
      final reactivation = FakeReactivationRepository()
        ..identityReplies = const [
          RecoveryOk(
            IdentityRejected(
              'La verificación de identidad no fue satisfactoria. Comience '
              'de nuevo.',
            ),
          ),
        ];
      await _pumpAtLogin(tester, reactivation: reactivation);
      await _toData(tester, reactivating: true);

      expect(find.text('Ana, encontramos tu cuenta'), findsNothing);
      expect(find.byType(LivenessFailureView), findsOneWidget);
    });

    testWidgets('"Saltar verificación" fuerza la identidad sin la cámara', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository();
      final bypass = _RecordingBypass();
      await _pumpAtLogin(tester, reactivation: reactivation, bypass: bypass);
      await _submitCedula(tester, reactivating: true);

      expect(find.text('Confirma que eres tú'), findsOneWidget);
      await _tapKey(tester, 'liveness_skip_button');
      await tester.pumpAndSettle();

      expect(find.text('Ana, encontramos tu cuenta'), findsOneWidget);
      expect(bypass.forced, ['V-12345678']);
      // Sin camara: no se crea la verificacion facial, y la identidad se
      // confirma contra el proceso para traer los datos del padron.
      expect(reactivation.calls, [
        'open:V-12345678:captcha-1',
        'identity:process-1',
      ]);
    });

    testWidgets('un fallo de "Saltar verificación" se muestra y no sigue', (
      tester,
    ) async {
      const message = 'No existe una inscripción en proceso para esa cédula.';
      final reactivation = FakeReactivationRepository();
      await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        bypass: _RecordingBypass(
          failure: const NotFoundFailure(message: message),
        ),
      );
      await _submitCedula(tester, reactivating: true);

      await _tapKey(tester, 'liveness_skip_button');
      await tester.pumpAndSettle();

      expect(find.text('Confirma que eres tú'), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(reactivation.calls, ['open:V-12345678:captcha-1']);
    });

    testWidgets('tras pasar a reactivar, la flecha vuelve al login', (
      tester,
    ) async {
      final recovery = FakeReactivationRepository()
        ..openReply = const RecoveryRejected(
          RecoveryRejection.needsReactivation,
          'Para recuperar tus datos primero debes completar la inscripción '
          'con verificación de identidad.',
        );
      await _pumpAtLogin(tester, recovery: recovery);
      await _toReactivation(tester);
      expect(find.byType(ActivateAccountScreen), findsOneWidget);

      await tester.tap(findAppIcon(LucideIcons.chevronLeft).last);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    });

    testWidgets('recuperar después ya no muestra la reactivación', (
      tester,
    ) async {
      final container = await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
      );
      await _activate(tester);
      expect(find.text('Confirma que eres tú'), findsOneWidget);

      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();
      container.read(goRouterProvider).pop();
      await tester.pumpAndSettle();

      await _tapKey(tester, 'login_forgot_info');
      expect(find.text('Recupera tus datos de acceso'), findsOneWidget);
      expect(find.text('Recuperación de datos'), findsOneWidget);
    });
  });

  group('Activa tu cuenta', () {
    testWidgets('portal entry goes to liveness', (tester) async {
      final reactivation = FakeReactivationRepository();
      final entry = FakeActivationEntryRepository();
      final newPerson = FakeNewPersonRepository(latency: Duration.zero);
      await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        entry: entry,
        newPerson: newPerson,
      );
      await _activate(tester, number: '10000001');

      expect(find.text('Confirma que eres tú'), findsOneWidget);
      expect(entry.calls, ['entry:V-10000001:captcha-1']);
      expect(reactivation.calls, isEmpty, reason: 'una sola apertura');
      expect(newPerson.calls, isEmpty);
    });

    testWidgets('already active entry shows Tu cuenta ya está activa', (
      tester,
    ) async {
      final entry = FakeActivationEntryRepository()
        ..reply = const RecoveryOk(ActivationAlreadyActive());
      await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        entry: entry,
      );
      await _activate(tester, number: '10000005');

      expect(find.text('Tu cuenta ya está activa'), findsOneWidget);
      expect(
        find.text(
          'Entra con tu usuario y tu clave. Son los mismos de la app y del '
          'portal web.',
        ),
        findsOneWidget,
      );
      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(find.text('Recuperar mis datos de acceso'), findsOneWidget);
      expect(find.textContaining('Ana'), findsNothing);
    });

    testWidgets('new person entry adopts the session without opening again', (
      tester,
    ) async {
      final entry = FakeActivationEntryRepository()
        ..reply = FakeActivationEntryRepository.newPerson;
      final newPerson = FakeNewPersonRepository(latency: Duration.zero);
      final container = await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        entry: entry,
        newPerson: newPerson,
      );
      await _activate(tester, number: '10000002');

      expect(
        _currentLocation(tester, container),
        OnboardingRoutes.pathFor(
          OnboardingRoutes.liveness,
          AccountSituation.newUser,
        ),
      );
      expect(entry.calls, ['entry:V-10000002:captcha-1']);
      expect(newPerson.calls, isEmpty, reason: 'la entrada ya lo abrio');
      final onboarding = container.read(onboardingProvider);
      expect(onboarding.onboardingSession?.token, 'np-token-1');
      expect(onboarding.situation, AccountSituation.newUser);
    });

    testWidgets('recovering from already active returns the username to '
        'the login', (tester) async {
      final entry = FakeActivationEntryRepository()
        ..reply = const RecoveryOk(ActivationAlreadyActive());
      await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        entry: entry,
      );
      await _activate(tester);
      await tester.tap(find.text('Recuperar mis datos de acceso'));
      await tester.pumpAndSettle();
      expect(find.text('Recupera tus datos de acceso'), findsOneWidget);

      // «Recuperar mis datos», simulado, de punta a punta.
      await _tapKey(tester, 'recover_data_start');
      await _tapKey(tester, 'cedula_manual_button');
      await tester.enterText(
        _field(const Key('cedula_number_field')),
        '12345678',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'GYQ8JZ',
      );
      await tester.pump();
      await _tapKey(tester, 'cedula_manual_continue');
      await _tapKey(tester, 'liveness_start_button');
      await _settleCapture(tester);
      await _tapKey(tester, 'recovered_continue');
      await _enterCode(tester);
      await _enterCode(tester);
      await _savePassword(tester);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await _tapKey(tester, 'recover_data_finish');

      // Vuelve al login, no a la cedula de «Activa tu cuenta», con su
      // usuario escrito.
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
      expect(find.byType(ActivateAccountScreen), findsNothing);
      expect(
        _loginNumber(tester),
        SimulatedAccountRecoveryRepository.demoUsername,
      );
    });

    testWidgets('in registry entry shows the without RIF screen', (
      tester,
    ) async {
      final entry = FakeActivationEntryRepository()
        ..reply = const RecoveryOk(ActivationInRegistryWithoutRif());
      await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        entry: entry,
      );
      await _activate(tester, number: '10000007');

      expect(find.text('Tu cédula ya está en el SENIAT'), findsOneWidget);

      await _tapKey(tester, 'cedula_without_rif_done');

      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    });

    testWidgets('entry error stays on the cedula', (tester) async {
      const message = 'Hay una inscripción en curso para esta cédula.';
      final entry = FakeActivationEntryRepository()
        ..reply = const RecoveryRejected(
          RecoveryRejection.processBusy,
          message,
        );
      final container = await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        entry: entry,
      );
      await _activate(tester, number: '10000001');

      expect(find.text(message), findsOneWidget);
      // No es del captcha ni de la cedula: va al aviso sobre el boton.
      expect(find.byKey(const Key('activate_error')), findsOneWidget);
      expect(_currentLocation(tester, container), Routes.activate);
    });

    testWidgets('an invalid document shows under the cedula', (tester) async {
      const message = 'El documento de identificación no es válido.';
      final entry = FakeActivationEntryRepository()
        ..reply = const RecoveryRejected(
          RecoveryRejection.invalidDocument,
          message,
        );
      await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        entry: entry,
      );
      await _activate(tester, number: '10000001');

      expect(
        tester
            .widget<DocumentNumberField>(find.byType(DocumentNumberField))
            .errorText,
        message,
      );
      expect(find.byKey(const Key('activate_error')), findsNothing);
    });

    testWidgets('without entry the fake chain opens new person', (
      tester,
    ) async {
      final reactivation = FakeReactivationRepository()..openReply = _notFound;
      final newPerson = FakeNewPersonRepository(latency: Duration.zero);
      final container = await _pumpAtLogin(
        tester,
        reactivation: reactivation,
        newPerson: newPerson,
        withEntry: false,
        captchaOn: false,
      );
      await _activate(tester, number: '10000002', captcha: false);

      expect(
        _currentLocation(tester, container),
        OnboardingRoutes.pathFor(
          OnboardingRoutes.liveness,
          AccountSituation.newUser,
        ),
      );
      expect(reactivation.calls, ['open:V-10000002:null']);
      expect(newPerson.calls, ['open:V-10000002']);
    });

    testWidgets('back from Tu cuenta returns to activate', (tester) async {
      final container = await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
      );
      await _toData(tester, reactivating: true);
      expect(find.text('Ana, encontramos tu cuenta'), findsOneWidget);

      await tester.tap(findAppIcon(LucideIcons.chevronLeft).last);
      await tester.pumpAndSettle();

      // Como el diseno (`nav.atras("activar")`): el rostro ya se gasto.
      expect(_currentLocation(tester, container), Routes.activate);
    });

    testWidgets('back from Tu cuenta of a new person returns to activate', (
      tester,
    ) async {
      final entry = FakeActivationEntryRepository()
        ..reply = FakeActivationEntryRepository.newPerson;
      final container = await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
        entry: entry,
        bypass: _RecordingBypass(),
      );
      await _activate(tester, number: '10000002');
      await tester.pumpAndSettle();
      final skip = find.byKey(const Key('liveness_skip_button'));
      await tester.ensureVisible(skip);
      await tester.tap(skip);
      await tester.pumpAndSettle();
      expect(find.byType(ActivationCaseView), findsOneWidget);

      await tester.tap(findAppIcon(LucideIcons.chevronLeft).last);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.activate);
    });

    testWidgets('back from liveness returns to activate', (tester) async {
      final container = await _pumpAtLogin(
        tester,
        reactivation: FakeReactivationRepository(),
      );
      await _activate(tester, number: '10000001');
      expect(find.text('Confirma que eres tú'), findsOneWidget);

      await tester.tap(findAppIcon(LucideIcons.chevronLeft).last);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.activate);
      expect(find.text('10000001'), findsOneWidget);
    });
  });

  test('las rutas del flujo son publicas', () {
    expect(Routes.isPublic(AccountRecoveryRoutes.data), isTrue);
    expect(Routes.isPublic(AccountRecoveryRoutes.done), isTrue);
  });
}
