import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/document_detail.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

import '../../../support/document_detail_fixtures.dart';

void main() {
  final invoice = fullDoc();

  group('formatDateAndTime', () {
    test('splits the Caracas date and the time with seconds', () {
      expect(
        formatDateAndTime(DateTime.utc(2026, 10, 28, 15, 40, 47)),
        ('28/10/2026', '11:40:47 a. m.'),
      );
    });
  });

  group('formatDateTimeLabel', () {
    test('morning in Caracas time with a. m.', () {
      expect(
        formatDateTimeLabel(DateTime.parse('2026-10-30T07:31:00-04:00')),
        '30/10/2026, 07:31 a. m.',
      );
    });

    test('afternoon with p. m. regardless of the phone zone', () {
      // 19:05 UTC es 15:05 en Caracas.
      expect(
        formatDateTimeLabel(DateTime.utc(2026, 10, 30, 19, 5)),
        '30/10/2026, 03:05 p. m.',
      );
    });

    test('midnight and noon are 12', () {
      expect(
        formatDateTimeLabel(DateTime.utc(2026, 10, 30, 4)),
        '30/10/2026, 12:00 a. m.',
      );
      expect(
        formatDateTimeLabel(DateTime.utc(2026, 10, 30, 16)),
        '30/10/2026, 12:00 p. m.',
      );
    });

    test('with seconds drops the comma', () {
      expect(
        formatDateTimeLabel(
          DateTime.parse('2026-10-30T07:31:09-04:00'),
          withSeconds: true,
        ),
        '30/10/2026 07:31:09 a. m.',
      );
    });
  });

  group('proformaSignState', () {
    final now = DateTime.parse('2026-11-20T12:00:00-04:00');

    DocumentDetail detail({
      FiscalDocumentType type = FiscalDocumentType.proforma,
      FiscalDocumentStatus status = FiscalDocumentStatus.proformaOpen,
      DateTime? expiresAt,
      String? invoiceId,
      bool received = false,
    }) => DocumentDetail(
      document: fullDoc(
        type: type,
        status: status,
        expiresAt: expiresAt,
        invoiceId: invoiceId,
      ),
      received: received,
      accountName: 'ACME',
    );

    test('an open proforma that is not due is signable', () {
      expect(
        proformaSignState(
          detail(expiresAt: DateTime.parse('2026-11-20T12:00:01-04:00')),
          now: now,
        ),
        isA<ProformaSignable>(),
      );
    });

    test('an open proforma without a due date is signable', () {
      expect(proformaSignState(detail(), now: now), isA<ProformaSignable>());
    });

    test('an open proforma past its due date is expired, also at the exact '
        'instant', () {
      for (final due in [
        '2026-11-20T12:00:00-04:00',
        '2026-11-19T09:00:00-04:00',
      ]) {
        expect(
          proformaSignState(detail(expiresAt: DateTime.parse(due)), now: now),
          isA<ProformaExpired>(),
          reason: due,
        );
      }
    });

    test('the core marking it expired is enough', () {
      expect(
        proformaSignState(
          detail(status: FiscalDocumentStatus.proformaExpired),
          now: now,
        ),
        isA<ProformaExpired>(),
      );
    });

    test('a converted proforma carries its invoice id', () {
      final state = proformaSignState(
        detail(
          status: FiscalDocumentStatus.proformaConverted,
          invoiceId: 'inv-1',
        ),
        now: now,
      );

      expect((state! as ProformaConverted).invoiceId, 'inv-1');
      expect(
        (proformaSignState(
                  detail(status: FiscalDocumentStatus.proformaConverted),
                  now: now,
                )!
                as ProformaConverted)
            .invoiceId,
        isNull,
      );
    });

    test('the receiver comes first: no signing, no opening the invoice', () {
      for (final status in [
        FiscalDocumentStatus.proformaOpen,
        FiscalDocumentStatus.proformaConverted,
        FiscalDocumentStatus.proformaExpired,
      ]) {
        expect(
          proformaSignState(detail(status: status, received: true), now: now),
          isA<ProformaReceived>(),
          reason: '$status',
        );
      }
    });

    test('a document that is not a proforma has no state', () {
      expect(
        proformaSignState(
          detail(
            type: FiscalDocumentType.invoice,
            status: FiscalDocumentStatus.issued,
          ),
          now: now,
        ),
        isNull,
      );
    });
  });

  group('taxRows', () {
    test('only the non zero rows, exempt first and IGTF last', () {
      final doc = fullDoc(exempt: 5000, igtf: 700);
      expect(taxRows(doc.totals), [
        ('Exento', 5000),
        ('Base imponible 16 %', 20000000),
        ('I.V.A. 16 %', 3200000),
        ('IGTF 3 %', 700),
      ]);
    });

    test('the additional rows only when the document uses A', () {
      const t = FiscalDocumentTotals(
        generalBase: 10000,
        reducedBase: 0,
        exempt: 0,
        generalVat: 1600,
        reducedVat: 0,
        totalVat: 32600,
        subtotal: 110000,
        total: 142600,
        igtf: 0,
        totalToPay: 142600,
        additionalBase: 100000,
        additionalVat: 31000,
      );

      expect(taxRows(t), [
        ('Base imponible 16 %', 10000),
        ('I.V.A. 16 %', 1600),
        ('Base imponible 16 % + 15 %', 100000),
        // 16 % de 1.000,00 = 160,00; el resto de 310,00 es el 15 %.
        ('IVA 16 % (base adicional)', 16000),
        ('IVA 15 % adicional', 15000),
      ]);
      expect(lineRateText('A'), 'IVA 16 % + 15 % (adicional suntuario)');
    });

    test('the discount row only when the document has one (10/12)', () {
      const t = FiscalDocumentTotals(
        generalBase: 45000,
        reducedBase: 0,
        exempt: 0,
        generalVat: 7200,
        reducedVat: 0,
        totalVat: 7200,
        subtotal: 45000,
        total: 52200,
        igtf: 0,
        totalToPay: 52200,
        discount: 5000,
      );

      expect(taxRows(t), [
        ('Descuento', 5000),
        ('Base imponible 16 %', 45000),
        ('I.V.A. 16 %', 7200),
      ]);
      expect(
        [for (final (l, _) in taxRows(fullDoc().totals)) l],
        isNot(contains('Descuento')),
      );
    });

    test('no reduced rows when the reduced base is zero', () {
      final labels = [for (final (l, _) in taxRows(fullDoc().totals)) l];
      expect(labels, ['Base imponible 16 %', 'I.V.A. 16 %']);
    });
  });

  group('creditDueDate', () {
    test('a credit invoice is due on the issue date plus its days', () {
      final doc = fullDoc(paymentCondition: 'CREDITO', creditDays: 30);

      expect(creditDueDate(doc), DateTime.parse('2026-11-27T10:00:00-04:00'));
      expect(
        documentConditionFacts(doc),
        containsAllInOrder([
          ('Condición de pago', 'Crédito a 30 días'),
          ('Vence el', formatShortDate(creditDueDate(doc)!)),
        ]),
      );
    });

    test('takes vencePagoEl when the core sends it', () {
      final due = DateTime.parse('2026-12-01T00:00:00-04:00');
      final doc = fullDoc(
        paymentCondition: 'CREDITO',
        creditDays: 30,
        paymentDueAt: due,
      );
      expect(creditDueDate(doc), due);
    });

    test('never takes venceEl, the validity of a proforma', () {
      final doc = fullDoc(
        paymentCondition: 'CREDITO',
        creditDays: 30,
        expiresAt: DateTime.parse('2026-12-24T00:00:00-04:00'),
      );
      expect(creditDueDate(doc), DateTime.parse('2026-11-27T10:00:00-04:00'));
    });

    test('nothing for cash invoices or proformas', () {
      expect(creditDueDate(fullDoc()), isNull);
      expect(
        creditDueDate(
          fullDoc(
            type: FiscalDocumentType.proforma,
            paymentCondition: 'CREDITO',
            creditDays: 30,
          ),
        ),
        isNull,
      );
      expect(
        [for (final (l, _) in documentConditionFacts(fullDoc())) l],
        isNot(contains('Vence el')),
      );
    });
  });

  group('texts', () {
    test('titles and file names', () {
      expect(documentTitle(invoice), 'Factura Nº 000086');
      expect(
        documentTitle(fullDoc(type: FiscalDocumentType.creditNote)),
        'Nota de crédito Nº 000086',
      );
      expect(
        documentXmlFileName(fullDoc(type: FiscalDocumentType.debitNote)),
        'nota-de-debito-000086.xml',
      );
      expect(documentXmlFileName(invoice), 'factura-000086.xml');
    });

    test('share text carries the issuer, the amount and the QR URL', () {
      expect(
        documentShareText(invoice),
        'Factura Nº 000086 de EDITORIAL CARABOBO C.A por Bs. 232.000,00. '
        'Verifícala en https://verificar.example.test/factura?c=86',
      );
    });

    test('vat line with and without the foreign equivalent', () {
      expect(
        vatSummaryLine(invoice),
        r'IVA Bs. 32.000,00, equivale a US$ 356,92',
      );
      expect(
        vatSummaryLine(fullDoc(foreignEquivalentCents: null)),
        'IVA Bs. 32.000,00',
      );
    });
  });
}
