import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/presentation/widgets/reference_currency_field.dart';

final _usd = ExchangeRate(rate: 650, valueDate: DateTime(2026, 11, 20));
final _eur = ExchangeRate(
  currency: 'EUR',
  name: 'Euro',
  rate: 1014.0371,
  valueDate: DateTime(2026, 11, 20),
);

void main() {
  late List<String> chosen;

  setUp(() => chosen = []);

  Future<void> pump(
    WidgetTester tester,
    List<ExchangeRate> options, {
    String currency = 'USD',
    String? notice,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: ReferenceCurrencyField(
          currency: currency,
          options: options,
          fallbackNotice: notice,
          onChanged: chosen.add,
        ),
      ),
    ),
  );

  test('shows with any rate; there is a choice with more than one', () {
    expect(ReferenceCurrencyField.shows(const [], null), isFalse);
    expect(ReferenceCurrencyField.shows(const [], 'aviso'), isTrue);
    expect(ReferenceCurrencyField.shows([_usd], null), isTrue);
    expect(ReferenceCurrencyField.hasChoice([_usd]), isFalse);
    expect(ReferenceCurrencyField.hasChoice([_usd, _eur]), isTrue);
  });

  testWidgets('chooses another currency and does not repeat the rate', (
    tester,
  ) async {
    await pump(tester, [_usd, _eur]);

    expect(find.text('USD · Dólar estadounidense'), findsOneWidget);
    expect(find.textContaining('Tasa BCV'), findsNothing);
    await tester.tap(find.byKey(const Key('reference_currency')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EUR · Euro').last);
    await tester.pumpAndSettle();

    expect(chosen, ['EUR']);
  });

  testWidgets('a single currency is shown but cannot be changed', (
    tester,
  ) async {
    await pump(tester, [_usd]);

    expect(find.text('Moneda de referencia'), findsOneWidget);
    expect(find.text('USD · Dólar estadounidense'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reference_currency')));
    await tester.pumpAndSettle();

    expect(find.text('Moneda de referencia'), findsOneWidget);
    expect(chosen, isEmpty);
  });

  testWidgets('without rates only the fallback notice remains', (
    tester,
  ) async {
    await pump(tester, const [], notice: 'Se volvió al dólar.');

    expect(find.byKey(const Key('reference_currency')), findsNothing);
    expect(find.text('Se volvió al dólar.'), findsOneWidget);
  });
}
