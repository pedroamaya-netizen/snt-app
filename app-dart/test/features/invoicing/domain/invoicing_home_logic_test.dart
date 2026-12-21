import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';

import '../../../support/fiscal_documents.dart';

void main() {
  final now = DateTime.parse('2026-10-30T12:00:00-04:00');

  group('summarizeMonth', () {
    test('sums the current month and counts its documents', () {
      final summary = summarizeMonth([
        fiscalDoc(id: 'a'),
        fiscalDoc(id: 'b', total: 23200, vat: 3200),
        fiscalDoc(id: 'old', issuedAt: '2026-09-15T10:00:00-04:00'),
      ], now);

      expect(summary.label, 'Octubre 2026');
      expect(summary.documentCount, 2);
      expect(summary.billedCents, 34800);
      expect(summary.vatCents, 4800);
      expect(summary.isFallback, isFalse);
    });

    test('falls back to the month of the latest document', () {
      final summary = summarizeMonth([
        fiscalDoc(id: 'sep', issuedAt: '2026-09-15T10:00:00-04:00'),
        fiscalDoc(id: 'aug', issuedAt: '2026-08-01T10:00:00-04:00'),
      ], now);

      expect(summary.label, 'Septiembre 2026');
      expect(summary.documentCount, 1);
      expect(summary.isFallback, isTrue);
    });

    test('is zero and not a fallback without documents', () {
      final summary = summarizeMonth([], now);

      expect(summary.label, 'Octubre 2026');
      expect(summary.documentCount, 0);
      expect(summary.billedCents, 0);
      expect(summary.isFallback, isFalse);
    });

    test('a credit note subtracts total and VAT', () {
      final summary = summarizeMonth([
        fiscalDoc(id: 'a'),
        fiscalDoc(
          id: 'nc',
          type: FiscalDocumentType.creditNote,
          total: 2320,
          vat: 320,
        ),
        fiscalDoc(
          id: 'nd',
          type: FiscalDocumentType.debitNote,
          total: 1160,
          vat: 160,
        ),
      ], now);

      expect(summary.billedCents, 11600 - 2320 + 1160);
      expect(summary.vatCents, 1600 - 320 + 160);
    });

    test('an annulled invoice still counts, the credit note offsets it', () {
      final summary = summarizeMonth([
        fiscalDoc(id: 'a', status: FiscalDocumentStatus.annulled),
        fiscalDoc(id: 'nc', type: FiscalDocumentType.creditNote),
      ], now);

      expect(summary.documentCount, 2);
      expect(summary.billedCents, 0);
    });

    test('proformas are left out', () {
      final summary = summarizeMonth([
        fiscalDoc(id: 'a'),
        fiscalDoc(
          id: 'p',
          type: FiscalDocumentType.proforma,
          status: FiscalDocumentStatus.proformaOpen,
          total: 99900,
        ),
      ], now);

      expect(summary.documentCount, 1);
      expect(summary.billedCents, 11600);
    });

    test('a document just after midnight UTC on the 1st is still October', () {
      // 02:00Z del 1 de noviembre son las 22:00 del 31 de octubre en Caracas.
      final summary = summarizeMonth([
        fiscalDoc(id: 'edge', issuedAt: '2026-11-01T02:00:00Z'),
      ], now);

      expect(summary.label, 'Octubre 2026');
      expect(summary.documentCount, 1);
      expect(summary.isFallback, isFalse);
    });

    test('the current month is also read in Caracas time', () {
      final summary = summarizeMonth(
        [fiscalDoc(id: 'a', issuedAt: '2026-10-31T10:00:00-04:00')],
        DateTime.parse('2026-11-01T02:00:00Z'),
      );

      expect(summary.isFallback, isFalse);
    });
  });

  group('Reporte X (18/12)', () {
    FiscalDocument doc(
      String id, {
      FiscalDocumentType type = FiscalDocumentType.invoice,
      int exempt = 0,
      int reducedBase = 0,
      int reducedVat = 0,
      int generalBase = 0,
      int generalVat = 0,
      int additionalBase = 0,
      int additionalVat = 0,
      int igtf = 0,
    }) {
      final vat = reducedVat + generalVat + additionalVat;
      final base = exempt + reducedBase + generalBase + additionalBase;
      return FiscalDocument(
        id: id,
        type: type,
        typeLabel: '',
        number: id,
        status: FiscalDocumentStatus.issued,
        issuedAt: DateTime.parse('2026-10-20T10:00:00-04:00'),
        issuer: const FiscalParty(taxId: 'J-40345678-9', name: 'E'),
        receiver: const FiscalParty(taxId: 'J-40123456-7', name: 'C'),
        lines: const [],
        pricesIncludeVat: false,
        totals: FiscalDocumentTotals(
          generalBase: generalBase,
          reducedBase: reducedBase,
          exempt: exempt,
          generalVat: generalVat,
          reducedVat: reducedVat,
          totalVat: vat,
          subtotal: base,
          total: base + vat,
          igtf: igtf,
          totalToPay: base + vat + igtf,
          additionalBase: additionalBase,
          additionalVat: additionalVat,
        ),
      );
    }

    test('splits base and VAT by rate and only lists those with movement', () {
      final summary = summarizeMonth([
        doc('a', generalBase: 10000, generalVat: 1600, exempt: 5000),
        doc('b', reducedBase: 20000, reducedVat: 1600),
      ], now);

      expect(
        [for (final r in summary.rateRows) r.rate],
        [
          VatRate.exempt,
          VatRate.reduced,
          VatRate.general,
        ],
      );
      final general = summary.rateRows.last;
      expect(general.baseCents, 10000);
      expect(general.vatCents, 1600);
      expect(summary.rateRows.first.baseCents, 5000);
      expect(summary.rateRows.first.vatCents, 0);
      expect(summary.rateRows[1].vatCents, 1600);
      expect(summary.vatCents, 3200);
    });

    test('a credit note subtracts and a debit note adds', () {
      final summary = summarizeMonth([
        doc('a', generalBase: 10000, generalVat: 1600),
        doc(
          'nc',
          type: FiscalDocumentType.creditNote,
          generalBase: 4000,
          generalVat: 640,
        ),
        doc(
          'nd',
          type: FiscalDocumentType.debitNote,
          generalBase: 1000,
          generalVat: 160,
        ),
      ], now);

      final general = summary.rateRows.single;
      expect(general.baseCents, 10000 - 4000 + 1000);
      expect(general.vatCents, 1600 - 640 + 160);
      expect(summary.invoiceCount, 1);
      expect(summary.creditNoteCount, 1);
      expect(summary.debitNoteCount, 1);
      expect(summary.vatCents, general.vatCents);
    });

    test('16 % + 15 % carries its VAT split in the two parts', () {
      final summary = summarizeMonth([
        // Base 1000: IVA 31 % = 310; 16 % = 160 y 15 % = 150.
        doc('a', additionalBase: 100000, additionalVat: 31000),
      ], now);

      final row = summary.rateRows.single;
      expect(row.rate, VatRate.additional);
      expect(row.label, '16 % + 15 % adicional');
      expect(row.vatCents, 31000);
      expect(row.generalVatCents, 16000);
      expect(row.extraVatCents, 15000);
    });

    test('the IGTF follows the sign of the document', () {
      final summary = summarizeMonth([
        doc('a', generalBase: 10000, generalVat: 1600, igtf: 348),
        doc(
          'nc',
          type: FiscalDocumentType.creditNote,
          generalBase: 1000,
          generalVat: 160,
          igtf: 30,
        ),
      ], now);

      expect(summary.igtfCents, 318);
    });

    test('without documents there are no rows', () {
      final summary = summarizeMonth([], now);

      expect(summary.rateRows, isEmpty);
      expect(summary.invoiceCount, 0);
    });
  });

  group('caracasDate and formatShortDate', () {
    test('shift the instant to UTC-4 whatever the device zone', () {
      final instant = DateTime.parse('2026-11-01T02:00:00Z');

      expect(formatShortDate(instant), '31/10/2026');
      expect(caracasDate(instant).hour, 22);
    });
  });

  group('countLabel', () {
    test('spells out up to ten and then uses digits', () {
      expect(countLabel(0), 'Cero documentos');
      expect(countLabel(1), 'Un documento');
      expect(countLabel(3), 'Tres documentos');
      expect(countLabel(10), 'Diez documentos');
      expect(countLabel(11), '11 documentos');
      expect(countLabel(86), '86 documentos');
    });
  });

  group('filterDocuments', () {
    final docs = [
      fiscalDoc(
        id: 'a',
        receiverName: 'FERRETERÍA EL MARQUÉS C.A.',
        receiverTaxId: 'J-40111111-1',
        issuerName: 'EMISOR UNO C.A.',
        issuerTaxId: 'J-40999999-9',
      ),
      fiscalDoc(
        id: 'b',
        number: '000002',
        issuedAt: '2026-10-29T10:00:00-04:00',
        controlNumber: '00000002',
        receiverName: 'PESQUERA NUEVA ESPARTA C.A.',
      ),
    ];

    test('is accent and case insensitive', () {
      final result = filterDocuments(docs, 'ferreteria', received: false);

      expect(result.map((d) => d.id), ['a']);
      expect(
        filterDocuments(docs, 'MARQUES', received: false).map((d) => d.id),
        ['a'],
      );
    });

    test('finds a RIF without dashes', () {
      final result = filterDocuments(docs, 'j401111111', received: false);

      expect(result.map((d) => d.id), ['a']);
    });

    test('matches the number and the control number', () {
      expect(
        filterDocuments(docs, '000002', received: false).map((d) => d.id),
        ['b'],
      );
      expect(
        filterDocuments(docs, '00000002', received: false).map((d) => d.id),
        ['b'],
      );
    });

    test('received searches the issuer, not the receiver', () {
      expect(filterDocuments(docs, 'ferreteria', received: true), isEmpty);
      expect(
        filterDocuments(docs, 'emisor uno', received: true).map((d) => d.id),
        ['a'],
      );
    });

    test('sorts newest entry first and a contingency by its registration', () {
      final list = [
        fiscalDoc(id: 'recent'),
        fiscalDoc(
          id: 'paper',
          issuedAt: '2026-10-01T10:00:00-04:00',
          contingency: FiscalDocumentContingency(
            paperDate: '2026-10-01',
            registeredAt: DateTime.parse('2026-10-30T09:00:00-04:00'),
          ),
        ),
        fiscalDoc(id: 'older', issuedAt: '2026-10-20T10:00:00-04:00'),
      ];

      expect(
        filterDocuments(list, '', received: false).map((d) => d.id),
        ['paper', 'recent', 'older'],
      );
    });
  });

  group('withholdingTagFor', () {
    final invoice = fiscalDoc(id: 'f1');
    const statuses = {
      'f1': WithholdingStatus.pending,
      'f2': WithholdingStatus.issued,
      'f3': WithholdingStatus.notApplicable,
    };

    test('pending and issued show on received invoices', () {
      expect(
        withholdingTagFor(invoice, statuses, received: true),
        WithholdingStatus.pending,
      );
      expect(
        withholdingTagFor(fiscalDoc(id: 'f2'), statuses, received: true),
        WithholdingStatus.issued,
      );
    });

    test('not applicable, missing and issued tabs show nothing', () {
      expect(
        withholdingTagFor(fiscalDoc(id: 'f3'), statuses, received: true),
        isNull,
      );
      expect(
        withholdingTagFor(fiscalDoc(id: 'zz'), statuses, received: true),
        isNull,
      );
      expect(withholdingTagFor(invoice, statuses, received: false), isNull);
    });

    test('notes carry their own tag; proformas and annulled show none', () {
      expect(
        withholdingTagFor(
          fiscalDoc(id: 'f1', type: FiscalDocumentType.creditNote),
          statuses,
          received: true,
        ),
        WithholdingStatus.pending,
      );
      expect(
        withholdingTagFor(
          fiscalDoc(id: 'f1', type: FiscalDocumentType.proforma),
          statuses,
          received: true,
        ),
        isNull,
      );
      expect(
        withholdingTagFor(
          fiscalDoc(id: 'f1', status: FiscalDocumentStatus.annulled),
          statuses,
          received: true,
        ),
        isNull,
      );
    });
  });

  group('formatCentsDigits', () {
    test('groups thousands and always uses the absolute value', () {
      expect(formatCentsDigits(14194000), '141.940,00');
      expect(formatCentsDigits(-500), '5,00');
      expect(formatCents(-500), 'Bs. -5,00');
    });
  });

  group('issuedIndicators (11/12, regla de la web)', () {
    test('invoices minus credit notes plus debit notes, without IGTF', () {
      final result = issuedIndicators([
        fiscalDoc(id: 'f1'),
        fiscalDoc(id: 'f2', total: 5000),
        fiscalDoc(id: 'nc', type: FiscalDocumentType.creditNote, total: 1000),
        fiscalDoc(id: 'nd', type: FiscalDocumentType.debitNote, total: 300),
      ], const []);

      expect(result.netCents, 11600 + 5000 - 1000 + 300);
      expect(result.count, 4);
    });

    test('a voided invoice and its annulment note do not count', () {
      final result = issuedIndicators([
        fiscalDoc(id: 'f1'),
        fiscalDoc(id: 'f2', status: FiscalDocumentStatus.annulled),
        fiscalDoc(
          id: 'nc',
          type: FiscalDocumentType.creditNote,
          referenceId: 'f2',
        ),
      ], const []);

      expect(result.netCents, 11600);
      expect(result.count, 3);
    });

    test('proformas count as documents but not in the net; converted ones '
        'do not count', () {
      final result = issuedIndicators(
        [fiscalDoc(id: 'f1')],
        [
          fiscalDoc(id: 'p1', type: FiscalDocumentType.proforma),
          fiscalDoc(
            id: 'p2',
            type: FiscalDocumentType.proforma,
            status: FiscalDocumentStatus.proformaConverted,
          ),
        ],
      );

      expect(result.netCents, 11600);
      expect(result.count, 2);
    });

    test('follows the search, pairing the voided invoice it left out', () {
      final docs = [
        fiscalDoc(id: 'f1', receiverName: 'ALFA'),
        fiscalDoc(
          id: 'f2',
          receiverName: 'BETA',
          status: FiscalDocumentStatus.annulled,
        ),
        fiscalDoc(
          id: 'nc',
          receiverName: 'BETA SUR',
          type: FiscalDocumentType.creditNote,
          referenceId: 'f2',
        ),
      ];

      final alfa = issuedIndicators(docs, const [], query: 'alfa');
      expect(alfa.netCents, 11600);
      expect(alfa.count, 1);

      // La nota sola no resta: su factura anulada esta en la lista completa.
      final sur = issuedIndicators(docs, const [], query: 'sur');
      expect(sur.netCents, 0);
      expect(sur.count, 1);
    });

    test('nothing issued is zero', () {
      final result = issuedIndicators(const [], const []);

      expect(result.netCents, 0);
      expect(result.count, 0);
    });
  });
}
