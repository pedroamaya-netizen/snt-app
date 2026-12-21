import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';
import 'package:seniat/features/invoicing/domain/quantity_logic.dart';

ContingencyItem _item(double quantity, int priceCents) => ContingencyItem(
  description: 'Tela',
  quantity: quantity,
  priceCents: priceCents,
  vat: VatRate.general,
);

void main() {
  group('itemQuantityOf', () {
    test('reads comma or point, with up to six decimals', () {
      expect(itemQuantityOf('2'), 2);
      expect(itemQuantityOf('2,5'), 2.5);
      expect(itemQuantityOf('2.5'), 2.5);
      expect(itemQuantityOf('0,000001'), 0.000001);
      expect(itemQuantityOf('12,345678'), 12.345678);
    });

    test('is null when it is not a number', () {
      expect(itemQuantityOf(''), isNull);
      expect(itemQuantityOf('abc'), isNull);
      expect(itemQuantityOf('1,2,3'), isNull);
      expect(itemQuantityOf('1,1234567'), isNull);
    });
  });

  group('itemQuantityProblem', () {
    test('accepts what is above zero up to 99.999', () {
      for (final ok in ['1', '0,5', '0,000001', '2.75', '99999', '99999,5']) {
        // 99999,5 pasa del maximo: se prueba aparte.
        if (ok == '99999,5') continue;
        expect(itemQuantityProblem(ok), isNull, reason: ok);
      }
    });

    test('rejects empty, zero, too many decimals and too big', () {
      expect(itemQuantityProblem(''), 'Indica la cantidad.');
      expect(itemQuantityProblem('0'), 'Indica la cantidad.');
      expect(itemQuantityProblem('0,0'), 'Indica la cantidad.');
      expect(
        itemQuantityProblem('1,1234567'),
        'Usa un número, con hasta 6 decimales.',
      );
      expect(itemQuantityProblem('99999,5'), 'Máximo 99.999.');
      expect(itemQuantityProblem('100000'), 'Máximo 99.999.');
    });
  });

  group('amountCentsOf (half-up al centimo, sin errores de coma flotante)', () {
    test('whole quantities are as before', () {
      expect(amountCentsOf(3, 1050), 3150);
      expect(amountCentsOf(1, 1), 1);
    });

    test('decimals multiply exactly', () {
      expect(amountCentsOf(2.5, 1000), 2500);
      expect(amountCentsOf(0.25, 10000), 2500);
      expect(amountCentsOf(1.5, 333), 500); // 499,5 sube a 500.
    });

    test('rounds half up at the cent', () {
      // 1,005 x Bs. 1,00 = 100,5 centimos: sube a 101 (con double daba 100).
      expect(amountCentsOf(1.005, 100), 101);
      expect(amountCentsOf(0.333333, 300), 100);
      expect(amountCentsOf(0.000001, 100), 0);
      expect(amountCentsOf(0.000005, 100000), 1);
    });

    test('does not overflow with a very high price', () {
      expect(amountCentsOf(99999.999999, 100000000000), 9999999999900000);
    });

    test('the item and the totals use it', () {
      final item = _item(1.005, 100);
      expect(item.amountCents, 101);
      expect(computeTotals([item]).baseCents, 101);
    });
  });

  group('formatQuantity', () {
    test('no trailing zeros and a comma', () {
      expect(formatQuantity(1), '1');
      expect(formatQuantity(2.5), '2,5');
      expect(formatQuantity(0.000001), '0,000001');
      expect(formatQuantity(1000.25), '1000,25');
    });
  });

  group('itemQuantityJson', () {
    test('whole goes without decimals', () {
      expect(itemQuantityJson(2), 2);
      expect(itemQuantityJson(2), isA<int>());
      expect(itemQuantityJson(2.5), 2.5);
    });

    test('the proforma request carries cantidad as a number', () {
      final request = ProformaRequest(
        issuer: const FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
        receiver: const FiscalParty(taxId: 'J403456789', name: 'CLIENTE C.A.'),
        place: 'Caracas',
        items: [_item(2.5, 1000), _item(3, 500)],
        form: PaymentForm.bolivares,
        condition: PaymentCondition.cash,
      );
      final items = request.toJson()['items'] as List;
      expect((items[0] as Map)['cantidad'], 2.5);
      expect((items[1] as Map)['cantidad'], 3);
    });

    test('the signed text of a note keeps whole quantities as before', () {
      final text = noteSigningIntent(
        kind: NoteKind.credit,
        invoiceId: 'inv-1',
        reason: 'Devolución',
        items: [_item(2, 1000)],
        idempotencyKey: 'k',
        adjustmentType: NoteAdjustmentType.returned,
      );
      expect(text, matches(RegExp(r'item=4:Tela\|2\|10(\.0)?\|G')));
      expect(text, isNot(contains('|2.0|')));
    });
  });
}
