import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/password_rules_checklist.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('con confirmacion agrega "Las dos claves coinciden"', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const PasswordRulesChecklist.strong(
          password: 'Abc_1234',
          confirmation: 'Abc_1234',
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Las dos claves coinciden: cumplida'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      _host(
        const PasswordRulesChecklist.strong(password: '', confirmation: ''),
      ),
    );
    expect(
      find.bySemanticsLabel('Las dos claves coinciden: pendiente'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('sin confirmacion no aparece la fila de coincidencia', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PasswordRulesChecklist.strong(password: 'Abc_1234')),
    );
    expect(find.text('Las dos claves coinciden'), findsNothing);
  });
}
