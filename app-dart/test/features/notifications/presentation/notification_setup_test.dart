import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/features/notifications/presentation/notification_setup_notifier.dart';
import 'package:seniat/features/notifications/presentation/screens/notification_setup_screen.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/load_app_fonts.dart';

/// Permisos falsos. Devuelve siempre [outcome] y cuenta los pedidos.
class _FakePermissionService implements PermissionService {
  _FakePermissionService({this.outcome = PermissionOutcome.granted});

  final PermissionOutcome outcome;

  int notificationRequests = 0;
  int settingsOpened = 0;

  @override
  Future<PermissionOutcome> requestNotifications() async {
    notificationRequests++;
    return outcome;
  }

  @override
  Future<PermissionOutcome> notificationStatus() async => outcome;

  @override
  Future<bool> openSystemSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Future<PermissionOutcome> requestCamera() async => outcome;

  @override
  Future<PermissionOutcome> requestPhotos() async => outcome;
}

Future<ProviderContainer> _makeContainer(
  _FakePermissionService permissions,
) async {
  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      permissionServiceProvider.overrideWithValue(permissions),
    ],
  );
  addTearDown(container.dispose);
  await container.read(appPreferencesProvider).restore();
  return container;
}

void main() {
  setUpAll(loadAppFonts);

  group('NotificationSetupNotifier', () {
    test('activate concedido persiste y marca respondido', () async {
      final permissions = _FakePermissionService();
      final container = await _makeContainer(permissions);

      await container.read(notificationSetupProvider.notifier).activate();

      expect(permissions.notificationRequests, 1);
      final preferences = container.read(appPreferencesProvider);
      expect(preferences.hasAnsweredNotifications, isTrue);
      // Todas encendidas de inicio (DECISIONES §8, INI-30).
      expect(preferences.notificationCategories, {
        'obligations',
        'security',
        'official',
        'campaigns',
      });
    });

    test('permiso denegado no marca nada como respondido', () async {
      // Marcarlo dejaria al usuario fuera de la pantalla sin haber activado
      // nada y sin entender por que.
      final container = await _makeContainer(
        _FakePermissionService(outcome: PermissionOutcome.denied),
      );

      await container.read(notificationSetupProvider.notifier).activate();

      expect(
        container.read(notificationSetupProvider).outcome,
        PermissionOutcome.denied,
      );
      expect(
        container.read(appPreferencesProvider).hasAnsweredNotifications,
        isFalse,
      );
    });

    test('permiso bloqueado expone el desenlace para Ajustes', () async {
      final container = await _makeContainer(
        _FakePermissionService(outcome: PermissionOutcome.permanentlyDenied),
      );

      await container.read(notificationSetupProvider.notifier).activate();

      expect(
        container.read(notificationSetupProvider).outcome,
        PermissionOutcome.permanentlyDenied,
      );
    });

    test('skip marca respondido con el set vacio', () async {
      // Sin escribir el flag, la pantalla volveria en el siguiente arranque y
      // no habria forma de entrar a la app.
      final permissions = _FakePermissionService();
      final container = await _makeContainer(permissions);

      await container.read(notificationSetupProvider.notifier).skip();

      final preferences = container.read(appPreferencesProvider);
      expect(preferences.hasAnsweredNotifications, isTrue);
      expect(preferences.notificationCategories, isEmpty);
      expect(
        permissions.notificationRequests,
        0,
        reason: '"Ahora no" no debe abrir el dialogo del sistema',
      );
    });
  });

  group('NotificationSetupScreen', () {
    Future<ProviderContainer> pumpScreen(
      WidgetTester tester,
      _FakePermissionService permissions,
    ) async {
      final container = await _makeContainer(permissions);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: NotificationSetupScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      return container;
    }

    testWidgets('v3: lista las cinco categorias con dos "Recomendado"', (
      tester,
    ) async {
      await pumpScreen(tester, _FakePermissionService());

      expect(find.text('Mantente al día'), findsOneWidget);
      expect(
        find.text(
          'Activa las notificaciones para recibir lo que más te importa. '
          'Puedes cambiarlas cuando quieras.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Rechazarlas no bloquea ninguna función. Puedes cambiarlo en Mi '
          'perfil.',
        ),
        findsOneWidget,
      );
      expect(find.byType(GroupedList), findsOneWidget);
      expect(find.text('Configurar qué recibir'), findsOneWidget);
      expect(find.text('Ahora no'), findsOneWidget);
      // Las cinco del alta del diseno: solo informativas.
      for (final id in [
        'obligations',
        'security',
        'official',
        'education',
        'campaigns',
      ]) {
        expect(
          find.byKey(Key('notification_category_$id')),
          findsOneWidget,
          reason: 'falta $id',
        );
      }
      expect(find.text('Recomendado'), findsNWidgets(2));
    });

    testWidgets('con el permiso bloqueado ofrece abrir Ajustes', (
      tester,
    ) async {
      final permissions = _FakePermissionService(
        outcome: PermissionOutcome.permanentlyDenied,
      );
      final container = await pumpScreen(tester, permissions);

      await container.read(notificationSetupProvider.notifier).activate();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('notification_blocked_notice')),
        findsOneWidget,
      );

      final settings = find.byKey(
        const Key('notification_open_settings_button'),
      );
      await tester.ensureVisible(settings);
      await tester.pumpAndSettle();
      await tester.tap(settings);
      await tester.pumpAndSettle();

      expect(permissions.settingsOpened, 1);
    });

    testWidgets('con el permiso denegado explica que se puede reintentar', (
      tester,
    ) async {
      final container = await pumpScreen(
        tester,
        _FakePermissionService(outcome: PermissionOutcome.denied),
      );

      await container.read(notificationSetupProvider.notifier).activate();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('notification_denied_notice')),
        findsOneWidget,
      );
    });

    testWidgets('entra en 320x640 con tipografia al 160%', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = await _makeContainer(_FakePermissionService());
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
            home: const NotificationSetupScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
