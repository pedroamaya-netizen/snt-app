import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/bootstrap.dart';
import 'package:seniat/core/device/device_key_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/company_activation_gate.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/router/app_router.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/storage/install_guard.dart';
import 'package:seniat/features/auth/presentation/auth_profile_switcher.dart';

import 'support/in_memory_device_flags.dart';
import 'support/in_memory_secure_storage.dart';

void main() {
  group('SeniatApp', () {
    testWidgets('monta el router y mantiene el tema claro', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(
        tester.platformDispatcher.clearPlatformBrightnessTestValue,
      );

      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          // Bienvenida ya vista: llegan al login desde el splash.
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionControllerProvider).restore();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SeniatApp(),
        ),
      );
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme, isNotNull);
      expect(app.themeMode, ThemeMode.light);
      expect(
        Theme.of(tester.element(find.byType(Navigator).first)).brightness,
        Brightness.light,
      );
      expect(app.routerConfig, isNotNull, reason: 'usa MaterialApp.router');
    });

    testWidgets('habla espanol aunque el telefono este en ingles', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          // Bienvenida ya vista: llegan al login desde el splash.
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionControllerProvider).restore();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SeniatApp(),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(Navigator).first);
      expect(Localizations.localeOf(context), const Locale('es', 'VE'));
      // Lo que usa el calendario: si esto sale en ingles, el selector de
      // fecha tambien.
      final material = MaterialLocalizations.of(context);
      expect(material.cancelButtonLabel, 'Cancelar');
      expect(material.formatMonthYear(DateTime(1990, 7)), 'julio de 1990');
    });

    testWidgets('escucha los toques de notificaciones desde el arranque', (
      tester,
    ) async {
      // Si nadie creara el navegador de push, una notificacion tocada con la
      // app en segundo plano no llevaria a ningun lado, sin ningun error.
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          // Bienvenida ya vista: llegan al login desde el splash.
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionControllerProvider).restore();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SeniatApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.exists(pushNavigatorProvider), isTrue);
    });
  });

  group('appOverrides', () {
    test('cablea el cambio de perfil con auth', () {
      final container = ProviderContainer(
        overrides: [
          ...appOverrides(),
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          // Bienvenida ya vista: llegan al login desde el splash.
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(
        container.read(profileSwitcherProvider),
        isA<AuthProfileSwitcher>(),
      );
      // Sin esto nadie podria entrar a una empresa.
      expect(
        container.read(companyActivationGateProvider),
        isNot(isA<UnwiredCompanyActivationGate>()),
      );
    });
  });

  group('appOverrides con el router real', () {
    testWidgets('el prompter abre la hoja en el Navigator del router que lee '
        'el entorno en su redirect, sin ciclo de providers', (tester) async {
      // goRouter lee environmentCheck en el redirect; environmentCheck lee
      // el prompter; el prompter lee goRouter. Riverpod 3 no puede
      // rechazar ese recorrido.
      final runtime = _FakeRuntime(AppSignatureStatus.official);
      final container = ProviderContainer(
        overrides: [
          ...appOverrides(),
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
          runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
          isProdBuildProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionControllerProvider).restore();
      await container.read(appPreferencesProvider).restore();
      await resolveEnvironment(container);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SeniatApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = container.read(goRouterProvider);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        Routes.login,
      );

      // Frida aparece con el login a la vista.
      runtime.signals = {EnvironmentSignal.hooking};
      final allowed = container
          .read(environmentCheckProvider.notifier)
          .checkBeforeSensitive();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Uno en la hoja y otro en la tarjeta del login, que observa el
      // entorno.
      expect(
        find.text('No podemos continuar en este teléfono'),
        findsNWidgets(2),
      );
      expect(find.text('Entendido'), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(await allowed, isFalse);

      // El redirect lee el bloqueo en el siguiente go.
      router.go(Routes.activate);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        Routes.unsafeEnvironment,
      );
    });
  });

  group('installGuardFor', () {
    test('a reinstall wipes the keychain session and the device key', () async {
      final storage = InMemorySecureStorage()
        ..values['auth.access_token'] = 'old-session';
      final flags = InMemoryDeviceFlags();
      final keys = _MockDeviceKeys();
      when(keys.deleteKey).thenAnswer((_) async {});
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          deviceFlagsProvider.overrideWithValue(flags),
          deviceKeyServiceProvider.overrideWithValue(keys),
        ],
      );
      addTearDown(container.dispose);

      await installGuardFor(container).run();

      expect(storage.values, isEmpty);
      verify(keys.deleteKey).called(1);
      expect(flags.values[InstallGuard.installedKey], isTrue);
    });

    test('an update that saw the welcome keeps the session', () async {
      final storage = InMemorySecureStorage()
        ..values['auth.access_token'] = 'session';
      final keys = _MockDeviceKeys();
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
          deviceKeyServiceProvider.overrideWithValue(keys),
        ],
      );
      addTearDown(container.dispose);

      await installGuardFor(container).run();

      expect(storage.values, {'auth.access_token': 'session'});
      verifyNever(keys.deleteKey);
    });
  });

  group('resolveAppSignature', () {
    ProviderContainer containerWith(RuntimeEnvironmentService service) {
      final container = ProviderContainer(
        overrides: [
          runtimeEnvironmentServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('guarda el veredicto del servicio', () async {
      final container = containerWith(
        _FakeRuntime(AppSignatureStatus.unofficial),
      );

      await resolveAppSignature(container);

      expect(
        container.read(appSignatureProvider),
        AppSignatureStatus.unofficial,
      );
    });

    test('si el servicio lanza, queda en unknown', () async {
      final container = containerWith(_FakeRuntime(null));

      await resolveAppSignature(container);

      expect(
        container.read(appSignatureProvider),
        AppSignatureStatus.unknown,
      );
    });
  });

  group('resolveEnvironment', () {
    test('guarda el bloqueo del servicio', () async {
      final container = ProviderContainer(
        overrides: [
          runtimeEnvironmentServiceProvider.overrideWithValue(
            _FakeRuntime(
              AppSignatureStatus.official,
              signals: {EnvironmentSignal.hooking},
            ),
          ),
          isProdBuildProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      await resolveEnvironment(container);

      expect(container.read(environmentCheckProvider).blocks, isTrue);
    });

    test('si el servicio lanza, queda limpio', () async {
      final container = ProviderContainer(
        overrides: [
          runtimeEnvironmentServiceProvider.overrideWithValue(
            _FakeRuntime(null, signalsThrow: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      await resolveEnvironment(container);

      expect(
        container.read(environmentCheckProvider).verdict,
        const EnvironmentClear(),
      );
    });
  });
}

/// Servicio de entorno que responde [status] o lanza si es nulo.
class _FakeRuntime implements RuntimeEnvironmentService {
  _FakeRuntime(
    this.status, {
    this.signals = const {},
    this.signalsThrow = false,
  });

  final AppSignatureStatus? status;
  Set<EnvironmentSignal> signals;
  final bool signalsThrow;

  @override
  Future<bool> isEmulator() async => false;

  @override
  Future<AppSignatureStatus> signatureStatus() async =>
      status ?? (throw PlatformException(code: 'boom'));

  @override
  Future<Set<EnvironmentSignal>> environmentSignals() async =>
      signalsThrow ? throw PlatformException(code: 'boom') : signals;
}

class _MockDeviceKeys extends Mock implements DeviceKeyService {}
