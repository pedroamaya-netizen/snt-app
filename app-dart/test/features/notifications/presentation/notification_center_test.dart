import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/notification_target.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/features/notifications/domain/entities/notification_category.dart';
import 'package:seniat/features/notifications/presentation/screens/notification_center_screen.dart';
import 'package:seniat/features/notifications/presentation/screens/notification_preferences_screen.dart';

import '../../../support/fake_notifications_source.dart';
import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

/// Hora local fija de los tests: 14/11/2026, 15:00.
final _now = DateTime(2026, 11, 14, 15);

DateTime _now0() => _now;

/// Los cuatro grupos de fecha, con un aviso cada uno. Las fechas se arman en
/// hora local y se pasan a UTC, como llegan del backend, para que el test no
/// dependa de la zona horaria de la maquina.
List<InboxNotificationFixture> get _fixtures => [
  (
    id: '1',
    title: 'Bienvenido al nuevo SENIAT',
    at: DateTime(2026, 11, 14, 13),
  ),
  (id: '2', title: 'Aviso de ayer', at: DateTime(2026, 11, 13, 9, 41)),
  (id: '3', title: 'Aviso de la semana', at: DateTime(2026, 11, 10, 10)),
  (id: '4', title: 'Aviso viejo', at: DateTime(2026, 11, 1, 8)),
];

typedef InboxNotificationFixture = ({String id, String title, DateTime at});

FakeNotificationsSource _source({Set<String> read = const {}}) =>
    FakeNotificationsSource([
      for (final f in _fixtures)
        inboxNotification(
          id: f.id,
          title: f.title,
          description: 'Texto del aviso ${f.id}.',
          createdAt: f.at.toUtc(),
          viewedAt: read.contains(f.id) ? f.at.toUtc() : null,
        ),
    ]);

/// Permiso de notificaciones que responde [outcome] y cuenta los pedidos.
class _FakePermissions implements PermissionService {
  _FakePermissions([this.outcome = PermissionOutcome.granted]);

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
  Future<PermissionOutcome> requestCamera() => throw UnimplementedError();

  @override
  Future<PermissionOutcome> requestPhotos() => throw UnimplementedError();
}

/// Monta [screen] con una sesion iniciada y los avisos de [source].
Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  double textScale = 1,
  Size? surfaceSize,
  PermissionService? permissions,
  FakeNotificationsSource? source,
  bool signedIn = true,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      notificationsSourceProvider.overrideWithValue(source ?? _source()),
      permissionServiceProvider.overrideWithValue(
        permissions ?? _FakePermissions(),
      ),
    ],
  );
  addTearDown(container.dispose);
  await container.read(appPreferencesProvider).restore();
  if (signedIn) {
    await container
        .read(sessionControllerProvider)
        .onAuthenticated(
          const AuthTokens(accessToken: 'a'),
        );
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

void main() {
  group('NotificationCenterScreen', () {
    testWidgets('muestra la bandeja y cuenta los sin leer con '
        'unread-count', (tester) async {
      final source = _source(read: {'3', '4'});
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );

      expect(find.text('Notificaciones'), findsOneWidget);
      expect(find.text('Dos sin leer'), findsOneWidget);
      expect(find.text('Bienvenido al nuevo SENIAT'), findsOneWidget);
      expect(find.text('Texto del aviso 1.'), findsOneWidget);
      expect(source.countCalls, greaterThan(0));
    });

    testWidgets('agrupa por fecha de creación', (tester) async {
      await pumpScreen(tester, const NotificationCenterScreen(clock: _now0));

      for (final group in ['Hoy', 'Ayer', 'Esta semana', 'Anteriores']) {
        expect(find.text(group), findsOneWidget, reason: group);
      }
      expect(find.text('Hace 2 h'), findsOneWidget);
      expect(find.text('Ayer, 9:41'), findsOneWidget);
      expect(find.text('Hace 4 días'), findsOneWidget);
      expect(find.text('01/11/2026'), findsOneWidget);
    });

    testWidgets('cada aviso lleva la pieza sólida azul (14/12)', (
      tester,
    ) async {
      await pumpScreen(tester, const NotificationCenterScreen(clock: _now0));

      final tiles = tester.widgetList<IconTile>(find.byType(IconTile));
      expect(tiles, isNotEmpty);
      for (final tile in tiles) {
        expect(tile.solid, isTrue);
        expect(tile.tone, IconTone.brand);
      }
    });

    testWidgets('abrir un aviso lo marca como visto', (tester) async {
      final source = _source();
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );

      await tester.tap(find.text('Bienvenido al nuevo SENIAT'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('notification_sheet')), findsOneWidget);
      expect(source.viewed, ['1']);
      expect(find.text('Tres sin leer'), findsOneWidget);
    });

    testWidgets('la hoja va sin marcar como leída ni guardar (14/12)', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: _source(),
      );

      await tester.tap(find.text('Bienvenido al nuevo SENIAT'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('notification_sheet')), findsOneWidget);
      expect(find.text('Marcar como leída'), findsNothing);
      expect(find.text('Guardar comunicación'), findsNothing);
      // Sin pantalla a la que ir, la hoja no tiene pie.
      expect(find.text('Ir a la pantalla'), findsNothing);
    });

    testWidgets(
      'la hoja muestra el texto y el detalle, sin la línea de contexto',
      (
        tester,
      ) async {
        await pumpScreen(
          tester,
          const NotificationCenterScreen(clock: _now0),
          source: FakeNotificationsSource([
            inboxNotification(
              title: 'Nueva solicitud de acceso',
              type: 'SOLICITUD',
              category: 'EMPRESAS',
              source: 'SENIAT_DIGITAL',
              detail: 'Revisa quién la pidió antes de aprobarla.',
              createdAt: DateTime(2026, 11, 14, 13).toUtc(),
            ),
          ]),
        );

        await tester.tap(find.text('Nueva solicitud de acceso'));
        await tester.pumpAndSettle();

        // Diseño 14/12: sin la línea de categoría, hora y remitente.
        expect(find.text('Empresas, Hace 2 h, SENIAT Digital'), findsNothing);
        final body = tester.widget<Text>(
          find
              .descendant(
                of: find.byKey(const Key('notification_sheet')),
                matching: find.byType(Text),
              )
              .first,
        );
        expect(body.style?.fontWeight, FontWeight.w400);
        expect(
          find.text('Revisa quién la pidió antes de aprobarla.'),
          findsOneWidget,
        );
      },
    );

    group('Ir a la pantalla', () {
      Future<List<NotificationTarget>> open(
        WidgetTester tester, {
        required String? target,
        bool canOpen = true,
      }) async {
        final opened = <NotificationTarget>[];
        await pumpScreen(
          tester,
          NotificationCenterScreen(
            clock: _now0,
            onTarget: opened.add,
            canOpenTarget: (_) => canOpen,
          ),
          source: FakeNotificationsSource([
            inboxNotification(
              target: target,
              createdAt: DateTime(2026, 11, 14, 13).toUtc(),
            ),
          ]),
        );
        await tester.tap(find.text('Bienvenido al nuevo SENIAT'));
        await tester.pumpAndSettle();
        return opened;
      }

      testWidgets('un target conocido lleva a su pantalla', (tester) async {
        final opened = await open(tester, target: 'COMPANY_ACCESS_REQUESTS');

        await tester.tap(
          find.byKey(const Key('notification_target_button')),
        );
        await tester.pumpAndSettle();

        expect(opened, [NotificationTarget.companyAccessRequests]);
        expect(find.byKey(const Key('notification_sheet')), findsNothing);
      });

      testWidgets('un target desconocido no ofrece el botón', (tester) async {
        await open(tester, target: 'PANTALLA_NUEVA');

        expect(find.text('Ir a la pantalla'), findsNothing);
      });

      testWidgets('sin pantalla para el perfil no ofrece el botón', (
        tester,
      ) async {
        await open(tester, target: 'AUDITS', canOpen: false);

        expect(find.text('Ir a la pantalla'), findsNothing);
      });
    });

    testWidgets('Marcar todas deja la bandeja leída', (tester) async {
      final source = _source();
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );

      await tester.tap(find.byKey(const Key('notifications_mark_all')));
      await tester.pumpAndSettle();

      expect(source.markAllCalls, 1);
      expect(find.text('Ninguna sin leer'), findsOneWidget);
      expect(find.byKey(const Key('notifications_mark_all')), findsNothing);
    });

    testWidgets('si Marcar todas falla, lo dice', (tester) async {
      final source = _source()
        ..markFailure = const ServerFailure(statusCode: 500);
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );

      await tester.tap(find.byKey(const Key('notifications_mark_all')));
      await tester.pump();

      expect(find.text('No pudimos marcar tus notificaciones'), findsOneWidget);
      expect(find.text('Cuatro sin leer'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('los filtros son los del diseño, sin Consultas', (
      tester,
    ) async {
      await pumpScreen(tester, const NotificationCenterScreen(clock: _now0));

      for (final label in [
        'Sin leer',
        'Obligaciones',
        'Seguridad',
        'Empresas',
        'Educativo',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Consultas'), findsNothing);
      expect(find.text('Facturación'), findsNothing);
    });

    testWidgets('Sin leer pide la bandeja filtrada y Limpiar filtros la '
        'quita', (tester) async {
      final source = _source(read: {'3', '4'});
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );

      await tester.tap(find.byKey(const Key('notifications_filter_unread')));
      await tester.pumpAndSettle();

      expect(source.pages.last.filter, const InboxFilter(unreadOnly: true));
      expect(find.text('Aviso de la semana'), findsNothing);
      expect(find.text('2 resultados'), findsOneWidget);

      await tester.tap(find.byKey(const Key('notifications_clear_filters')));
      await tester.pumpAndSettle();

      expect(find.text('Aviso de la semana'), findsOneWidget);
      expect(find.text('2 resultados'), findsNothing);
    });

    testWidgets('una categoría filtra en el servidor; tocarla de nuevo la '
        'quita', (tester) async {
      final source = FakeNotificationsSource([
        inboxNotification(
          title: 'De empresas',
          category: 'EMPRESAS',
          createdAt: DateTime(2026, 11, 14, 13).toUtc(),
        ),
        inboxNotification(
          id: '2',
          title: 'De seguridad',
          category: 'SEGURIDAD',
          createdAt: DateTime(2026, 11, 14, 12).toUtc(),
        ),
      ]);
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );
      final chip = find.byKey(const Key('notifications_filter_EMPRESAS'));

      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(source.pages.last.filter.category, 'EMPRESAS');
      expect(find.text('De seguridad'), findsNothing);

      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.text('De seguridad'), findsOneWidget);
    });

    testWidgets('el buscador espera a que se deje de escribir', (
      tester,
    ) async {
      final source = _source();
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );
      final before = source.calls;

      await tester.enterText(
        find.byKey(const Key('notifications_search')),
        'semana',
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(source.calls, before);

      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(source.pages.last.filter.query, 'semana');
      expect(find.text('Aviso de la semana'), findsOneWidget);
      expect(find.text('Aviso viejo'), findsNothing);
    });

    testWidgets('sin resultados con filtros ofrece limpiarlos', (tester) async {
      await pumpScreen(tester, const NotificationCenterScreen(clock: _now0));

      await tester.tap(
        find.byKey(const Key('notifications_filter_OBLIGACIONES')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('No hay notificaciones con estos filtros'),
        findsOneWidget,
      );
      // INI-38: con filtros, solo el titulo y Limpiar filtros.
      expect(find.textContaining('Prueba con otra'), findsNothing);
      await tester.tap(find.byKey(const Key('notifications_clear_empty')));
      await tester.pumpAndSettle();
      expect(find.text('Bienvenido al nuevo SENIAT'), findsOneWidget);
    });

    testWidgets('al llegar al final pide la página siguiente', (tester) async {
      final source = FakeNotificationsSource([
        for (var i = 0; i < 25; i++)
          inboxNotification(
            id: '$i',
            title: 'Aviso número $i',
            createdAt: DateTime(2026, 11, 14, 13).toUtc().subtract(
              Duration(minutes: i),
            ),
          ),
      ]);
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );
      expect(find.text('Aviso número 24'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Aviso número 24'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(source.pages.map((p) => p.page), [0, 1]);
      expect(find.text('Aviso número 24'), findsOneWidget);
    });

    testWidgets('un aviso que llega por el stream aparece arriba', (
      tester,
    ) async {
      final container = await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
      );

      container
          .read(liveArrivalsProvider)
          .add(
            inboxNotification(
              id: '9',
              title: 'Llegó recién',
              createdAt: DateTime(2026, 11, 14, 14, 59).toUtc(),
            ),
          );
      await tester.pumpAndSettle();

      expect(find.text('Llegó recién'), findsOneWidget);
    });

    testWidgets('sin avisos dice Sin notificaciones', (tester) async {
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: FakeNotificationsSource(),
      );

      expect(find.text('Sin notificaciones'), findsOneWidget);
      expect(
        find.text('No hay mensajes en esta categoría.', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Ninguna sin leer'), findsOneWidget);
    });

    testWidgets('sin sesión no pide nada', (tester) async {
      final source = _source();
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
        signedIn: false,
      );

      expect(source.calls, 0);
      expect(find.text('Sin notificaciones'), findsOneWidget);
    });

    testWidgets('al entrar vuelve a pedir el contador', (tester) async {
      final source = _source();
      final container = await pumpScreen(
        tester,
        const SizedBox(),
        source: source,
      );
      container.listen(unreadNotificationCountProvider, (_, _) {});
      await tester.pumpAndSettle();
      expect(source.countCalls, 1);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const NotificationCenterScreen(clock: _now0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(source.countCalls, 2);
    });

    testWidgets('un 5xx permite reintentar', (tester) async {
      final source = _source()..failure = const ServerFailure(statusCode: 503);
      await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );

      expect(
        find.text('No pudimos cargar tus notificaciones'),
        findsOneWidget,
      );
      expect(find.text('Iniciar sesión de nuevo'), findsNothing);

      source.failure = null;
      await tester.tap(find.byKey(const Key('notifications_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Bienvenido al nuevo SENIAT'), findsOneWidget);
    });

    testWidgets('un 403 lleva al login en vez de reintentar', (tester) async {
      final source = _source()..failure = const UnauthorizedFailure();
      final container = await pumpScreen(
        tester,
        const NotificationCenterScreen(clock: _now0),
        source: source,
      );

      expect(find.byKey(const Key('notifications_retry_button')), findsNothing);

      await tester.tap(find.byKey(const Key('notifications_sign_in_button')));
      await tester.pumpAndSettle();

      expect(
        container.read(sessionControllerProvider).status,
        SessionStatus.unauthenticated,
      );
    });

    group('initialNotificationId', () {
      testWidgets('abre la hoja del aviso pedido', (tester) async {
        await pumpScreen(
          tester,
          const NotificationCenterScreen(
            clock: _now0,
            initialNotificationId: '2',
          ),
        );

        expect(find.byKey(const Key('notification_sheet')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('notification_sheet')),
            matching: find.text('Texto del aviso 2.'),
          ),
          findsOneWidget,
        );
        expect(find.text('No encontramos ese aviso.'), findsNothing);
      });

      testWidgets('desconocido deja la lista y lo dice', (tester) async {
        await pumpScreen(
          tester,
          const NotificationCenterScreen(
            clock: _now0,
            initialNotificationId: '99',
          ),
        );

        expect(find.byKey(const Key('notification_sheet')), findsNothing);
        expect(find.text('No encontramos ese aviso.'), findsOneWidget);
      });
    });
  });

  group('NotificationPreferencesScreen', () {
    testWidgets('el aviso del diseño y los cuatro interruptores', (
      tester,
    ) async {
      await pumpScreen(tester, const NotificationPreferencesScreen());

      expect(find.text('Preferencias de notificaciones'), findsOneWidget);
      // INI-31: la bandeja recibe todo; aca se elige que suena.
      expect(
        find.descendant(
          of: find.byKey(const Key('notification_prefs_notice')),
          matching: find.textContaining(
            'Aquí eliges cuáles te avisan también en el teléfono.',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      // INI-32: cuatro, con los textos del diseño.
      for (final title in [
        'Obligaciones y vencimientos',
        'Seguridad de la cuenta',
        'Comunicaciones oficiales',
        'Campañas informativas y educativas',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.byType(Switch), findsNWidgets(4));
      // INI-33: sin contador, sin aviso de riesgo y sin la nota en usted.
      expect(find.textContaining('activas'), findsNothing);
      expect(find.text('No estás recibiendo avisos'), findsNothing);
      expect(find.textContaining('no recibirás recordatorios'), findsNothing);
      expect(find.textContaining('aunque desactive'), findsNothing);
    });

    testWidgets('activar una categoría la persiste', (tester) async {
      final container = await pumpScreen(
        tester,
        const NotificationPreferencesScreen(),
      );

      await tester.tap(
        find.byKey(
          Key('notification_pref_${NotificationCategory.obligations.name}'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(appPreferencesProvider).notificationCategories,
        contains(NotificationCategory.obligations.name),
      );
    });

    Future<void> tapObligations(WidgetTester tester) async {
      await tester.tap(
        find.byKey(
          Key('notification_pref_${NotificationCategory.obligations.name}'),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('activar una categoría pide el permiso del sistema', (
      tester,
    ) async {
      // Es el unico camino de vuelta para quien eligio "Ahora no" en el alta.
      final permissions = _FakePermissions();
      await pumpScreen(
        tester,
        const NotificationPreferencesScreen(),
        permissions: permissions,
      );

      await tapObligations(tester);

      expect(permissions.notificationRequests, 1);
    });

    testWidgets('con el permiso rechazado, no la guarda y lo explica', (
      tester,
    ) async {
      // Guardarla prometeria avisos que el sistema no va a mostrar.
      final container = await pumpScreen(
        tester,
        const NotificationPreferencesScreen(),
        permissions: _FakePermissions(PermissionOutcome.denied),
      );

      await tapObligations(tester);

      expect(
        container.read(appPreferencesProvider).notificationCategories,
        isEmpty,
      );
      expect(find.byKey(const Key('notification_denied_notice')), findsOne);
    });

    testWidgets('con el permiso bloqueado, ofrece abrir los Ajustes', (
      tester,
    ) async {
      final permissions = _FakePermissions(
        PermissionOutcome.permanentlyDenied,
      );
      final container = await pumpScreen(
        tester,
        const NotificationPreferencesScreen(),
        permissions: permissions,
      );

      await tapObligations(tester);
      await tester.tap(
        find.byKey(const Key('notification_open_settings_button')),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(appPreferencesProvider).notificationCategories,
        isEmpty,
      );
      expect(permissions.settingsOpened, 1);
    });

    testWidgets('apagar una categoría no pide nada', (tester) async {
      final permissions = _FakePermissions();
      final container = await pumpScreen(
        tester,
        const NotificationPreferencesScreen(),
        permissions: permissions,
      );
      await container
          .read(appPreferencesProvider)
          .saveNotificationChoice(
            categories: {NotificationCategory.obligations.name},
          );
      await tester.pumpAndSettle();

      await tapObligations(tester);

      expect(permissions.notificationRequests, 0);
      expect(
        container.read(appPreferencesProvider).notificationCategories,
        isEmpty,
      );
    });
  });

  group('responsive', () {
    final cases = <String, Widget>{
      'NotificationCenterScreen': const NotificationCenterScreen(clock: _now0),
      'NotificationCenterScreen con la hoja': const NotificationCenterScreen(
        clock: _now0,
        initialNotificationId: '1',
      ),
      'NotificationPreferencesScreen': const NotificationPreferencesScreen(),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key} entra en 320px con tipografía al 160%', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          entry.value,
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
        );

        expect(tester.takeException(), isNull);
      });
    }

    for (final entry in cases.entries) {
      testWidgets('${entry.key} no queda bajo la barra de navegación', (
        tester,
      ) async {
        simulateNavigationBar(tester);
        await pumpScreen(
          tester,
          entry.value,
          surfaceSize: const Size(360, 640),
        );

        expectListsClearNavigationBar(tester);
      });
    }
  });
}
