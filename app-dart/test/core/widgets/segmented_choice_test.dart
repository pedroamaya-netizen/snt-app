import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';

import '../../support/load_app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pump(
    WidgetTester tester,
    List<String> labels, {
    double width = 353,
    double textScale = 1,
    ValueChanged<String>? onSelected,
  }) async {
    tester.view.physicalSize = Size(width + 40, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Center(
              child: SegmentedChoice<String>(
                options: [for (final label in labels) (label, label)],
                selected: labels.first,
                onSelected: onSelected ?? (_) {},
                keyOf: (value) => 'segment_$value',
              ),
            ),
          ),
        ),
      ),
    );
  }

  double widthOf(WidgetTester tester, String label) =>
      tester.getSize(find.byKey(Key('segment_$label'))).width;

  testWidgets('con dos opciones se reparten a mitades', (tester) async {
    await pump(tester, ['Por pagar', 'Pagadas']);

    expect(widthOf(tester, 'Por pagar'), widthOf(tester, 'Pagadas'));
  });

  testWidgets('con tres, cada una toma el ancho de su texto', (tester) async {
    await pump(tester, ['Accionistas', 'Representantes', 'Beneficiarios']);

    // Partir del texto: la mas larga es mas ancha (con anchos iguales, las
    // tres medirian lo mismo).
    expect(
      widthOf(tester, 'Representantes'),
      greaterThan(widthOf(tester, 'Accionistas')),
    );
    // Ninguna palabra baja de linea.
    for (final label in ['Accionistas', 'Representantes', 'Beneficiarios']) {
      final text = tester.widget<Text>(find.text(label));
      expect(text.maxLines, 1, reason: label);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin lugar se achican y no se salen del riel', (tester) async {
    await pump(
      tester,
      ['Accionistas', 'Representantes', 'Beneficiarios'],
      width: 280,
      textScale: 1.6,
    );

    expect(tester.takeException(), isNull);
    final rail = tester.getRect(find.byType(SegmentedChoice<String>));
    final last = tester.getRect(find.byKey(const Key('segment_Beneficiarios')));
    expect(last.right, lessThanOrEqualTo(rail.right));
  });

  testWidgets('tocar una opción la elige', (tester) async {
    final chosen = <String>[];
    await pump(tester, ['Uno', 'Dos', 'Tres'], onSelected: chosen.add);

    await tester.tap(find.text('Dos'));
    expect(chosen, ['Dos']);
  });
}
