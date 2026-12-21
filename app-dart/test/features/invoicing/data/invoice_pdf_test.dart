import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/data/invoice_pdf.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';

import '../../../support/fixtures.dart';
import '../../../support/logo_bytes.dart';
import '../../../support/tiny_png.dart';

FiscalDocument _invoice() => FiscalDocumentDto.fromJson(
  fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
).toEntity();

FiscalDocument _with({
  List<FiscalDocumentLine>? lines,
  FiscalDocumentStatus? status,
  String? qrUrl,
  List<String>? legends,
}) {
  final d = _invoice();
  return FiscalDocument(
    id: d.id,
    type: d.type,
    typeLabel: d.typeLabel,
    number: d.number,
    status: status ?? d.status,
    issuedAt: d.issuedAt,
    issuer: d.issuer,
    receiver: d.receiver,
    lines: lines ?? d.lines,
    pricesIncludeVat: d.pricesIncludeVat,
    totals: d.totals,
    controlNumber: d.controlNumber,
    controlLegend: d.controlLegend,
    signature: d.signature,
    fingerprint: d.fingerprint,
    qrUrl: qrUrl,
    legends: legends ?? d.legends,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la hoja de la factura es carta vertical', () {
    expect(
      invoicePdfPageFormat.height,
      greaterThan(invoicePdfPageFormat.width),
    );
    expect(invoicePdfPageFormat.width, closeTo(8.5 * 72, 0.5));
  });

  test('el PDF de la factura se arma con QR, firma y leyendas', () async {
    final invoice = _invoice();
    expect(invoice.qrUrl, isNotNull);
    expect(invoice.legends, isNotEmpty);

    final bytes = await buildInvoicePdf(invoice);

    expect(bytes.length, greaterThan(1000));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('con moneda de referencia (11/12) tambien se arma', () async {
    final json =
        Map<String, dynamic>.of(
            fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
          )
          ..['monedaReferencia'] = 'RUB'
          ..['tasaReferencia'] = 11.9
          ..['fechaValorReferencia'] = '2026-12-11'
          ..['totalReferencia'] = 11927.73
          ..['totalPagarReferencia'] = 11927.73;
    final invoice = FiscalDocumentDto.fromJson(json).toEntity();
    expect(invoice.currencyEquivalent, isNotNull);

    final bytes = await buildInvoicePdf(invoice);

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('un borrador sin numero ni control tambien se arma', () async {
    // La vista previa antes de firmar (03/12/2026): el PDF dice «se asigna al
    // firmar» donde van el numero y el numero de control.
    final d = _invoice();
    final draft = FiscalDocument(
      id: 'draft',
      type: d.type,
      typeLabel: d.typeLabel,
      number: '',
      status: d.status,
      issuedAt: d.issuedAt,
      issuer: d.issuer,
      receiver: d.receiver,
      lines: d.lines,
      pricesIncludeVat: d.pricesIncludeVat,
      totals: d.totals,
    );

    final bytes = await buildInvoicePdf(draft);

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('sin QR, sin leyendas y anulada tambien se arma', () async {
    final bytes = await buildInvoicePdf(
      _with(
        status: FiscalDocumentStatus.annulled,
        legends: const [],
      ),
    );

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('una nota con la factura afectada y su total tambien se arma', () async {
    final d = _invoice();
    final note = FiscalDocument(
      id: 'nota-1',
      type: FiscalDocumentType.creditNote,
      typeLabel: 'Nota de crédito',
      number: '000012',
      status: FiscalDocumentStatus.issued,
      issuedAt: d.issuedAt,
      issuer: d.issuer,
      receiver: d.receiver,
      lines: d.lines,
      pricesIncludeVat: d.pricesIncludeVat,
      totals: d.totals,
      controlNumber: d.controlNumber,
      reason: 'Descuento posterior',
      reference: FiscalDocumentReference(
        id: d.id,
        type: FiscalDocumentType.invoice,
        number: d.number,
        controlNumber: d.controlNumber,
        issuedAt: d.issuedAt,
        totalCents: d.totals.total,
      ),
      legends: d.legends,
    );

    final bytes = await buildInvoicePdf(note);

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(invoicePdfAdjustedFacts(note), [
      ('Nº de Factura Afectada', d.number),
      ('Nº de control', d.controlNumber),
      ('Fecha de Factura Afectada', formatShortDate(d.issuedAt)),
      ('Monto de Factura Afectada', formatCents(d.totals.total)),
      ('Motivo', 'Descuento posterior'),
    ]);
  });

  test(
    'una nota de credito con tipo de ajuste lo muestra antes del motivo',
    () async {
      final d = _invoice();
      final note = FiscalDocument(
        id: 'nota-2',
        type: FiscalDocumentType.creditNote,
        typeLabel: 'Nota de crédito',
        number: '000013',
        status: FiscalDocumentStatus.issued,
        issuedAt: d.issuedAt,
        issuer: d.issuer,
        receiver: d.receiver,
        lines: d.lines,
        pricesIncludeVat: d.pricesIncludeVat,
        totals: d.totals,
        reason: 'Se cobró la tarifa vieja',
        adjustmentType: NoteAdjustmentType.priceError,
        legends: d.legends,
      );

      final bytes = await buildInvoicePdf(note);

      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      expect(invoicePdfAdjustedFacts(note).sublist(3), [
        ('Tipo de ajuste', 'Error en el precio (facturé de más)'),
        ('Motivo', 'Se cobró la tarifa vieja'),
      ]);
    },
  );

  group('logo del emisor (11/12)', () {
    test('va en el PDF debajo del logo del SENIAT', () async {
      final without = await buildInvoicePdf(_invoice());
      final withLogo = await buildInvoicePdf(_invoice(), issuerLogo: kTinyPng);

      expect(ascii.decode(withLogo.sublist(0, 5)), '%PDF-');
      expect(withLogo.length, greaterThan(without.length));
    });

    test('con el logo la factura corta sigue en una sola hoja', () async {
      final document = await invoicePdfDocument(
        _invoice(),
        issuerLogo: kTinyPng,
      );

      await document.save();
      expect(document.document.pdfPageList.pages, hasLength(1));
    });

    test('un logo que no se puede dibujar no tumba el PDF', () async {
      // Solo la cabecera de un PNG: el core la acepta, pero no se decodifica.
      final bytes = await buildInvoicePdf(
        _invoice(),
        issuerLogo: pngHeader(200, 50),
      );

      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });

  test('una factura corta cabe en una sola hoja', () async {
    final document = await invoicePdfDocument(_invoice());

    await document.save();
    expect(document.document.pdfPageList.pages, hasLength(1));
  });

  test('una factura con muchas lineas pasa a mas paginas', () async {
    final line = _invoice().lines.first;
    final document = await invoicePdfDocument(
      _with(lines: List.filled(80, line)),
    );

    final bytes = await document.save();
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(document.document.pdfPageList.pages.length, greaterThan(1));
  });

  test('los totales llevan la adicional solo si hay alicuota A', () {
    List<String> labels(FiscalDocumentTotals t) => [
      for (final (label, _, _) in invoicePdfTotalRows(t)) label,
    ];
    final plain = _invoice().totals;
    expect(labels(plain), isNot(contains(contains('+ 15,00'))));
    expect(labels(plain), isNot(contains(contains('adicional'))));

    const additional = FiscalDocumentTotals(
      generalBase: 10000,
      reducedBase: 0,
      exempt: 10000,
      generalVat: 1600,
      reducedVat: 0,
      totalVat: 32600,
      subtotal: 120000,
      total: 152600,
      igtf: 4578,
      totalToPay: 157178,
      additionalBase: 100000,
      additionalVat: 31000,
    );
    final rows = invoicePdfTotalRows(additional);
    expect(
      rows,
      containsAllInOrder([
        ('Base imponible 16,00 % + 15,00 %', 100000, false),
        ('IVA 16,00 % (base adicional)', 16000, false),
        ('IVA 15,00 % adicional', 15000, false),
      ]),
    );
  });

  test('el descuento va en los totales y en la columna % Desc.', () {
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
    expect(invoicePdfTotalRows(t), contains(('Descuento', 5000, false)));
    expect(
      invoicePdfTotalRows(_invoice().totals),
      contains(('Descuento', 0, false)),
    );

    const line = FiscalDocumentLine(
      line: 1,
      description: 'Silla',
      quantity: 2,
      unitPriceCents: 10000,
      rateCode: 'G',
      rateLabel: 'IVA 16 %',
      amountCents: 20000,
      discountCents: 5000,
      discountDescription: 'Promoción 2x1',
    );
    expect(
      discountPercentText(line.discountCents!, line.amountCents),
      '25,00 %',
    );
    expect(invoicePdfDiscountText(line), 'Promoción 2x1: -50,00 Bs.');
    expect(line.netCents, 15000);
  });

  test('una factura con descuento se arma', () async {
    final bytes = await buildInvoicePdf(
      _with(
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'Silla',
            quantity: 2,
            unitPriceCents: 10000,
            rateCode: 'G',
            rateLabel: 'IVA 16 %',
            amountCents: 20000,
            discountCents: 5000,
            discountDescription: 'Promoción 2x1',
          ),
          FiscalDocumentLine(
            line: 2,
            description: 'Mesa',
            quantity: 1,
            unitPriceCents: 30000,
            rateCode: 'G',
            rateLabel: 'IVA 16 %',
            amountCents: 30000,
          ),
        ],
      ),
    );
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test(
    'las promociones van como lineas en negativo, sin tocar la base',
    () async {
      const t = FiscalDocumentTotals(
        generalBase: 50000,
        reducedBase: 0,
        exempt: 0,
        generalVat: 8000,
        reducedVat: 0,
        totalVat: 8000,
        subtotal: 50000,
        total: 53000,
        igtf: 0,
        totalToPay: 53000,
        promotions: 5000,
      );
      final rows = invoicePdfTotalRows(t);

      expect(rows, contains(('Promociones y regalos', -5000, false)));
      expect(rows, contains(('Base imponible 16,00 %', 50000, false)));
      expect(rows, contains(('IVA 16,00 %', 8000, false)));
      // Sin promociones la fila no sale.
      expect(
        invoicePdfTotalRows(_invoice().totals).map((r) => r.$1),
        isNot(contains('Promociones y regalos')),
      );

      final d = _invoice();
      final bytes = await buildInvoicePdf(
        FiscalDocument(
          id: d.id,
          type: d.type,
          typeLabel: d.typeLabel,
          number: d.number,
          status: d.status,
          issuedAt: d.issuedAt,
          issuer: d.issuer,
          receiver: d.receiver,
          lines: d.lines,
          pricesIncludeVat: d.pricesIncludeVat,
          totals: t,
          promotions: const [
            DocumentPromotion(
              description: 'Promoción / Regalo: Silla',
              amountCents: 5000,
              giftLine: 1,
            ),
          ],
        ),
      );
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    },
  );

  test('una factura con A tambien se arma', () async {
    final d = _invoice();
    final bytes = await buildInvoicePdf(
      FiscalDocument(
        id: d.id,
        type: d.type,
        typeLabel: d.typeLabel,
        number: d.number,
        status: d.status,
        issuedAt: d.issuedAt,
        issuer: d.issuer,
        receiver: d.receiver,
        lines: d.lines,
        pricesIncludeVat: false,
        totals: const FiscalDocumentTotals(
          generalBase: 0,
          reducedBase: 0,
          exempt: 0,
          generalVat: 0,
          reducedVat: 0,
          totalVat: 31000,
          subtotal: 100000,
          total: 131000,
          igtf: 0,
          totalToPay: 131000,
          additionalBase: 100000,
          additionalVat: 31000,
        ),
      ),
    );

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('el archivo se llama como el XML pero en .pdf', () {
    expect(documentPdfFileName(_invoice()), 'factura-000040.pdf');
  });

  test('un emisor formal (11/12) se arma con la leyenda destacada', () async {
    final json =
        Map<String, dynamic>.of(
            fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
          )
          ..['emisor'] = {
            ...(fixture('invoicing/document_invoice.json')
                    as Map<String, dynamic>)['emisor']
                as Map<String, dynamic>,
            'condicionIva': 'FORMAL',
            'especial': false,
          };
    final base = FiscalDocumentDto.fromJson(json).toEntity();
    expect(base.issuer.vatCondition, IssuerVatCondition.formal);
    final withCoreLegend = _with(
      legends: [
        'CONTRIBUYENTE FORMAL · SIN DERECHO A CRÉDITO FISCAL',
        ...base.legends,
      ],
    );

    for (final doc in [base, withCoreLegend]) {
      final bytes = await buildInvoicePdf(doc);
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    }
  });
}
