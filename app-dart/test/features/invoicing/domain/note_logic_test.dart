import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/issuer_condition.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';

import '../../../support/document_detail_fixtures.dart';

FiscalDocumentReference _ref(String id) => FiscalDocumentReference(
  id: id,
  type: FiscalDocumentType.invoice,
  number: '000086',
  controlNumber: null,
  issuedAt: DateTime.utc(2026, 10, 28),
);

FiscalDocument _credit(
  String id,
  String invoiceId, {
  int base = 1000,
  FiscalDocumentType type = FiscalDocumentType.creditNote,
  FiscalDocumentStatus status = FiscalDocumentStatus.issued,
}) => fullDoc(
  id: id,
  type: type,
  status: status,
  generalBase: base,
  generalVat: 0,
  reference: _ref(invoiceId),
);

void main() {
  // Total de la factura: 20.000.000 + 3.200.000 centimos.
  final invoice = fullDoc(id: 'inv-1');

  group('creditedCents', () {
    test('sums only the credit notes that reference the invoice', () {
      final issued = [
        _credit('c1', 'inv-1'),
        _credit('c2', 'inv-1', base: 500),
        _credit('c3', 'otra-factura', base: 9999),
        _credit('d1', 'inv-1', base: 7777, type: FiscalDocumentType.debitNote),
        _credit(
          'c4',
          'inv-1',
          base: 4444,
          status: FiscalDocumentStatus.annulled,
        ),
      ];

      expect(creditedCents(invoice, issued), 1500);
    });

    test('is zero without credit notes', () {
      expect(creditedCents(invoice, const []), 0);
    });
  });

  group('availableCreditCents', () {
    test('is the invoice total minus what was credited', () {
      final issued = [_credit('c1', 'inv-1', base: 3200000)];

      expect(availableCreditCents(invoice, issued), 20000000);
    });

    test('is never negative', () {
      final issued = [_credit('c1', 'inv-1', base: 99999999)];

      expect(availableCreditCents(invoice, issued), 0);
    });
  });

  test('the note preview is in bolivares without IGTF, as the core issues '
      'it', () {
    final foreign = fullDoc(
      id: 'inv-2',
      igtf: 480000,
      paymentForm: 'DIVISAS',
    );
    final doc = noteDraftDocument(
      invoice: foreign,
      kind: NoteKind.credit,
      reason: 'Se cobró la tarifa vieja',
      items: const [
        ContingencyItem(
          description: 'Descuento',
          quantity: 1,
          priceCents: 10000,
          vat: VatRate.general,
        ),
      ],
      now: DateTime.utc(2026, 11, 18),
      issuerVatCondition: null,
    );

    expect(doc.paymentForm, 'BOLIVARES');
    expect(doc.paymentCondition, 'CONTADO');
    expect(doc.creditDays, isNull);
    expect(doc.totals.igtf, 0);
    expect(doc.totals.totalToPay, doc.totals.total);
    expect(doc.totals.total, 11600);
  });

  test('the note preview carries the adjustment type and the reason', () {
    final doc = noteDraftDocument(
      invoice: fullDoc(id: 'inv-2'),
      kind: NoteKind.credit,
      reason: 'Devolvió la camisa',
      adjustmentType: NoteAdjustmentType.returned,
      items: const [
        ContingencyItem(
          description: 'Camisa',
          quantity: 1,
          priceCents: 10000,
          vat: VatRate.general,
        ),
      ],
      now: DateTime.utc(2026, 12, 10),
      issuerVatCondition: null,
    );

    expect(doc.adjustmentType, NoteAdjustmentType.returned);
    expect(doc.reason, 'Devolvió la camisa');
  });

  group('motivo libre de la nota de credito', () {
    test('is required and up to 250 UTF-16 units, like the core', () {
      expect(noteReasonError(''), 'Escribe el motivo.');
      expect(noteReasonError('   '), 'Escribe el motivo.');
      expect(noteReasonError('a' * 250), isNull);
      expect(noteReasonError('a' * 251), contains('250'));
      // Un emoji ocupa dos unidades, como en Java.
      expect(noteReasonError('😀' * 126), contains('250'));
    });

    test('a discount, rebate or bonus after the sale is not accepted', () {
      for (final text in [
        'Descuento por pronto pago',
        'Se aplicó una REBAJA',
        'Bonificación al cliente',
        'bonificacion acordada',
      ]) {
        expect(noteReasonError(text), noteDiscountReasonMessage, reason: text);
      }
      expect(noteReasonError('Devolvió la camisa'), isNull);
      expect(noteReasonIsDiscount('Error en el precio'), isFalse);
    });

    test('travels trimmed and in a single line', () {
      expect(noteReasonText('  Se cobró\r\nde más \n'), 'Se cobró de más');
    });

    test('the adjustment types are the three of the core', () {
      expect(NoteAdjustmentType.values.map((t) => t.code), [
        'ERROR_PRECIO',
        'DEVOLUCION',
        'ANULACION',
      ]);
      expect(
        NoteAdjustmentType.fromCode('DEVOLUCION'),
        NoteAdjustmentType.returned,
      );
      expect(NoteAdjustmentType.fromCode('DESCUENTO'), isNull);
      expect(
        NoteAdjustmentType.fromLegacyReason('Anulación de la operación'),
        NoteAdjustmentType.annulment,
      );
      expect(
        NoteAdjustmentType.fromLegacyReason('Descuento posterior'),
        isNull,
      );
      // La credito ya no tiene motivos fijos; la debito conserva los suyos.
      expect(NoteKind.credit.reasons, isEmpty);
      expect(NoteKind.debit.reasons, hasLength(3));
    });
  });

  group('lineas con promocion o regalo (10/12)', () {
    FiscalDocumentLine line({
      int quantity = 2,
      int unit = 10000,
      int? discount = 5000,
    }) => FiscalDocumentLine(
      line: 1,
      description: 'Silla',
      quantity: quantity.toDouble(),
      unitPriceCents: unit,
      rateCode: 'G',
      rateLabel: '16 %',
      amountCents: quantity * unit,
      discountCents: discount,
      discountDescription: discount == null ? null : 'Promo',
    );

    test('credit proposes the net split over the quantity', () {
      expect(noteLineCreditSplit(line()), (2, 7500));
      expect(noteLineDefaultQuantity(NoteKind.credit, line()), 2);
      expect(noteLineDefaultPriceCents(NoteKind.credit, line()), 7500);
    });

    test('a net that does not split goes as 1 x net', () {
      final l = line(quantity: 3, discount: 1000);
      expect(noteLineCreditSplit(l), (1, 29000));
      expect(noteLineDefaultQuantity(NoteKind.credit, l), 1);
      expect(noteLineDefaultPriceCents(NoteKind.credit, l), 29000);
    });

    test('without discount it is the invoice line', () {
      expect(noteLineCreditSplit(line(discount: null)), (2, 10000));
    });

    test('the credit cap is the net of the line', () {
      expect(noteLinePriceError(NoteKind.credit, line(), 2, 7500), isNull);
      expect(
        noteLinePriceError(NoteKind.credit, line(), 2, 7501),
        contains('Bs. 150,00'),
      );
      // El debito no tiene tope.
      expect(noteLinePriceError(NoteKind.debit, line(), 2, 10000), isNull);
    });

    test('debit still starts empty', () {
      expect(noteLineDefaultQuantity(NoteKind.debit, line()), 1);
      expect(noteLineDefaultPriceCents(NoteKind.debit, line()), 0);
    });
  });

  group('lineas de la factura en la nota', () {
    const general = FiscalDocumentLine(
      line: 1,
      description: 'Elaboración de libros',
      quantity: 2,
      unitPriceCents: 5000,
      rateCode: 'G',
      rateLabel: '16 % (general)',
      amountCents: 10000,
    );
    const unknown = FiscalDocumentLine(
      line: 2,
      description: 'Libro importado',
      quantity: 1,
      unitPriceCents: 100,
      rateCode: 'X',
      rateLabel: 'Exonerado',
      amountCents: 100,
    );

    test('only lines with a known rate can be adjusted', () {
      final withUnknown = fullDoc(
        id: 'inv-3',
        lines: const [general, unknown],
      );

      expect(noteSelectableLines(withUnknown), [general]);
    });

    test('an additional line (A) is adjusted with its own rate', () {
      const additional = FiscalDocumentLine(
        line: 3,
        description: 'Caviar 50 g',
        quantity: 1,
        unitPriceCents: 13100,
        rateCode: 'A',
        rateLabel: '16 % + 15 % (adicional suntuario)',
        amountCents: 13100,
      );
      final invoice = fullDoc(id: 'inv-4', lines: const [general, additional]);

      expect(noteSelectableLines(invoice), [general, additional]);
      final item = noteItemOf(additional, quantity: 1, priceCents: 13100)!;
      expect(item.vat, VatRate.additional);
      final preview = noteDraftDocument(
        invoice: invoice,
        kind: NoteKind.credit,
        reason: 'Se cobró la tarifa vieja',
        items: [item],
        now: DateTime.utc(2026, 11, 24),
        issuerVatCondition: null,
      );
      expect(preview.totals.additionalBase, 13100);
      expect(preview.totals.additionalVat, 4061);
      expect(preview.totals.total, 17161);
    });

    test('a credit starts with every unit at its price (2 camisas, QA '
        '10/12); a debit starts with 1 and no price', () {
      expect(noteLineDefaultQuantity(NoteKind.credit, general), 2);
      expect(noteLineDefaultPriceCents(NoteKind.credit, general), 5000);
      expect(noteLineDefaultQuantity(NoteKind.debit, general), 1);
      expect(noteLineDefaultPriceCents(NoteKind.debit, general), 0);
    });

    test('a credit starts as 1 by the whole amount when the units do not '
        'split it exactly or have decimals', () {
      const uneven = FiscalDocumentLine(
        line: 4,
        description: 'Tornillos',
        quantity: 3,
        unitPriceCents: 3333,
        rateCode: 'G',
        rateLabel: '16 % (general)',
        amountCents: 10000,
      );
      const kilos = FiscalDocumentLine(
        line: 5,
        description: 'Queso',
        quantity: 2.5,
        unitPriceCents: 400,
        rateCode: 'G',
        rateLabel: '16 % (general)',
        amountCents: 1000,
      );
      expect(noteLineDefaultQuantity(NoteKind.credit, uneven), 1);
      expect(noteLineDefaultPriceCents(NoteKind.credit, uneven), 10000);
      expect(noteLineDefaultQuantity(NoteKind.credit, kilos), 1);
      expect(noteLineDefaultPriceCents(NoteKind.credit, kilos), 1000);
      expect(noteLineMaxQuantity(NoteKind.credit, kilos), 2);
    });

    test('a credit cannot return more units than invoiced', () {
      expect(noteLineMaxQuantity(NoteKind.credit, general), 2);
      expect(noteLineQuantityError(NoteKind.credit, general, 0), isNotNull);
      expect(noteLineQuantityError(NoteKind.credit, general, 2), isNull);
      expect(
        noteLineQuantityError(NoteKind.credit, general, 3),
        'No puede pasar de 2, la cantidad facturada.',
      );
      expect(noteLineQuantityError(NoteKind.debit, general, 30), isNull);
      expect(
        noteLineQuantityError(NoteKind.debit, general, noteMaxQuantity + 1),
        isNotNull,
      );
    });

    test('the price is required and a credit cannot exceed the line', () {
      expect(noteLinePriceError(NoteKind.credit, general, 2, 0), isNotNull);
      expect(noteLinePriceError(NoteKind.credit, general, 2, 5000), isNull);
      expect(noteLinePriceError(NoteKind.credit, general, 1, 10000), isNull);
      expect(
        noteLinePriceError(NoteKind.credit, general, 2, 5001),
        contains('No puede pasar de'),
      );
      expect(noteLinePriceError(NoteKind.debit, general, 2, 50000), isNull);
      expect(noteLineError(NoteKind.credit, general, 3, 1), contains('2'));
      expect(noteLineError(NoteKind.credit, general, 2, 5000), isNull);
    });

    test('the item keeps the description and rate with its quantity', () {
      final item = noteItemOf(general, quantity: 2, priceCents: 2500)!;
      expect(item.description, 'Elaboración de libros');
      expect(item.vat, VatRate.general);
      expect(item.quantity, 2);
      expect(item.priceCents, 2500);
      expect(noteItemOf(unknown, quantity: 1, priceCents: 50), isNull);
    });
  });

  test('the note preview points to the invoice with its total', () {
    final doc = noteDraftDocument(
      invoice: invoice,
      kind: NoteKind.credit,
      reason: 'Se cobró la tarifa vieja',
      items: const [
        ContingencyItem(
          description: 'Elaboración de libros',
          quantity: 1,
          priceCents: 10000,
          vat: VatRate.general,
        ),
      ],
      now: DateTime.utc(2026, 11, 18),
      issuerVatCondition: null,
    );

    expect(doc.reference?.number, invoice.number);
    expect(doc.reference?.totalCents, invoice.totals.total);
  });

  test('newIdempotencyKey is 32 hex chars and differs between calls', () {
    final a = newIdempotencyKey();
    final b = newIdempotencyKey();

    expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(b, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(a, isNot(b));
  });

  group('formal issuer legend in the note preview', () {
    FiscalDocument preview(
      IssuerVatCondition? today, {
      IssuerVatCondition? atInvoice,
    }) => noteDraftDocument(
      invoice: fullDoc(id: 'inv-2', issuerVatCondition: atInvoice),
      kind: NoteKind.debit,
      reason: 'Flete',
      items: const [
        ContingencyItem(
          description: 'Flete',
          quantity: 1,
          priceCents: 10000,
          vat: VatRate.general,
        ),
      ],
      now: DateTime.utc(2026, 12, 13),
      issuerVatCondition: today,
    );

    test('takes the condition of today, not the invoice one', () {
      final formal = preview(
        IssuerVatCondition.formal,
        atInvoice: IssuerVatCondition.ordinary,
      );
      final ordinary = preview(
        IssuerVatCondition.ordinary,
        atInvoice: IssuerVatCondition.formal,
      );

      expect(documentLegends(formal).formal, formalIssuerLegend);
      expect(documentLegends(ordinary).formal, isNull);
    });

    test('without the condition of today there is no legend', () {
      final doc = preview(null, atInvoice: IssuerVatCondition.formal);

      expect(doc.issuer.vatCondition, isNull);
      expect(documentLegends(doc).formal, isNull);
    });
  });
}
