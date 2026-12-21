import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/document_number_field.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('DocumentNumberField', () {
    testWidgets('tocar la letra abre la hoja y elegir E avisa "E"', (
      tester,
    ) async {
      String? chosen;
      await _pump(
        tester,
        DocumentNumberField(
          label: 'Cédula o RIF',
          type: 'V',
          onTypeChanged: (t) => chosen = t,
          controller: TextEditingController(),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Tipo de documento: Venezolano'));
      await tester.pumpAndSettle();

      expect(find.text('Tipo de documento'), findsOneWidget);
      expect(find.text('Extranjero'), findsOneWidget);

      await tester.tap(find.text('Extranjero'));
      await tester.pumpAndSettle();

      expect(chosen, 'E');
      expect(find.text('Tipo de documento'), findsNothing);
    });

    testWidgets('la letra se puede activar con el lector de pantalla', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        DocumentNumberField(
          label: 'RIF',
          type: 'V',
          onTypeChanged: (_) {},
          controller: TextEditingController(),
        ),
      );

      final data = tester
          .getSemantics(find.bySemanticsLabel('Tipo de documento: Venezolano'))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      semantics.dispose();
    });

    testWidgets('digitsOnly quita las letras', (tester) async {
      final controller = TextEditingController();
      await _pump(
        tester,
        DocumentNumberField(
          label: 'RIF',
          type: 'V',
          onTypeChanged: (_) {},
          controller: controller,
        ),
      );

      await tester.enterText(find.byType(TextField), 'v12a34');
      expect(controller.text, '1234');
    });

    testWidgets('con digitsOnly false conserva el usuario del portal', (
      tester,
    ) async {
      final controller = TextEditingController();
      await _pump(
        tester,
        DocumentNumberField(
          label: 'RIF',
          type: 'V',
          onTypeChanged: (_) {},
          controller: controller,
          digitsOnly: false,
          maxLength: 40,
        ),
      );

      await tester.enterText(find.byType(TextField), 'vgonzalez12345678');
      expect(controller.text, 'vgonzalez12345678');
    });

    testWidgets('maxLength 9 corta el numero', (tester) async {
      final controller = TextEditingController();
      await _pump(
        tester,
        DocumentNumberField(
          label: 'RIF',
          type: 'J',
          onTypeChanged: (_) {},
          controller: controller,
        ),
      );

      await tester.enterText(find.byType(TextField), '1234567890123');
      expect(controller.text, '123456789');
    });

    testWidgets('el error va debajo, uno solo para letra y numero', (
      tester,
    ) async {
      await _pump(
        tester,
        DocumentNumberField(
          label: 'RIF',
          type: 'V',
          onTypeChanged: (_) {},
          controller: TextEditingController(),
          errorText: 'RIF o clave incorrectos',
        ),
      );

      expect(find.text('RIF o clave incorrectos'), findsOneWidget);
    });
  });
}
