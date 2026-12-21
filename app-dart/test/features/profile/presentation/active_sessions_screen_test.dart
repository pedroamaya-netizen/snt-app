import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/profile/domain/entities/active_session.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/profile/presentation/screens/active_sessions_screen.dart';

import '../support/fake_active_sessions_repository.dart';

/// Jueves 26 de noviembre de 2026, a media mañana.
DateTime _clock() => DateTime(2026, 11, 26, 10);

Future<void> _pump(
  WidgetTester tester,
  FakeActiveSessionsRepository repository, {
  VoidCallback? onChangePassword,
  VoidCallback? onSignedOut,
  double textScale = 1,
  Size size = const Size(400, 1800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        activeSessionsRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: ActiveSessionsScreen(
          clock: _clock,
          onChangePassword: onChangePassword,
          onSignedOut: onSignedOut,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

FakeActiveSessionsRepository _repository() => FakeActiveSessionsRepository(
  sessions: [thisPhoneSession, webSession],
  notices: [thisPhoneNotice, otherNotice],
);

void main() {
  testWidgets('muestra los avisos y las sesiones, sin ciudad ni historial', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(find.text('Dispositivos y sesiones'), findsOneWidget);
    expect(find.text('¿Fuiste tú?'), findsOneWidget);
    expect(find.text('Inicio de sesión desde Moto G'), findsOneWidget);
    expect(
      find.text('Android 14, App. 20/11/2026, 6:40 p. m.'),
      findsOneWidget,
    );
    expect(find.text('Sesión ya cerrada'), findsOneWidget);

    expect(find.text('Sesiones activas'), findsOneWidget);
    expect(find.text('Pixel 8'), findsOneWidget);
    expect(find.text('Dispositivo desconocido'), findsOneWidget);
    expect(find.text('Web. Hoy, 8:42 a. m.'), findsOneWidget);
    expect(find.text('Actual'), findsOneWidget);
    expect(find.byKey(const Key('sessions_close_web')), findsOneWidget);
    expect(find.byKey(const Key('sessions_close_phone')), findsNothing);

    expect(find.text('Últimos accesos'), findsNothing);
    expect(
      find.text(ActiveSessionsScreen.oneSessionPerChannel),
      findsOneWidget,
    );
  });

  testWidgets('el aviso de este teléfono lleva «Este teléfono»', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(
      find.descendant(
        of: find.byKey(const Key('sessions_notice_phone')),
        matching: find.text('Este teléfono'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('sessions_notice_other')),
        matching: find.text('Este teléfono'),
      ),
      findsNothing,
    );
  });

  testWidgets('cerrar una sesión la saca de la lista', (tester) async {
    final repository = _repository();
    await _pump(tester, repository);

    await tester.tap(find.byKey(const Key('sessions_close_web')));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('close:web'));
    expect(find.byKey(const Key('sessions_row_web')), findsNothing);
    expect(find.text('Sesión cerrada'), findsOneWidget);
  });

  testWidgets('«Sí, soy yo» quita el aviso', (tester) async {
    final repository = _repository();
    await _pump(tester, repository);

    await tester.tap(find.byKey(const Key('sessions_recognize_other')));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('recognize:other:true'));
    expect(find.byKey(const Key('sessions_notice_other')), findsNothing);
    expect(find.text('Gracias por confirmar'), findsOneWidget);
  });

  testWidgets('«No soy yo» en otro equipo lleva a cambiar la clave', (
    tester,
  ) async {
    final repository = _repository();
    var changePassword = 0;
    await _pump(tester, repository, onChangePassword: () => changePassword++);

    await tester.ensureVisible(find.byKey(const Key('sessions_reject_other')));
    await tester.tap(find.byKey(const Key('sessions_reject_other')));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('recognize:other:false'));
    expect(changePassword, 1);
  });

  testWidgets('«No soy yo» en este teléfono pide confirmar y cierra sesión', (
    tester,
  ) async {
    final repository = _repository();
    var signedOut = 0;
    await _pump(tester, repository, onSignedOut: () => signedOut++);

    await tester.tap(find.byKey(const Key('sessions_reject_phone')));
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar la sesión en este teléfono?'), findsOneWidget);

    // Cancelar no responde nada.
    await tester.tap(find.byKey(const Key('sessions_cancel_sign_out')));
    await tester.pumpAndSettle();
    expect(repository.calls.where((c) => c.startsWith('recognize')), isEmpty);

    await tester.tap(find.byKey(const Key('sessions_reject_phone')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sessions_confirm_sign_out')));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('recognize:phone:false'));
    expect(signedOut, 1);
  });

  testWidgets('sin avisos no hay «¿Fuiste tú?»', (tester) async {
    await _pump(
      tester,
      FakeActiveSessionsRepository(sessions: [thisPhoneSession]),
    );

    expect(find.text('¿Fuiste tú?'), findsNothing);
    expect(find.text('Sesiones activas'), findsOneWidget);
  });

  testWidgets('si no carga, lo dice y deja reintentar', (tester) async {
    final repository = _repository()
      ..sessionsFailure = const ServerFailure(
        statusCode: 503,
        message: 'No se pudo verificar la sesión.',
      );
    await _pump(tester, repository);

    expect(find.text('No pudimos cargar tus sesiones'), findsOneWidget);
    expect(find.text('No se pudo verificar la sesión.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sessions_retry')));
    await tester.pumpAndSettle();

    expect(find.text('Sesiones activas'), findsOneWidget);
  });

  testWidgets('entra en 320 px con la letra al 160 %', (tester) async {
    await _pump(
      tester,
      _repository(),
      textScale: 1.6,
      size: const Size(320, 900),
    );

    expect(tester.takeException(), isNull);
  });

  group('sessionTimeLabel', () {
    final now = DateTime(2026, 11, 26, 10);

    test('hoy, ayer y una fecha, en 12 horas', () {
      expect(
        sessionTimeLabel(DateTime(2026, 11, 26, 8, 42), now),
        'Hoy, 8:42 a. m.',
      );
      expect(
        sessionTimeLabel(DateTime(2026, 11, 25, 18, 5), now),
        'Ayer, 6:05 p. m.',
      );
      expect(
        sessionTimeLabel(DateTime(2026, 11, 4, 15, 15), now),
        '04/11/2026, 3:15 p. m.',
      );
    });

    test('mediodía y medianoche', () {
      expect(
        sessionTimeLabel(DateTime(2026, 11, 26, 12), now),
        'Hoy, 12:00 p. m.',
      );
      expect(sessionTimeLabel(DateTime(2026, 11, 26), now), 'Hoy, 12:00 a. m.');
    });
  });

  test('el canal se nombra como el diseño', () {
    expect(sessionChannelLabel(SessionChannel.mobile), 'App');
    expect(sessionChannelLabel(SessionChannel.webTaxpayer), 'Web');
  });
}
