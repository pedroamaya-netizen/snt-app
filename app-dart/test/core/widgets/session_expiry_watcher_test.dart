import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/lifecycle/app_foreground.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_expiry.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/idle_warning_sheet.dart';
import 'package:seniat/core/widgets/session_closing_overlay.dart';
import 'package:seniat/core/widgets/session_expiry_watcher.dart';

import '../../support/in_memory_secure_storage.dart';

/// Lo que arma cada test: reloj, sesion abierta y «Seguir conectado».
class _Harness {
  DateTime clock = DateTime.utc(2026, 12, 4, 10);
  late SessionController session;
  late SessionExpiry expiry;
  late ProviderContainer container;
  int keepAlives = 0;
  bool keepAliveWorks = true;

  DateTime now() => clock;

  /// Una respuesta del backend con [idle] y [absolute] segundos restantes.
  void respond({int idle = 1800, int absolute = 28800}) =>
      expiry.recordHeaders(idle: '$idle', absolute: '$absolute');

  /// Mueve el reloj y el tiempo de los temporizadores juntos.
  Future<void> advance(WidgetTester tester, Duration by) async {
    clock = clock.add(by);
    await tester.pump(by);
    await tester.pump();
  }

  Future<void> pump(WidgetTester tester) async {
    session = SessionController(TokenStore(InMemorySecureStorage()));
    await session.onAuthenticated(const AuthTokens(accessToken: 'opaco'));
    expiry = SessionExpiry(now: now);
    final navigatorKey = GlobalKey<NavigatorState>();
    container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWithValue(session),
        sessionExpiryProvider.overrideWithValue(expiry),
        sessionKeepAliveProvider.overrideWithValue(() async {
          keepAlives++;
          if (keepAliveWorks) respond();
          return keepAliveWorks;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          navigatorKey: navigatorKey,
          builder: (context, child) => SessionExpiryWatcher(
            navigator: () => navigatorKey.currentState,
            now: now,
            child: child!,
          ),
          home: const Scaffold(body: Text('Inicio')),
        ),
      ),
    );
  }

  bool get foreground => container.read(appForegroundProvider);

  set foreground(bool value) =>
      container.read(appForegroundProvider.notifier).foreground = value;
}

Finder get _sheet => find.byType(IdleWarningSheet);

/// Deja pasar «Cerrando sesión» y el aviso que sale despues.
Future<void> _afterClosing(WidgetTester tester) async {
  await tester.pump(SessionClosingOverlay.exit);
  await tester.pumpAndSettle();
}

void main() {
  late _Harness h;

  setUp(() => h = _Harness());

  testWidgets('asks «¿Sigues ahí?» two minutes before the idle end', (
    tester,
  ) async {
    await h.pump(tester);
    h.respond();

    await h.advance(tester, const Duration(minutes: 27));
    expect(_sheet, findsNothing);

    await h.advance(tester, const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(_sheet, findsOneWidget);
    expect(find.textContaining('2:00'), findsOneWidget);
  });

  testWidgets('«Seguir conectado» renews the session and closes the sheet', (
    tester,
  ) async {
    await h.pump(tester);
    h.respond();
    await h.advance(tester, const Duration(minutes: 28));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(IdleWarningSheet.stayKey));
    await tester.pumpAndSettle();

    expect(h.keepAlives, 1);
    expect(_sheet, findsNothing);
    expect(h.session.status, SessionStatus.authenticated);

    // Renovada: el aviso vuelve 28 minutos despues, no antes.
    await h.advance(tester, const Duration(minutes: 27));
    expect(_sheet, findsNothing);
  });

  testWidgets('a keep-alive that fails keeps the sheet with the error', (
    tester,
  ) async {
    await h.pump(tester);
    h
      ..keepAliveWorks = false
      ..respond();
    await h.advance(tester, const Duration(minutes: 28));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(IdleWarningSheet.stayKey));
    await tester.pumpAndSettle();

    expect(_sheet, findsOneWidget);
    expect(find.text(IdleWarningSheet.stayFailedMessage), findsOneWidget);
  });

  testWidgets('any other activity closes the sheet', (tester) async {
    await h.pump(tester);
    h.respond();
    await h.advance(tester, const Duration(minutes: 28));
    await tester.pumpAndSettle();

    h.respond();
    await tester.pumpAndSettle();

    expect(_sheet, findsNothing);
  });

  testWidgets('the system back does not close it', (tester) async {
    await h.pump(tester);
    h.respond();
    await h.advance(tester, const Duration(minutes: 28));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(_sheet, findsOneWidget);
  });

  testWidgets('«Cerrar sesión» closes it without a reason', (tester) async {
    await h.pump(tester);
    h.respond();
    await h.advance(tester, const Duration(minutes: 28));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(IdleWarningSheet.leaveKey));
    await _afterClosing(tester);

    expect(h.session.status, SessionStatus.unauthenticated);
    expect(_sheet, findsNothing);
    for (final end in SessionEnd.values) {
      expect(find.text(end.title), findsNothing);
    }
  });

  testWidgets('at the idle end it closes and says why', (tester) async {
    await h.pump(tester);
    h.respond();
    await h.advance(tester, const Duration(minutes: 28));
    await tester.pumpAndSettle();

    await h.advance(tester, const Duration(minutes: 2));
    await _afterClosing(tester);

    expect(h.session.status, SessionStatus.unauthenticated);
    expect(_sheet, findsNothing);
    expect(find.text(SessionEnd.inactivity.title), findsOneWidget);
  });

  testWidgets('near the 8 h limit: a notice, no sheet, and the limit reason', (
    tester,
  ) async {
    await h.pump(tester);
    // Quedan 15 minutos de sesion: la inactividad ya esta acotada.
    h.respond(idle: 900, absolute: 900);

    await h.advance(tester, const Duration(minutes: 5));
    expect(find.text('Tu sesión se cerrará pronto'), findsOneWidget);
    expect(find.textContaining('en 10 min'), findsOneWidget);

    await h.advance(tester, const Duration(minutes: 9));
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    // Una vez por sesion, aunque se revise de nuevo.
    expect(find.text('Tu sesión se cerrará pronto'), findsOneWidget);

    await h.advance(tester, const Duration(minutes: 1));
    await _afterClosing(tester);
    expect(h.session.status, SessionStatus.unauthenticated);
    expect(find.text(SessionEnd.timeLimit.title), findsOneWidget);
  });

  testWidgets(
    'in the background nothing closes; back late, it closes at once',
    (
      tester,
    ) async {
      await h.pump(tester);
      h
        ..respond()
        ..foreground = false;

      await h.advance(tester, const Duration(minutes: 45));
      expect(h.session.status, SessionStatus.authenticated);
      expect(_sheet, findsNothing);

      h.foreground = true;
      await tester.pump();
      await _afterClosing(tester);

      expect(h.session.status, SessionStatus.unauthenticated);
      expect(_sheet, findsNothing);
      expect(find.text(SessionEnd.inactivity.title), findsOneWidget);
    },
  );

  testWidgets('back inside the warning window, it shows the sheet', (
    tester,
  ) async {
    await h.pump(tester);
    h
      ..respond()
      ..foreground = false;
    await h.advance(tester, const Duration(minutes: 29));

    h.foreground = true;
    await tester.pumpAndSettle();

    expect(_sheet, findsOneWidget);
    expect(find.textContaining('1:00'), findsOneWidget);
  });

  testWidgets('a 401 says the session ended', (tester) async {
    await h.pump(tester);

    await h.session.forceLogout();
    await _afterClosing(tester);

    expect(find.text(SessionEnd.ended.title), findsOneWidget);
  });

  testWidgets('a restricted account says why, without the situation', (
    tester,
  ) async {
    await h.pump(tester);

    await h.session.expire(SessionEnd.accessRestricted);
    await _afterClosing(tester);

    expect(
      find.text('No puedes usar la app con esta cuenta'),
      findsOneWidget,
    );
    expect(
      find.text('Para más información, comunícate con el SENIAT.'),
      findsOneWidget,
    );
  });

  testWidgets('without the headers nothing is scheduled', (tester) async {
    await h.pump(tester);

    await h.advance(tester, const Duration(hours: 9));
    await tester.pumpAndSettle();

    expect(h.session.status, SessionStatus.authenticated);
    expect(_sheet, findsNothing);
  });
}
