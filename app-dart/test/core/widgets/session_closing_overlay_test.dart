import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/session_closing_overlay.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  late Completer<bool> answer;
  late ProviderContainer container;

  Future<SessionController> pump(WidgetTester tester) async {
    answer = Completer<bool>();
    container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        sessionRevokerProvider.overrideWithValue(
          (_) => answer.future,
        ),
      ],
    );
    addTearDown(container.dispose);
    final session = container.read(sessionControllerProvider);
    await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-a'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SessionClosingOverlay(
            child: Scaffold(body: Text('Perfil')),
          ),
        ),
      ),
    );
    return session;
  }

  final overlay = find.byKey(const Key('session_closing_overlay'));

  testWidgets('tapa la app desde que empieza el cierre', (tester) async {
    final session = await pump(tester);
    expect(overlay, findsNothing);

    unawaited(session.logout());
    await tester.pump();

    expect(overlay, findsOneWidget);
    expect(find.text('Cerrando sesión'), findsOneWidget);

    answer.complete(true);
    await tester.pumpAndSettle();
  });

  testWidgets('al terminar se queda lo que tarda la transición y después se '
      'va', (tester) async {
    final session = await pump(tester);
    unawaited(session.logout());
    await tester.pump();

    answer.complete(true);
    await tester.pump();
    await tester.pump(SessionClosingOverlay.exit * 0.4);
    expect(overlay, findsOneWidget);

    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
    expect(session.status, SessionStatus.unauthenticated);
  });

  testWidgets('bloquea los toques mientras se ve', (tester) async {
    final session = await pump(tester);
    unawaited(session.logout());
    await tester.pump();

    expect(find.text('Perfil').hitTestable(), findsNothing);

    answer.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Perfil').hitTestable(), findsOneWidget);
  });
}
