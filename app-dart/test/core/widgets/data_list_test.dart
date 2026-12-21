import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/data_list.dart';

import '../../support/load_app_fonts.dart';

Future<void> _pump(
  WidgetTester tester,
  double width,
  double scale,
  List<(String, String)> rows,
) async {
  tester.view
    ..physicalSize = Size(width, 1200)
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
      // El margen de `InternalScaffold`.
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: DataList(rows: rows),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  const rows = [
    ('RIF', 'J-31337166-1'),
    ('Cédula de identidad', 'V-12.345.678'),
    ('Monto estimado', 'Bs. 1.250.000,00'),
  ];

  for (final (width, scale) in [(320.0, 1.3), (320.0, 1.6), (390.0, 1.6)]) {
    testWidgets('a $width px y $scale no parte RIF, cedulas ni montos', (
      tester,
    ) async {
      await _pump(tester, width, scale, rows);

      final oneLine = 14 * 1.4 * scale;
      for (final (_, value) in rows) {
        expect(
          tester.getSize(find.text(value)).height,
          lessThan(oneLine + 1),
          reason: value,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('con espacio, el valor va en la fila de la etiqueta', (
    tester,
  ) async {
    await _pump(tester, 390, 1, rows);

    expect(
      tester.getCenter(find.text('RIF')).dy,
      tester.getCenter(find.text('J-31337166-1')).dy,
    );
    expect(
      tester.getTopRight(find.text('J-31337166-1')).dx,
      moreOrLessEquals(390 - 24 - 16),
    );
  });

  testWidgets('un valor largo se parte en lineas y no se corta', (
    tester,
  ) async {
    const long =
        'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CAPITAL, SECTOR '
        'CENTRO, CARACAS';
    await _pump(tester, 320, 1.6, const [('Gerencia regional', long)]);

    expect(tester.getSize(find.text(long)).height, greaterThan(40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('un valor largo queda en la fila de la etiqueta, a la derecha', (
    tester,
  ) async {
    const long = 'Gerencia Regional de Tributos Internos Región Capital';
    await _pump(tester, 390, 1, const [('Gerencia regional', long)]);

    final label = tester.getRect(find.text('Gerencia regional'));
    final value = tester.getRect(find.text(long));
    // Arranca a la altura de la etiqueta, a su derecha, y ocupa varias lineas
    // pegadas al borde derecho de la tarjeta.
    expect(value.top, label.top);
    expect(value.left, greaterThan(label.right));
    expect(value.height, greaterThan(14 * 1.4 + 1));
    expect(value.right, moreOrLessEquals(390 - 24 - 16));
    final text = tester.widget<Text>(find.text(long));
    expect(text.textAlign, TextAlign.end);
  });

  testWidgets('un dato que no entra al lado baja, a la izquierda (KIT-04)', (
    tester,
  ) async {
    await _pump(tester, 320, 1.6, rows);

    for (final (label, value) in rows) {
      final below =
          tester.getTopLeft(find.text(value)).dy >
          tester.getTopLeft(find.text(label)).dy;
      final text = tester.widget<Text>(find.text(value));
      expect(
        text.textAlign,
        below ? isNot(TextAlign.end) : TextAlign.end,
        reason: value,
      );
      if (below) {
        expect(
          tester.getTopLeft(find.text(value)).dx,
          tester.getTopLeft(find.text(label)).dx,
          reason: value,
        );
      }
    }
    // El monto no se parte entre "Bs." y el numero.
    expect(
      tester.getSize(find.text('Bs. 1.250.000,00')).height,
      lessThan(14 * 1.4 * 1.6 + 1),
    );
  });

  testWidgets('17 caracteres seguidos sin espacio van debajo (KIT-04)', (
    tester,
  ) async {
    const email = 'contribuyente.ejemplo@correo.test';
    await _pump(tester, 390, 1, const [('Correo', email)]);

    final label = tester.getRect(find.text('Correo'));
    final value = tester.getRect(find.text(email));
    // Entraria al lado a 390 px, pero un dato asi se lee mejor debajo.
    expect(value.top, greaterThan(label.top));
    expect(value.left, label.left);
  });
}
