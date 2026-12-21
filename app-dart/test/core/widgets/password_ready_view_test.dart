import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/password_ready_view.dart';

Widget _host(
  Widget child, {
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
}) => MaterialApp(
  theme: AppTheme.light,
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(width, 800),
      textScaler: TextScaler.linear(textScale),
      disableAnimations: reduceMotion,
    ),
    child: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: child,
      ),
    ),
  ),
);

void main() {
  testWidgets('one password for the app and the web, with the username', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PasswordReadyView(username: 'msalas85')),
    );
    await tester.pumpAndSettle();

    expect(find.text(PasswordReadyView.defaultTitle), findsOneWidget);
    expect(find.text('SeniatApp'), findsOneWidget);
    expect(find.text('Portal web'), findsOneWidget);
    final line = tester.widget<Text>(
      find.byKey(const Key('password_ready_username')),
    );
    expect(line.textSpan!.toPlainText(), 'Tu usuario es msalas85');
    expect(
      find.text(
        'Desde ahora entras con esta clave en la app y en el portal web.',
      ),
      findsNothing,
    );
  });

  testWidgets('says the previous password stops working when asked', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const PasswordReadyView(
          username: 'msalas1985',
          title: 'Tu clave nueva sirve en la app y en la web',
          previousStopsWorking: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Tu clave nueva sirve en la app y en la web'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Desde ahora entras con esta clave en la app y en el portal web.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('without a username nothing stands in for it', (tester) async {
    await tester.pumpWidget(_host(const PasswordReadyView()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('password_ready_username')), findsNothing);
  });

  testWidgets('everything is visible from the start with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const PasswordReadyView(username: 'msalas85'),
        reduceMotion: true,
      ),
    );
    await tester.pump();

    // El anillo del sello termina invisible a proposito: se miran las piezas
    // que suben.
    for (final piece in [
      find.text(PasswordReadyView.defaultTitle),
      find.text('SeniatApp'),
      find.text('Portal web'),
      find.byKey(const Key('password_ready_username')),
    ]) {
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: piece, matching: find.byType(Opacity)).first,
      );
      expect(opacity.opacity, 1);
    }
  });

  testWidgets('survives large text on a small phone', (tester) async {
    await tester.pumpWidget(
      _host(
        const PasswordReadyView(
          username: 'marianasalas2026',
          previousStopsWorking: true,
        ),
        width: 320,
        textScale: 1.6,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
