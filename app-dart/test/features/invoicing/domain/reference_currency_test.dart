import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';

import '../../../support/document_detail_fixtures.dart';

void main() {
  final usd = ExchangeRate(
    rate: 939.3233,
    valueDate: DateTime(2026, 12, 11),
    name: 'Dólar estadounidense',
  );
  final eur = ExchangeRate(
    currency: 'EUR',
    rate: 1014.0371,
    valueDate: DateTime(2026, 11, 20),
    name: 'Euro',
  );
  final cny = ExchangeRate(
    currency: 'CNY',
    rate: 131.5,
    valueDate: DateTime(2026, 12, 11),
  );

  group('referenceOptions', () {
    test('the list of the core as it comes', () {
      expect(referenceOptions([usd, eur], usd), [usd, eur]);
    });

    test('puts the dollar of the day first when the list lacks it', () {
      expect(referenceOptions([eur], usd), [usd, eur]);
    });

    test('without the list, only the dollar', () {
      expect(referenceOptions(null, usd), [usd]);
      expect(referenceOptions(null, null), isEmpty);
    });
  });

  group('resolveReferenceCurrency', () {
    test('keeps the chosen one while it has a rate', () {
      expect(resolveReferenceCurrency('EUR', [usd, eur]), (
        currency: 'EUR',
        fellBack: false,
      ));
    });

    test('nothing chosen is USD without notice', () {
      expect(resolveReferenceCurrency(null, const []), (
        currency: 'USD',
        fellBack: false,
      ));
    });

    test('falls back to USD with notice when the chosen one is gone', () {
      expect(resolveReferenceCurrency('EUR', [usd]), (
        currency: 'USD',
        fellBack: true,
      ));
      expect(
        referenceFallbackNotice('EUR', [eur]),
        'El euro (EUR) ya no tiene tasa BCV vigente: el equivalente vuelve a '
        'mostrarse en dólares (USD).',
      );
    });
  });

  group('texts', () {
    test('names and options', () {
      expect(referenceCurrencyName('CNY', [cny]), 'Yuan chino');
      expect(referenceCurrencyName('EUR', [eur]), 'Euro');
      expect(referenceCurrencyName('XXX'), 'XXX');
      expect(referenceOptionLabel('EUR', [eur]), 'EUR · Euro');
    });

    test('amounts with the symbol of each currency', () {
      expect(formatReferenceCents(12345, 'EUR'), '€ 123,45');
      expect(formatReferenceCents(12345, 'USD'), r'US$ 123,45');
      expect(formatReferenceCents(100000, 'RUB'), '₽ 1.000,00');
      expect(formatReferenceCents(5, 'XXX'), '0,05 XXX');
    });

    test('the rate with its value date, as a calendar date', () {
      expect(
        referenceRateLabel(eur),
        'Tasa BCV EUR: Bs. 1.014,0371 · fecha valor 20/11/2026',
      );
    });
  });

  group('equivalents', () {
    test('a draft divides by the rate like the core', () {
      final e = draftCurrencyEquivalent(11600000, 11948000, eur)!;
      // 116.000,00 / 1.014,0371 = 114,39; 119.480,00 / 1.014,0371 = 117,83.
      expect(e.totalCents, 11439);
      expect(e.totalToPayCents, 11783);
      expect(e.currency, 'EUR');
      expect(draftCurrencyEquivalent(100, 100, null), isNull);
    });

    test('the line of a document', () {
      final doc = fullDoc();
      expect(referenceEquivalentLine(doc), isNull);
      final withEquivalent = FiscalDocument(
        id: doc.id,
        type: doc.type,
        typeLabel: doc.typeLabel,
        number: doc.number,
        status: doc.status,
        issuedAt: doc.issuedAt,
        issuer: doc.issuer,
        receiver: doc.receiver,
        lines: doc.lines,
        pricesIncludeVat: doc.pricesIncludeVat,
        totals: doc.totals,
        currencyEquivalent: CurrencyEquivalent(
          currency: 'EUR',
          rate: 1014.0371,
          valueDate: DateTime(2026, 11, 20),
          totalCents: 22870,
          totalToPayCents: 22870,
        ),
      );
      expect(
        referenceEquivalentLine(withEquivalent),
        'Equivalente en EUR: € 228,70 (tasa BCV Bs. 1.014,0371 · fecha valor '
        '20/11/2026)',
      );
    });

    test('the dollar is not repeated apart', () {
      expect(showsReferenceEquivalent('USD'), isFalse);
      expect(showsReferenceEquivalent('EUR'), isTrue);
      final doc = fullDoc(
        currencyEquivalent: CurrencyEquivalent(
          currency: 'USD',
          rate: 650,
          valueDate: DateTime(2026, 11, 20),
          totalCents: 100,
          totalToPayCents: 100,
        ),
      );
      expect(referenceEquivalentLine(doc), isNull);
    });
  });
}
