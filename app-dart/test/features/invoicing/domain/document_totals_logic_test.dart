import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

/// Silla 2 x 100 G + Mesa 1 x 300 G, con la Silla regalada: el bien va como
/// un item normal y la promocion es una linea en negativo (18/12).
const _items = [
  ContingencyItem(
    description: 'Silla',
    quantity: 2,
    priceCents: 10000,
    vat: VatRate.general,
  ),
  ContingencyItem(
    description: 'Mesa',
    quantity: 1,
    priceCents: 30000,
    vat: VatRate.general,
  ),
];

void main() {
  group('computeDraftTotals con promociones (linea en negativo)', () {
    test('the promotion lowers the total, not the base or the IVA', () {
      // Una silla (100 + 16 de IVA) regalada.
      final t = computeDraftTotals(
        _items,
        promotions: const [
          DocumentPromotion(
            description: 'Promoción / Regalo: Silla',
            amountCents: 11600,
            giftLine: 1,
          ),
        ],
      );

      expect(t.baseOf(VatRate.general), 50000);
      expect(t.vatOf(VatRate.general), 8000);
      expect(t.subtotal, 50000);
      expect(t.totalVat, 8000);
      expect(t.gross, 58000);
      expect(t.promotions, 11600);
      expect(t.total, 58000 - 11600);
    });

    test('without promotions nothing changes', () {
      final t = computeDraftTotals(_items);

      expect(t.promotions, 0);
      expect(t.total, 58000);
    });

    test('prices with VAT: the promotion still leaves base and IVA alone', () {
      final t = computeDraftTotals(
        const [
          ContingencyItem(
            description: 'x',
            quantity: 1,
            priceCents: 11600,
            vat: VatRate.general,
          ),
        ],
        pricesIncludeVat: true,
        promotions: const [
          DocumentPromotion(
            description: 'Promo',
            amountCents: 1160,
            giftLine: 1,
          ),
        ],
      );

      expect(t.baseOf(VatRate.general), 10000);
      expect(t.vatOf(VatRate.general), 1600);
      expect(t.total, 11600 - 1160);
    });

    test('a full gift (price with IVA) leaves the total in zero', () {
      const gift = ContingencyItem(
        description: 'Regalo',
        quantity: 1,
        priceCents: 2000,
        vat: VatRate.general,
      );
      final t = computeDraftTotals(
        const [gift],
        promotions: [
          DocumentPromotion(
            description: 'Obsequio',
            amountCents: promotionCapCents(gift),
            giftLine: 1,
          ),
        ],
      );

      expect(promotionCapCents(gift), 2320);
      expect(t.total, 0);
      expect(t.baseOf(VatRate.general), 2000);
      expect(t.vatOf(VatRate.general), 320);
    });

    test('the cap per rate: additional 31 %, exempt has no IVA', () {
      const imported = ContingencyItem(
        description: 'Importado',
        quantity: 1,
        priceCents: 100000,
        vat: VatRate.additional,
      );
      const flour = ContingencyItem(
        description: 'Harina',
        quantity: 2,
        priceCents: 5000,
        vat: VatRate.exempt,
      );

      expect(promotionCapCents(imported), 131000);
      expect(promotionCapCents(flour), 10000);
    });

    test('the promotions never take more than the total', () {
      final t = computeDraftTotals(
        const [
          ContingencyItem(
            description: 'x',
            quantity: 1,
            priceCents: 1000,
            vat: VatRate.exempt,
          ),
        ],
        promotions: const [
          DocumentPromotion(description: 'a', amountCents: 800, giftLine: 1),
          DocumentPromotion(description: 'b', amountCents: 800, giftLine: 1),
        ],
      );

      expect(t.promotions, 1000);
      expect(t.total, 0);
    });
  });

  group('computeDraftTotals', () {
    test('rounds once per rate, half up, like the core', () {
      // 3 lineas de 0,05 al 16 %: 0,15 * 16 % = 0,024 -> 0,02 (no 3 x 0,01).
      final t = computeDraftTotals([
        for (var i = 0; i < 3; i++)
          ContingencyItem(
            description: '$i',
            quantity: 1,
            priceCents: 5,
            vat: VatRate.general,
          ),
      ]);
      expect(t.vatOf(VatRate.general), 2);
    });

    test('computeTotals uses the same numbers, less the promotions', () {
      final totals = computeTotals(
        _items,
        promotions: const [
          DocumentPromotion(description: 'x', amountCents: 5000, giftLine: 1),
        ],
      );
      expect(totals.baseCents, 50000);
      expect(totals.vatCents, 8000);
      expect(totals.totalCents, 53000);
    });
  });

  group('additional rate split', () {
    test('16 % of the base plus the rest of the core VAT', () {
      expect(additionalVatSplit(100000, 31000), (16000, 15000));
    });

    test('the two parts always add up to the core VAT', () {
      // 0,50 a 31 % = 0,155 -> 0,16; el 16 % es 0,08 y el resto 0,08.
      final (general, extra) = additionalVatSplit(50, 16);
      expect(general, 8);
      expect(extra, 8);
      expect(general + extra, 16);
    });

    test('labels', () {
      expect(baseRowLabel(VatRate.additional), 'Base imponible 16 % + 15 %');
      expect(baseRowLabel(VatRate.general), 'Base imponible 16 %');
      expect(baseRowLabel(VatRate.exempt), 'Monto exento (E)');
      expect(vatRowsOf(VatRate.general, 10000, 1600), [('IVA 16 %', 1600)]);
      expect(vatRowsOf(VatRate.additional, 100000, 31000), [
        ('IVA 16 % (base adicional)', 16000),
        ('IVA 15 % adicional', 15000),
      ]);
    });
  });

  group('promotion fields', () {
    test('the amount is capped by the price with IVA', () {
      expect(discountAmountProblem(20000, 20000), isNull);
      expect(discountAmountProblem(5000, 20000), isNull);
      expect(
        discountAmountProblem(20001, 20000),
        'No puede pasar del precio del producto con su IVA.',
      );
      expect(
        discountAmountProblem(0, 20000),
        'Escribe el monto de la promoción.',
      );
      expect(
        discountAmountProblem(100, 0),
        'Primero escribe el precio del producto.',
      );
    });

    test('the description is required', () {
      expect(discountDescriptionProblem('  '), isNotNull);
      expect(discountDescriptionProblem('Promoción 2x1'), isNull);
    });

    test('the percent of the PDF column', () {
      expect(discountPercentText(5000, 20000), '25,00 %');
      expect(discountPercentText(1, 3), '33,33 %');
      expect(discountPercentText(2, 3), '66,67 %');
      expect(discountPercentText(0, 20000), '0,00 %');
      expect(discountPercentText(100, 0), '0,00 %');
    });
  });
}
