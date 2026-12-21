import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_pending_view.dart';

import '../../../../support/navigation_bar.dart';

void main() {
  Future<void> pumpView(
    WidgetTester tester, {
    VoidCallback? onBack,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        home: InvoicingPendingView(title: 'Nueva factura', onBack: onBack),
      ),
    );
  }

  testWidgets('muestra el titulo, En construccion y el mensaje', (
    tester,
  ) async {
    await pumpView(tester);

    expect(find.text('Nueva factura'), findsOneWidget);
    expect(find.text('En construcción'), findsOneWidget);
    expect(
      find.text('Esta parte de la facturación todavía no está lista.'),
      findsOneWidget,
    );
  });

  testWidgets('sin onBack no hay boton de volver', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpView(tester);

    expect(find.bySemanticsLabel('Volver'), findsNothing);
    semantics.dispose();
  });

  testWidgets('con onBack el toque lo llama', (tester) async {
    final semantics = tester.ensureSemantics();
    var calls = 0;
    await pumpView(tester, onBack: () => calls++);

    await tester.tap(find.bySemanticsLabel('Volver'));

    expect(calls, 1);
    semantics.dispose();
  });

  testWidgets('responsive: 320 px y texto al 160 % sin desbordes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    simulateNavigationBar(tester);

    await pumpView(
      tester,
      onBack: () {},
      textScaler: const TextScaler.linear(1.6),
    );

    expect(tester.takeException(), isNull);
    expectListsClearNavigationBar(tester);
  });
}
