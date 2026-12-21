import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';

import '../../support/load_app_fonts.dart';

Future<void> _pump(
  WidgetTester tester, {
  VoidCallback? onBack,
  double width = 390,
  double scale = 1,
}) async {
  tester.view
    ..physicalSize = Size(width, 800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: scale,
        maxScaleFactor: scale,
        child: child!,
      ),
      home: InternalScaffold(
        title: 'Notificaciones',
        subtitle: '2 sin leer',
        onBack: onBack,
        action: const Text('Marcar todas', key: Key('action')),
        children: const [Text('contenido')],
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  group('accion', () {
    testWidgets('la accion va a la derecha del titulo', (tester) async {
      await _pump(tester, onBack: () {});

      expect(
        tester.getTopLeft(find.byKey(const Key('action'))).dx,
        greaterThan(tester.getTopLeft(find.text('Notificaciones')).dx),
      );
    });

    testWidgets('sin volver tambien lleva la accion', (tester) async {
      await _pump(tester);

      expect(find.byKey(const Key('action')), findsOneWidget);
    });

    testWidgets('entra en 320px con tipografía al 160%', (tester) async {
      await _pump(tester, onBack: () {}, width: 320, scale: 1.6);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('action')), findsOneWidget);
    });
  });

  testWidgets('al desplazar, el titulo queda fijo y la bajada se va', (
    tester,
  ) async {
    // Ezequiel, 2026-11-05: igual que el encabezado de los procesos. La
    // bajada se desplaza como el titulo de la hoja de un proceso.
    tester.view
      ..physicalSize = const Size(390, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: InternalScaffold(
          title: 'Notificaciones',
          subtitle: '2 sin leer',
          eyebrow: 'Grupo 2',
          onBack: () {},
          children: List.generate(
            30,
            (i) => SizedBox(height: 60, child: Text('Fila $i')),
          ),
        ),
      ),
    );
    await tester.pump();

    final title = tester.getTopLeft(find.text('Notificaciones'));
    final eyebrow = tester.getTopLeft(find.text('Grupo 2'));
    final subtitle = tester.getTopLeft(find.text('2 sin leer'));
    await tester.drag(find.text('Fila 3'), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('Notificaciones')), title);
    expect(tester.getTopLeft(find.text('Grupo 2')), eyebrow);
    expect(
      tester.getTopLeft(find.text('2 sin leer')).dy,
      lessThan(subtitle.dy),
    );

    // Con algo desplazado aparece la linea bajo el titulo.
    Color? divider() => tester
        .widget<ColoredBox>(
          find.byKey(const Key('internal_scaffold_divider')),
        )
        .color;
    expect(divider(), AppColors.neutral100);
    await tester.drag(find.text('Fila 8'), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(divider(), AppColors.neutral50);
  });
}
