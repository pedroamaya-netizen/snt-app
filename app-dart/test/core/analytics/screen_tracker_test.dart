import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/analytics/analytics_service.dart';
import 'package:seniat/core/analytics/screen_tracker.dart';

/// Anota las pantallas en vez de mandarlas.
class _RecordingAnalytics implements AnalyticsService {
  final screens = <String>[];

  @override
  Future<void> start() async {}

  @override
  Future<void> logScreen(String name) async => screens.add(name);
}

Widget _page(String text) => Scaffold(body: Text(text));

GoRouter _router() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => _page('inicio'),
      routes: [
        GoRoute(
          path: 'empresa/:rif',
          builder: (_, state) => _page('empresa'),
          routes: [
            GoRoute(
              path: 'detalle/:id',
              builder: (_, _) => _page('detalle'),
            ),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => shell,
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/tab-a', builder: (_, _) => _page('a')),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/tab-b', builder: (_, _) => _page('b')),
          ],
        ),
      ],
    ),
  ],
);

void main() {
  late _RecordingAnalytics analytics;
  late GoRouter router;
  late ScreenTracker tracker;

  Future<void> pumpApp(WidgetTester tester) async {
    analytics = _RecordingAnalytics();
    router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    tracker = ScreenTracker(router, analytics);
    addTearDown(tracker.dispose);
  }

  testWidgets('registra la pantalla que ya esta a la vista', (tester) async {
    await pumpApp(tester);

    expect(analytics.screens, ['/']);
  });

  testWidgets('usa el patron de la ruta y nunca el RIF ni el id', (
    tester,
  ) async {
    await pumpApp(tester);

    router.go('/empresa/J123456789/detalle/42?origen=push');
    await tester.pumpAndSettle();

    expect(analytics.screens, ['/', '/empresa/:rif/detalle/:id']);
    expect(analytics.screens.join(), isNot(contains('J123456789')));
    expect(analytics.screens.join(), isNot(contains('42')));
    expect(analytics.screens.join(), isNot(contains('origen')));
  });

  testWidgets('una pantalla apilada con push cuenta, y al volver tambien la '
      'de abajo', (tester) async {
    await pumpApp(tester);

    final pushed = router.push<void>('/empresa/V12345678');
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    await pushed;

    expect(analytics.screens, ['/', '/empresa/:rif', '/']);
  });

  testWidgets('las pestanas de un shell se miden por su ruta', (tester) async {
    await pumpApp(tester);

    router.go('/tab-a');
    await tester.pumpAndSettle();
    router.go('/tab-b');
    await tester.pumpAndSettle();

    expect(analytics.screens, ['/', '/tab-a', '/tab-b']);
  });

  testWidgets('no repite la pantalla si el router avisa sin moverse', (
    tester,
  ) async {
    await pumpApp(tester);

    router
      ..go('/')
      ..refresh();
    await tester.pumpAndSettle();

    expect(analytics.screens, ['/']);
  });

  testWidgets('una ruta que no existe no se mide', (tester) async {
    await pumpApp(tester);

    router.go('/no-existe/V12345678');
    await tester.pumpAndSettle();

    expect(analytics.screens, ['/']);
  });

  testWidgets('dispose deja de escuchar', (tester) async {
    await pumpApp(tester);

    tracker.dispose();
    router.go('/tab-a');
    await tester.pumpAndSettle();

    expect(analytics.screens, ['/']);
  });
}
