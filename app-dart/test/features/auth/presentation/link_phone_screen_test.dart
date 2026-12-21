import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/saved_rif_fetcher.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/biometric_password_sheet.dart';
import 'package:seniat/features/auth/presentation/screens/link_phone_screen.dart';

import '../../../support/fake_runtime_environment.dart';
import '../../../support/in_memory_secure_storage.dart';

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
  late _MockSignin signin;
  late InMemorySecureStorage storage;
  late FakeRuntimeEnvironment runtime;

  setUp(() {
    runtime = FakeRuntimeEnvironment();
    signin = _MockSignin();
    storage = InMemorySecureStorage();
  });

  Future<ProviderContainer> pumpLinkPhone(
    WidgetTester tester, {
    required VoidCallback onFinished,
    bool otherDevice = false,
    bool invoicingEnabled = false,
    String? heldPassword = 'Clave1*',
  }) async {
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        biometricSigninProvider.overrideWithValue(signin),
        biometricServiceProvider.overrideWithValue(_AvailableBiometrics()),
        savedRifFetcherProvider.overrideWithValue(
          (_) async => const Success({'taxId': 'V-12345678-3'}),
        ),
        sessionUsernameProvider.overrideWithValue('msalas1985'),
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        environmentPrompterProvider.overrideWithValue(
          FakeEnvironmentPrompter(),
        ),
      ],
    );
    addTearDown(container.dispose);
    if (heldPassword != null) {
      container.read(pendingBiometricPasswordProvider).hold(heldPassword);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: LinkPhoneScreen(
            otherDevice: otherDevice,
            invoicingEnabled: invoicingEnabled,
            onFinished: onFinished,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'activa con la clave retenida sin pedirla de nuevo y guarda RIF',
    (
      tester,
    ) async {
      when(
        () => signin.enroll(username: 'msalas1985', password: 'Clave1*'),
      ).thenAnswer(
        (_) async => BiometricEnrolled(
          BiometricCredential(
            id: 'c1',
            blocked: false,
            createdAt: DateTime(2026),
          ),
        ),
      );
      var finished = 0;
      final container = await pumpLinkPhone(
        tester,
        onFinished: () => finished++,
      );

      expect(
        find.textContaining('¿Quieres entrar con tu'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('link_phone_activate')));
      await tester.pump();
      expect(find.text('Teléfono vinculado'), findsOneWidget);
      expect(
        await container.read(phoneLinkStoreProvider).savedReceipt('msalas1985'),
        isNotNull,
      );

      await tester.pump(LinkPhoneScreen.linkedFor);
      expect(finished, 1);
    },
  );

  testWidgets('«Ahora no» vincula el telefono sin biometria y sale', (
    tester,
  ) async {
    var finished = 0;
    final container = await pumpLinkPhone(
      tester,
      onFinished: () => finished++,
    );

    expect(
      find.text(
        'Tu huella se queda en tu teléfono: el SENIAT no la recibe '
        'ni la guarda.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('link_phone_skip')));
    await tester.pumpAndSettle();

    expect(finished, 1);
    expect(
      await container.read(phoneLinkStoreProvider).passwordLinkedUser(),
      'msalas1985',
    );
    // La clave retenida no queda en memoria.
    expect(container.read(pendingBiometricPasswordProvider).take(), isNull);
    verifyNever(
      () => signin.enroll(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    );
  });

  testWidgets('con facturacion, dice que abre Facturación y Mi RIF', (
    tester,
  ) async {
    await pumpLinkPhone(tester, onFinished: () {}, invoicingEnabled: true);

    expect(find.textContaining('Facturación y Mi RIF'), findsOneWidget);
  });

  testWidgets('si cancela la biometria se queda y conserva la clave retenida', (
    tester,
  ) async {
    when(
      () => signin.enroll(username: 'msalas1985', password: 'Clave1*'),
    ).thenAnswer((_) async => const BiometricEnrollCancelled());
    var finished = 0;
    final container = await pumpLinkPhone(
      tester,
      onFinished: () => finished++,
    );

    await tester.tap(find.byKey(const Key('link_phone_activate')));
    await tester.pumpAndSettle();

    expect(finished, 0);
    expect(find.text('Teléfono vinculado'), findsNothing);
    expect(
      container.read(pendingBiometricPasswordProvider).take(),
      'Clave1*',
    );
  });

  testWidgets('sin biometria disponible termina para no bloquear al usuario', (
    tester,
  ) async {
    when(
      () => signin.enroll(username: 'msalas1985', password: 'Clave1*'),
    ).thenAnswer((_) async => const BiometricEnrollUnavailable());
    var finished = 0;
    await pumpLinkPhone(tester, onFinished: () => finished++);

    await tester.tap(find.byKey(const Key('link_phone_activate')));
    await tester.pumpAndSettle();

    expect(finished, 1);
  });

  testWidgets('un rechazo muestra el error y permite reintentar', (
    tester,
  ) async {
    when(
      () => signin.enroll(username: 'msalas1985', password: 'Clave1*'),
    ).thenAnswer(
      (_) async => const BiometricEnrollRejected(
        ServerFailure(statusCode: 503, message: 'Intenta de nuevo.'),
      ),
    );
    var finished = 0;
    await pumpLinkPhone(
      tester,
      otherDevice: true,
      onFinished: () => finished++,
    );

    expect(find.byKey(const Key('link_phone_other_device')), findsOneWidget);
    await tester.tap(find.byKey(const Key('link_phone_activate')));
    await tester.pumpAndSettle();

    expect(finished, 0);
    expect(find.byKey(const Key('link_phone_error')), findsOneWidget);
    expect(find.text('Intenta de nuevo.'), findsOneWidget);
  });

  testWidgets('con el freno de la clave apaga Activar y deja «Ahora no»', (
    tester,
  ) async {
    storage.values[CurrentPasswordLockout.storageKey] = jsonEncode({
      'msalas1985': DateTime.now()
          .add(const Duration(minutes: 30))
          .toUtc()
          .toIso8601String(),
    });
    var finished = 0;
    final container = await pumpLinkPhone(
      tester,
      onFinished: () => finished++,
    );

    expect(
      find.byKey(const Key('current_password_lock_banner')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<AppButton>(find.byKey(const Key('link_phone_activate')))
          .onPressed,
      isNull,
    );
    // La alerta del freno empuja el boton bajo el borde de 800x600.
    await tester.ensureVisible(find.byKey(const Key('link_phone_skip')));
    await tester.tap(find.byKey(const Key('link_phone_skip')));
    await tester.pumpAndSettle();
    expect(finished, 1);
    verifyNever(
      () => signin.enroll(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    );
    // Desmonta antes del tearDown: el aviso y el freno tienen timers.
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });

  testWidgets(
    'tras un fallo de la biometria, «Ahora no» no deja a la persona '
    'atrapada (Android de QA, 2026-11-30)',
    (tester) async {
      when(
        () => signin.enroll(username: 'msalas1985', password: 'Clave1*'),
      ).thenAnswer(
        (_) async => const BiometricEnrollRejected(
          UnknownFailure(
            message:
                'No pudimos usar la biometría de este teléfono. Intenta de '
                'nuevo.',
          ),
        ),
      );
      var finished = 0;
      await pumpLinkPhone(tester, onFinished: () => finished++);

      await tester.tap(find.byKey(const Key('link_phone_activate')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('link_phone_error')), findsOneWidget);
      expect(finished, 0);

      await tester.tap(find.byKey(const Key('link_phone_skip')));
      await tester.pumpAndSettle();
      expect(finished, 1);
    },
  );

  testWidgets('con el chequeo frenado no activa y deja libre el boton', (
    tester,
  ) async {
    runtime.signals = {EnvironmentSignal.hooking};
    var finished = 0;
    final container = await pumpLinkPhone(
      tester,
      onFinished: () => finished++,
    );

    await tester.tap(find.byKey(const Key('link_phone_activate')));
    await tester.pumpAndSettle();

    verifyNever(
      () => signin.enroll(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    );
    expect(finished, 0);
    expect(
      container.read(pendingBiometricPasswordProvider).take(),
      'Clave1*',
    );
    final button = tester.widget<AppButton>(
      find.byKey(const Key('link_phone_activate')),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('un doble toque durante el chequeo activa una sola vez', (
    tester,
  ) async {
    when(
      () => signin.enroll(username: 'msalas1985', password: 'Clave1*'),
    ).thenAnswer(
      (_) async => BiometricEnrolled(
        BiometricCredential(
          id: 'c1',
          blocked: false,
          createdAt: DateTime(2026),
        ),
      ),
    );
    runtime.gate = Completer<void>();
    await pumpLinkPhone(tester, onFinished: () {});

    await tester.tap(find.byKey(const Key('link_phone_activate')));
    await tester.pump();
    // Con el chequeo en vuelo el boton ya esta ocupado.
    expect(
      tester
          .widget<AppButton>(find.byKey(const Key('link_phone_activate')))
          .onPressed,
      isNull,
    );
    await tester.tap(
      find.byKey(const Key('link_phone_activate')),
      warnIfMissed: false,
    );
    await tester.pump();
    runtime.gate!.complete();
    await tester.pump();
    // El segundo toque no abrio la hoja de la clave.
    expect(find.text(BiometricPasswordSheet.title), findsNothing);
    await tester.pump(LinkPhoneScreen.linkedFor);

    verify(
      () => signin.enroll(username: 'msalas1985', password: 'Clave1*'),
    ).called(1);
  });
}
