import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';

import '../../../support/fixtures.dart';

void main() {
  group('FiscalDocumentDto', () {
    test('maps the issued invoice fixture to the entity', () {
      final doc = FiscalDocumentDto.fromJson(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      ).toEntity();

      expect(doc.type, FiscalDocumentType.invoice);
      expect(doc.status, FiscalDocumentStatus.issued);
      expect(doc.number, '000040');
      expect(doc.controlLegend, 'Nº de Control 00000040');
      expect(doc.issuer.taxId, 'V-12345678-9');
      expect(doc.receiver.name, 'COMERCIAL LOS ANDES C.A.');
      expect(doc.lines, hasLength(2));
      expect(doc.lines[1].quantity, 2.0);
      expect(doc.lines[0].unitPriceCents, 9650000);
      expect(doc.totals.total, 14194000);
      expect(doc.totals.exempt, 3000000);
      expect(doc.bcvRate, 650.0);
      expect(doc.foreignEquivalentCents, 21837);
      expect(doc.signature?.method, 'PIN');
      expect(doc.receiptId, 'AC-2026-000000042');
      expect(doc.issuedAt, DateTime.parse('2026-10-30T07:31:00-04:00'));
      expect(doc.controlRangeFrom, '00-00000001');
      expect(doc.controlRangeTo, '00-00100000');
      expect(doc.controlAssignedAt, doc.issuedAt);
      expect(doc.legends, hasLength(3));
      expect(doc.legends[1], contains('SNAT/2026/00093'));
    });

    test('maps baseAdicional and ivaAdicional (alicuota A)', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      json['totales'] = {
        ...json['totales'] as Map<String, dynamic>,
        'baseAdicional': 1000.00,
        'ivaAdicional': 310.00,
      };
      ((json['items'] as List<dynamic>).first as Map)['alicuota'] = 'A';

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.totals.additionalBase, 100000);
      expect(doc.totals.additionalVat, 31000);
      expect(doc.lines.first.rateCode, 'A');
    });

    test('maps the discount of the lines and the totals (10/12)', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      json['totales'] = {
        ...json['totales'] as Map<String, dynamic>,
        'descuento': 50.00,
      };
      final first = (json['items'] as List<dynamic>).first as Map;
      first['descuento'] = 50.00;
      first['descuentoDescripcion'] = 'Promoción 2x1';

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.totals.discount, 5000);
      expect(doc.lines[0].discountCents, 5000);
      expect(doc.lines[0].discountDescription, 'Promoción 2x1');
      expect(doc.lines[0].netCents, doc.lines[0].amountCents - 5000);
      expect(doc.lines[1].discountCents, isNull);
      expect(doc.lines[1].discountDescription, isNull);
    });

    test('maps promociones as negative lines and the net total (18/12)', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      final totales = json['totales'] as Map<String, dynamic>;
      json['totales'] = {
        ...totales,
        'promociones': 50.00,
        'totalNeto': 182.00,
      };
      json['promociones'] = [
        {
          'descripcion': 'Promoción / Regalo: Silla',
          'monto': 50.00,
          'lineaRegalo': 1,
        },
      ];

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.promotions, hasLength(1));
      expect(doc.promotions.single.description, 'Promoción / Regalo: Silla');
      expect(doc.promotions.single.amountCents, 5000);
      expect(doc.promotions.single.giftLine, 1);
      expect(doc.totals.promotions, 5000);
      expect(doc.totals.total, 18200);
      // La base y el IVA vienen sin rebajar.
      expect(
        doc.totals.subtotal,
        ((totales['subtotal'] as num) * 100).round(),
      );
    });

    test('a document without promociones maps them to none', () {
      final doc = FiscalDocumentDto.fromJson(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      ).toEntity();

      expect(doc.promotions, isEmpty);
      expect(doc.totals.promotions, 0);
    });

    test('a document without discount maps it to zero', () {
      final doc = FiscalDocumentDto.fromJson(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      ).toEntity();

      expect(doc.totals.discount, 0);
      expect(doc.lines.every((l) => l.discountCents == null), isTrue);
    });

    test('maps montoDivisas of a mixed payment and its text', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      json['formaPago'] = 'MIXTO';
      json['montoDivisas'] = 10.5;

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.paymentForm, 'MIXTO');
      expect(doc.foreignPaidCents, 1050);
      expect(paymentFormText(doc), r'Mixto: US$ 10,50 en divisas');
    });

    test('maps receptor.domicilio of a legal entity client (08/12)', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      json['receptor'] = {
        ...json['receptor']! as Map<String, dynamic>,
        'rif': 'J403456789',
        'domicilio': 'CALLE 5, VALENCIA',
      };

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.receiver.address, 'CALLE 5, VALENCIA');
    });

    test('maps vencePagoEl apart from venceEl (11/12)', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      json['condicionPago'] = 'CREDITO';
      json['diasCredito'] = 15;
      json['venceEl'] = null;
      json['vencePagoEl'] = '2026-11-14T07:31:00-04:00';

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.paymentDueAt, DateTime.parse('2026-11-14T07:31:00-04:00'));
      expect(doc.expiresAt, isNull);
      expect(creditDueDate(doc), doc.paymentDueAt);
    });

    test('without vencePagoEl the due date is null (older core)', () {
      final doc = FiscalDocumentDto.fromJson(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      ).toEntity();

      expect(doc.paymentDueAt, isNull);
    });

    test('maps the reference currency (11/12)', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      json['monedaReferencia'] = 'EUR';
      json['tasaReferencia'] = 1014.0371;
      json['fechaValorReferencia'] = '2026-12-11';
      json['totalReferencia'] = 139.97;
      json['totalPagarReferencia'] = 144.17;

      final e = FiscalDocumentDto.fromJson(json).toEntity().currencyEquivalent!;

      expect(e.currency, 'EUR');
      expect(e.rate, 1014.0371);
      expect(e.valueDate, DateTime(2026, 12, 11));
      expect(e.totalCents, 13997);
      expect(e.totalToPayCents, 14417);
    });

    test('a document without reference currency maps it to null', () {
      final json = Map<String, dynamic>.of(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      );
      json['monedaReferencia'] = null;
      json['tasaReferencia'] = null;

      expect(
        FiscalDocumentDto.fromJson(json).toEntity().currencyEquivalent,
        isNull,
      );
    });

    test('without montoDivisas the paid part is null', () {
      final doc = FiscalDocumentDto.fromJson(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      ).toEntity();

      expect(doc.foreignPaidCents, isNull);
    });

    test('a document issued before the A rate has zero additional totals', () {
      // El fixture no trae baseAdicional ni ivaAdicional.
      final doc = FiscalDocumentDto.fromJson(
        fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
      ).toEntity();

      expect(doc.totals.additionalBase, 0);
      expect(doc.totals.additionalVat, 0);
    });

    test('a document without rangoControl or leyendas maps to empty', () {
      final json =
          Map<String, dynamic>.of(
              fixture('invoicing/document_invoice.json')
                  as Map<String, dynamic>,
            )
            ..remove('rangoControl')
            ..['leyendas'] = null;

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.controlRangeFrom, isNull);
      expect(doc.controlRangeTo, isNull);
      expect(doc.legends, isEmpty);
    });

    test('maps every type and status in the issued list', () {
      final list = (fixture('invoicing/documents_issued.json') as List)
          .map(
            (e) => FiscalDocumentDto.fromJson(
              e as Map<String, dynamic>,
            ).toEntity(),
          )
          .toList();

      expect(list.map((d) => d.type), [
        FiscalDocumentType.invoice,
        FiscalDocumentType.proforma,
        FiscalDocumentType.creditNote,
        FiscalDocumentType.invoice,
        FiscalDocumentType.proforma,
        FiscalDocumentType.debitNote,
      ]);
      expect(list.map((d) => d.status), [
        FiscalDocumentStatus.issued,
        FiscalDocumentStatus.proformaConverted,
        FiscalDocumentStatus.issued,
        FiscalDocumentStatus.annulled,
        FiscalDocumentStatus.proformaOpen,
        FiscalDocumentStatus.issued,
      ]);
      final open = list[4];
      expect(open.expiresAt, isNotNull);
      expect(open.signature, isNull);
      expect(open.qrUrl, isNull);
      final credit = list[2];
      expect(credit.reference?.type, FiscalDocumentType.invoice);
      expect(credit.reference?.number, '000039');
      expect(credit.reference?.totalCents, 417627);
      expect(credit.reason, isNotNull);
      // Un core anterior no manda el total: queda null.
      final older = list.firstWhere((d) => d.reference?.number == '000033');
      expect(older.reference?.totalCents, isNull);
    });

    test('reads tipoAjuste next to the free reason (10/12)', () {
      FiscalDocument read(Object? type) => FiscalDocumentDto.fromJson(
        Map<String, dynamic>.from(
          fixture('invoicing/document_invoice.json') as Map,
        )..addAll({'motivo': 'Se cobró la tarifa vieja', 'tipoAjuste': type}),
      ).toEntity();

      final note = read('ERROR_PRECIO');
      expect(note.adjustmentType, NoteAdjustmentType.priceError);
      expect(note.reason, 'Se cobró la tarifa vieja');
      // Debito, notas anteriores o un tipo que no conocemos: solo el motivo.
      expect(read(null).adjustmentType, isNull);
      expect(read('OTRO').adjustmentType, isNull);
    });

    test('unknown status maps to unknown instead of throwing', () {
      final json = Map<String, dynamic>.from(
        fixture('invoicing/document_invoice.json') as Map,
      )..['estado'] = 'OTRO';

      expect(
        FiscalDocumentDto.fromJson(json).toEntity().status,
        FiscalDocumentStatus.unknown,
      );
    });

    test('unknown tipo throws instead of becoming an invoice', () {
      final json = Map<String, dynamic>.from(
        fixture('invoicing/document_invoice.json') as Map,
      )..['tipo'] = 'OTRO';

      expect(
        () => FiscalDocumentDto.fromJson(json).toEntity(),
        throwsFormatException,
      );
    });

    test('money rounds to cents instead of truncating', () {
      final json = Map<String, dynamic>.from(
        fixture('invoicing/document_invoice.json') as Map,
      );
      // 1.15 * 100 = 114.99999999999999 en double: truncar daria 114.
      final items = json['items'] as List<dynamic>;
      (items[0] as Map<String, dynamic>)['precio'] = 1.15;

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.lines[0].unitPriceCents, 115);
    });

    test('formatCents uses Venezuelan separators', () {
      expect(formatCents(14194000), 'Bs. 141.940,00');
      expect(formatCents(21837), 'Bs. 218,37');
      expect(formatCents(5), 'Bs. 0,05');
      expect(formatCents(-500), 'Bs. -5,00');
    });

    test('maps contingencia when present and null when missing', () {
      final json = Map<String, dynamic>.from(
        fixture('invoicing/document_invoice.json') as Map,
      );
      expect(FiscalDocumentDto.fromJson(json).toEntity().contingency, isNull);

      json['contingencia'] = {
        'fechaPapel': '2026-10-05',
        'registradaEl': '2026-10-09T14:30:00-04:00',
        'foto': {'nombre': 'talonario.jpg', 'tamano': 1024, 'sha256': 'abc'},
        'corregidos': 0,
      };
      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.contingency?.paperDate, '2026-10-05');
      expect(
        doc.contingency?.registeredAt,
        DateTime.parse('2026-10-09T14:30:00-04:00'),
      );

      json['contingencia'] = null;
      expect(FiscalDocumentDto.fromJson(json).toEntity().contingency, isNull);
    });

    test('formatCentsDigits drops the symbol and the sign', () {
      expect(formatCentsDigits(14194000), '141.940,00');
      expect(formatCentsDigits(-500), '5,00');
    });
  });
}
