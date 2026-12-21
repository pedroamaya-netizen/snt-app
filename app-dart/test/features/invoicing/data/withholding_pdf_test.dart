import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/withholding_dto.dart';
import 'package:seniat/features/invoicing/data/fiscal_pdf_kit.dart';
import 'package:seniat/features/invoicing/data/withholding_pdf.dart';

import '../withholding_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el PDF del comprobante se arma en una hoja apaisada', () async {
    final bytes = await buildWithholdingPdf(sampleWithholdingVoucher());

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    final document = withholdingPdfDocumentWith(
      sampleWithholdingVoucher(),
      await loadInvoicePdfAssets(),
    );
    await document.save();
    expect(document.document.pdfPageList.pages, hasLength(1));
    expect(
      withholdingPdfPageFormat.width,
      greaterThan(withholdingPdfPageFormat.height),
    );
  });

  test('el de una nota de credito y uno viejo tambien se arman', () async {
    for (final voucher in [
      sampleWithholdingVoucher(kind: '03'),
      sampleWithholdingVoucher(legacy: true),
    ]) {
      final bytes = await buildWithholdingPdf(voucher);
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    }
  });

  test('sin qrUrl no se dibuja el QR', () async {
    final assets = await loadInvoicePdfAssets();
    final withQr = await withholdingPdfDocumentWith(
      sampleWithholdingVoucher(),
      assets,
    ).save();
    final withoutQr = await withholdingPdfDocumentWith(
      WithholdingDto.voucher({...withholdingVoucherJson(), 'qrUrl': null}),
      assets,
    ).save();

    expect(withoutQr.length, lessThan(withQr.length));
  });

  test('el titulo y las columnas son las del ejemplo oficial', () {
    expect(
      withholdingPdfTitle,
      'COMPROBANTE DE RETENCIÓN DEL IMPUESTO AL VALOR AGREGADO',
    );
    expect(withholdingPdfColumns, hasLength(13));
    expect(withholdingPdfColumns.first, 'Oper. Nº');
    expect(withholdingPdfColumns, contains('Nº de control del documento'));
    expect(withholdingPdfColumns, contains('Compras sin derecho a crédito'));
    expect(withholdingPdfColumns.last, 'IVA retenido');
  });

  group('encabezado', () {
    test('lleva el Nº de control propio del comprobante', () {
      final lines = withholdingPdfHeaderLines(sampleWithholdingVoucher());

      expect(lines.first, ('Nº de control', '00-00000077'));
      expect(lines, contains(('Nº de comprobante', '20261200000001')));
      expect(lines, contains(('Fecha de asignación', '01/12/2026')));
      expect(lines, contains(('Fecha de emisión y entrega', '07/12/2026')));
      expect(lines.last.$1, 'Hora de emisión');
    });

    test('un comprobante viejo muestra el Nº de control como «—»', () {
      final lines = withholdingPdfHeaderLines(
        sampleWithholdingVoucher(legacy: true),
      );

      expect(lines.first, ('Nº de control', '—'));
      expect(lines.map((l) => l.$1), isNot(contains('Fecha de asignación')));
    });
  });

  group('tabla', () {
    test('una fila por alicuota con el documento en su columna', () {
      final rows = withholdingPdfRows(sampleWithholdingVoucher());

      expect(rows.single, [
        '1',
        '06/12/2026',
        '00000010',
        '00-00000010',
        '',
        '',
        '',
        '1.160,00',
        '0,00',
        '1.000,00',
        '16 %',
        '160,00',
        '120,00',
      ]);
    });

    test('en una nota de credito el numero va en su columna', () {
      final row = withholdingPdfRows(
        WithholdingDto.voucher(
          withholdingVoucherJson(kind: '03', affectedInvoice: '00000009'),
        ),
      ).single;

      expect(row[2], isEmpty);
      expect(row[4], '00000010');
      expect(row[6], '00000009');
    });

    test('el total y el exento del documento solo van en la primera', () {
      final json = withholdingVoucherJson();
      json['lineas'] = [
        ...json['lineas'] as List<dynamic>,
        {
          'alicuota': 'R',
          'baseImponible': 100.00,
          'porcentajeAlicuota': 8.00,
          'impuesto': 8.00,
          'retenido': 6.00,
        },
      ];
      final rows = withholdingPdfRows(WithholdingDto.voucher(json));

      expect(rows, hasLength(2));
      expect(rows[1][0], '2');
      expect(rows[1][7], isEmpty);
      expect(rows[1][8], isEmpty);
      expect(rows[1][10], '8 %');
    });

    test('la fila de totales suma bases y lleva lo retenido', () {
      final totals = withholdingPdfTotalsRow(sampleWithholdingVoucher());

      expect(totals, hasLength(withholdingPdfColumns.length));
      expect(totals.first, 'TOTALES');
      expect(totals[7], '1.160,00 Bs.');
      expect(totals[9], '1.000,00 Bs.');
      expect(totals.last, '120,00 Bs.');
    });
  });

  group('pie', () {
    test('usa las leyendas del core tal cual', () {
      final legends = withholdingPdfLegends(sampleWithholdingVoucher());

      expect(legends, hasLength(3));
      expect(legends.first, contains('SNAT/2026/00093'));
      expect(FiscalPdfKit.footerSplit(legends).footer, contains('00-00100000'));
    });

    test('sin leyendas cae en la Providencia SNAT/2026/00093', () {
      final legends = withholdingPdfLegends(
        sampleWithholdingVoucher(legacy: true),
      );

      expect(legends, [providenciaLegend]);
      expect(providenciaLegend, contains('Providencia Administrativa'));
      expect(providenciaLegend, contains('SNAT/2026/00093'));
      expect(FiscalPdfKit.footerSplit(legends).footer, isNull);
    });
  });
}
