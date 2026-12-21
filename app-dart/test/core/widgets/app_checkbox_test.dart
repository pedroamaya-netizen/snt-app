import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';

import '../../support/load_app_fonts.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('AppCheckbox', () {
    testWidgets('small usa texto de 13 en gris y una casilla de 18', (
      tester,
    ) async {
      await _pump(
        tester,
        AppCheckbox(
          value: false,
          label: 'Recordarme',
          small: true,
          onChanged: (_) {},
        ),
      );

      final text = tester.widget<Text>(find.text('Recordarme'));
      expect(text.style?.fontSize, 13);
      expect(
        tester.getSize(find.byKey(const Key('app-checkbox-box'))),
        const Size(18, 18),
      );
    });

    testWidgets('tocar la etiqueta notifica el valor invertido', (
      tester,
    ) async {
      bool? received;
      await _pump(
        tester,
        AppCheckbox(
          value: false,
          label: 'Recordar usuario',
          onChanged: (value) => received = value,
        ),
      );

      await tester.tap(find.text('Recordar usuario'));
      await tester.pumpAndSettle();

      expect(received, isTrue);
    });

    testWidgets('marcado, notifica false al tocar', (tester) async {
      bool? received;
      await _pump(
        tester,
        AppCheckbox(
          value: true,
          label: 'Recordar usuario',
          onChanged: (value) => received = value,
        ),
      );

      await tester.tap(find.text('Recordar usuario'));
      await tester.pumpAndSettle();

      expect(received, isFalse);
    });

    testWidgets('con onChanged null no responde al tap', (tester) async {
      await _pump(
        tester,
        const AppCheckbox(
          value: false,
          label: 'Recordar usuario',
          onChanged: null,
        ),
      );

      final inkWell = tester.widget<InkWell>(find.byType(InkWell));
      expect(inkWell.onTap, isNull);
    });

    testWidgets('expone rol y estado en la semantica', (tester) async {
      await _pump(
        tester,
        const AppCheckbox(
          value: true,
          label: 'Recordar usuario',
          onChanged: null,
        ),
      );

      // isSemantics y no una comparacion de flags: chequea solo lo que importa
      // —el rol de casilla y que este marcada— sin atarse al resto del nodo.
      expect(
        tester.getSemantics(find.text('Recordar usuario')),
        isSemantics(hasCheckedState: true, isChecked: true),
      );
    });

    testWidgets('respeta el area tactil minima', (tester) async {
      await _pump(
        tester,
        AppCheckbox(
          value: false,
          label: 'Recordar usuario',
          onChanged: (_) {},
        ),
      );

      final size = tester.getSize(find.byType(AppCheckbox));
      expect(
        size.height,
        greaterThanOrEqualTo(AppSizes.minTouchTarget),
      );
    });
  });
}
