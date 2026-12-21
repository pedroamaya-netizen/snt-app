import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_back_button.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/task_title.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_result_view.dart';

void main() {
  var closed = 0;

  Future<void> pump(WidgetTester tester, {int? amount}) async {
    closed = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: InvoicingResultView(
          processName: 'Nueva proforma',
          totalSteps: 4,
          title: 'Proforma guardada',
          message: 'Cuando tu cliente la apruebe, conviértela en factura.',
          amountCents: amount,
          onClose: () => closed++,
          actions: [
            AppButton.primary(label: 'Ver la proforma', onPressed: () {}),
          ],
          children: const [Text('Proforma Nº PF-000002')],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('the body does not repeat the process name and is centered', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(TaskTitle), findsNothing);
    expect(find.text('Nueva proforma'), findsOneWidget);
    final outcome = tester.widget<OutcomeView>(find.byType(OutcomeView));
    expect(outcome.centered, isTrue);
    expect(outcome.title, 'Proforma guardada');
    expect(find.text('Proforma Nº PF-000002'), findsOneWidget);
  });

  testWidgets('shows the big amount only when given', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('invoicing_result_amount')), findsNothing);

    await pump(tester, amount: 1160);
    expect(find.text('Bs. 11,60'), findsOneWidget);
  });

  testWidgets('the actions are pinned below the scroll and the X closes', (
    tester,
  ) async {
    await pump(tester);

    final button = find.text('Ver la proforma');
    expect(button, findsOneWidget);
    expect(
      find.ancestor(of: button, matching: find.byType(SingleChildScrollView)),
      findsNothing,
    );

    final close = tester.widget<AppBackButton>(find.byType(AppBackButton));
    expect(close.close, isTrue);
    await tester.tap(find.byType(AppBackButton));
    await tester.pump();
    expect(closed, 1);
  });
}
