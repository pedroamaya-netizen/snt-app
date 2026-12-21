import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/otp_field.dart';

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

/// Hace que el portapapeles del sistema devuelva [text].
void _clipboard(WidgetTester tester, String? text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => call.method == 'Clipboard.getData'
        ? (text == null ? null : <String, dynamic>{'text': text})
        : null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

void main() {
  group('OtpField', () {
    testWidgets('muestra seis casillas de 56 de alto', (tester) async {
      await _pump(tester, OtpField(controller: TextEditingController()));

      final boxes = find.byKey(const Key('otp-box'));
      expect(boxes, findsNWidgets(6));
      expect(tester.getSize(boxes.first).height, 56);
    });

    testWidgets('pegar "Su código es 123456" llena todo y completa', (
      tester,
    ) async {
      _clipboard(tester, 'Su código es 123456');
      final controller = TextEditingController();
      String? completed;
      await _pump(
        tester,
        OtpField(controller: controller, onCompleted: (v) => completed = v),
      );

      await tester.tap(find.text('Pegar código'));
      await tester.pumpAndSettle();

      expect(controller.text, '123456');
      expect(completed, '123456');
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        expect(find.text(digit), findsOneWidget);
      }
    });

    testWidgets('pegar sin digitos avisa que no hay codigo', (tester) async {
      _clipboard(tester, 'hola');
      await _pump(
        tester,
        OtpField(controller: TextEditingController(), note: 'Demo'),
      );

      await tester.tap(find.text('Pegar código'));
      await tester.pumpAndSettle();

      expect(find.text('No encontramos un código copiado'), findsOneWidget);
    });

    testWidgets(
      'el lector de pantalla anuncia el campo, su valor y lo activa',
      (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final controller = TextEditingController();
        await _pump(tester, OtpField(controller: controller));

        await tester.enterText(find.byType(TextField), '123');
        await tester.pump();

        final node = tester.getSemantics(
          find.bySemanticsLabel('Código de 6 dígitos'),
        );
        final data = node.getSemanticsData();
        expect(data.flagsCollection.isTextField, isTrue);
        expect(data.value, '123');
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        semantics.dispose();
      },
    );

    testWidgets('success deja las casillas de solo lectura', (tester) async {
      final controller = TextEditingController(text: '123456');
      await _pump(tester, OtpField(controller: controller, success: true));

      expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
      expect(find.text('Pegar código'), findsNothing);
    });
  });
}
