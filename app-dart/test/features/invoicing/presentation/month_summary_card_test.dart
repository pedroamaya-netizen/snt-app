import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/month_summary_card.dart';

const _summary = MonthSummary(
  year: 2026,
  month: 10,
  documentCount: 3,
  billedCents: 150000,
  vatCents: 22000,
  isFallback: false,
  invoiceCount: 2,
  creditNoteCount: 1,
  igtfCents: 300,
  rateRows: [
    RateReportRow(rate: VatRate.exempt, baseCents: 5000, vatCents: 0),
    RateReportRow(rate: VatRate.general, baseCents: 50000, vatCents: 8000),
    RateReportRow(
      rate: VatRate.additional,
      baseCents: 100000,
      vatCents: 31000,
      generalVatCents: 16000,
      extraVatCents: 15000,
    ),
  ],
);

Future<void> _pump(WidgetTester tester, MonthSummary summary) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MonthSummaryCard(summary: summary),
          ),
        ),
      ),
    );

int _amountIn(WidgetTester tester, String key) => tester
    .widget<BolivaresAmount>(
      find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(BolivaresAmount),
      ),
    )
    .cents;

void main() {
  testWidgets('the Reporte X is folded until asked for', (tester) async {
    await _pump(tester, _summary);

    expect(find.byKey(const Key('report_x_toggle')), findsOneWidget);
    expect(find.byKey(const Key('report_x')), findsNothing);
    expect(find.text('Ver el IVA por alícuota'), findsOneWidget);

    await tester.tap(find.byKey(const Key('report_x_toggle')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('report_x')), findsOneWidget);
    expect(find.text('Ocultar el IVA por alícuota'), findsOneWidget);
  });

  testWidgets('shows the VAT by rate, the total and the counts', (
    tester,
  ) async {
    await _pump(tester, _summary);
    await tester.tap(find.byKey(const Key('report_x_toggle')));
    await tester.pumpAndSettle();

    expect(find.text('Exento'), findsOneWidget);
    expect(find.text('16 %'), findsOneWidget);
    expect(find.text('16 % + 15 % adicional'), findsOneWidget);
    expect(find.text('del 16 %'), findsOneWidget);
    expect(find.text('del 15 % adicional'), findsOneWidget);
    expect(
      _amountIn(tester, 'report_x_vat_G'),
      8000,
    );
    expect(
      _amountIn(tester, 'report_x_vat_A'),
      31000,
    );
    expect(find.byKey(const Key('report_x_vat_E')), findsNothing);
    expect(
      tester
          .widget<BolivaresAmount>(find.byKey(const Key('report_x_vat_total')))
          .cents,
      22000,
    );
    expect(find.text('2 · 1 · 0'), findsOneWidget);
    expect(find.text('IGTF percibido'), findsOneWidget);
  });

  testWidgets('without movement there is no link', (tester) async {
    await _pump(
      tester,
      const MonthSummary(
        year: 2026,
        month: 10,
        documentCount: 0,
        billedCents: 0,
        vatCents: 0,
        isFallback: false,
      ),
    );

    expect(find.byKey(const Key('report_x_toggle')), findsNothing);
  });

  testWidgets('fits 320px at 160% text', (tester) async {
    tester.view.physicalSize = const Size(320, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(320, 4000),
            textScaler: TextScaler.linear(1.6),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: MonthSummaryCard(summary: _summary),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('report_x_toggle')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
