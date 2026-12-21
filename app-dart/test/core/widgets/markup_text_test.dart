import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/markup_text.dart';

/// Los tramos en negrita de un [Text] pintado por [MarkupText].
List<String> _strong(WidgetTester tester, String plain) {
  final span = tester.widget<Text>(find.text(plain)).textSpan;
  final strong = <String>[];
  span?.visitChildren((child) {
    if (child is TextSpan && child.style?.fontWeight == FontWeight.w600) {
      strong.add(child.text!);
    }
    return true;
  });
  return strong;
}

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(home: Scaffold(body: child)),
);

void main() {
  group('boldMarkupSpans', () {
    test('parte el texto en lo normal y lo marcado', () {
      final spans = boldMarkupSpans('Presiona **Mi RIF** y **Descargar**.');

      expect(spans.map((s) => s.text), [
        'Presiona ',
        'Mi RIF',
        ' y ',
        'Descargar',
        '.',
      ]);
      expect(spans[1].style?.fontWeight, FontWeight.w600);
      expect(spans[0].style, isNull);
    });

    test('no toca un dato enmascarado', () {
      const masked = 'Cédula V-33***333 y correo m***a@correo.com';

      expect(hasBoldMarkup(masked), isFalse);
      expect(boldMarkupSpans(masked).single.text, masked);
    });

    test('una marca con espacio por dentro no cuenta', () {
      expect(hasBoldMarkup('** Mi RIF**'), isFalse);
      expect(hasBoldMarkup('**Mi RIF **'), isFalse);
    });

    test('usa el estilo de lo marcado que se le pase', () {
      const style = TextStyle(fontWeight: FontWeight.w800);
      final spans = boldMarkupSpans('Toca **Activar**', strongStyle: style);

      expect(spans.last.style, style);
    });
  });

  test('stripBoldMarkup quita solo las marcas validas', () {
    expect(
      stripBoldMarkup('usa **Recuperar mis datos**.'),
      'usa Recuperar mis datos.',
    );
    expect(stripBoldMarkup('V-33***333'), 'V-33***333');
  });

  group('MarkupText', () {
    testWidgets('pinta en negrita lo marcado y no muestra los **', (
      tester,
    ) async {
      await _pump(
        tester,
        const MarkupText('Pide otro con **Reenviar**.'),
      );

      expect(find.text('Pide otro con Reenviar.'), findsOneWidget);
      expect(find.textContaining('**'), findsNothing);
      expect(_strong(tester, 'Pide otro con Reenviar.'), ['Reenviar']);
    });

    testWidgets('sin marcas es un texto comun', (tester) async {
      await _pump(tester, const MarkupText('Sin negritas.'));

      expect(
        tester.widget<Text>(find.text('Sin negritas.')).data,
        'Sin negritas.',
      );
    });
  });
}
