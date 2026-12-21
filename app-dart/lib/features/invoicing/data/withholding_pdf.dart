import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/data/fiscal_pdf_kit.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';

// Representacion impresa del comprobante de retencion de IVA, armada en el
// telefono con el JSON del core (el core solo genera el XML firmado). Sigue
// el ejemplo oficial de tributos (comprobante de IVA, 14/12): titulo, a la
// derecha los numeros, fechas y el QR; fecha y periodo fiscal; datos del
// agente y del beneficiario (sin direccion ni correo, decidido el 14/12); la
// tabla con una fila por alicuota y sus totales; la firma electronica y el
// pie del core. Usa el mismo lenguaje que la factura ([FiscalPdfKit]); la
// hoja va apaisada porque la tabla del ejemplo tiene trece columnas.

/// Arma el PDF de un comprobante; las pantallas reciben uno para poder
/// cambiarlo en los tests.
typedef WithholdingPdfBuilder = Future<Uint8List> Function(
  WithholdingVoucher voucher,
);

/// La hoja del comprobante: carta apaisada, como el ejemplo de tributos.
final PdfPageFormat withholdingPdfPageFormat = PdfPageFormat.letter.landscape;

/// El titulo del comprobante, como en el ejemplo oficial.
const String withholdingPdfTitle =
    'COMPROBANTE DE RETENCIÓN DEL IMPUESTO AL VALOR AGREGADO';

/// Las columnas de la tabla, en el orden del ejemplo oficial.
const List<String> withholdingPdfColumns = [
  'Oper. Nº',
  'Fecha del documento',
  'Nº de documento',
  'Nº de control del documento',
  'Nº nota de crédito',
  'Nº nota de débito',
  'Nº factura afectada',
  'Total compras incluyendo IVA',
  'Compras sin derecho a crédito',
  'Base imponible',
  '% Alícuota',
  'Impuesto IVA',
  'IVA retenido',
];

/// El PDF del comprobante [voucher]. Los recursos se leen aqui y el armado
/// corre en otro isolate para no trabar la pantalla.
Future<Uint8List> buildWithholdingPdf(
  WithholdingVoucher voucher, {
  AssetBundle? bundle,
}) async => _render(voucher, await loadInvoicePdfAssets(bundle));

/// Separada y no `async`: el cierre que va al isolate solo captura valores
/// enviables (nada del bundle).
Future<Uint8List> _render(
  WithholdingVoucher voucher,
  InvoicePdfAssets assets,
) => Isolate.run(() => withholdingPdfDocumentWith(voucher, assets).save());

/// El constructor que usan las pantallas; los tests lo reemplazan.
Future<Uint8List> defaultWithholdingPdfBuilder(WithholdingVoucher voucher) =>
    buildWithholdingPdf(voucher);

/// Las lineas de la derecha del encabezado como `(rotulo, valor)`. Sin
/// numero de control propio (comprobantes viejos) sale «—». La fecha de
/// entrega va junto a la de emision si es el mismo dia, como en el ejemplo.
List<(String, String)> withholdingPdfHeaderLines(WithholdingVoucher v) {
  final (date, time) = formatDateAndTime(v.issuedAt);
  final delivered = v.deliveredAt == null
      ? null
      : formatShortDate(v.deliveredAt!);
  return [
    ('Nº de control', v.voucherControlNumber ?? '—'),
    ('Nº de comprobante', v.number),
    if (v.controlAssignedAt case final assigned?)
      ('Fecha de asignación', formatShortDate(assigned)),
    if (delivered == null || delivered == date)
      (
        delivered == null ? 'Fecha de emisión' : 'Fecha de emisión y entrega',
        date,
      )
    else ...[
      ('Fecha de emisión', date),
      ('Fecha de entrega', delivered),
    ],
    ('Hora de emisión', time),
  ];
}

/// Las filas de la tabla, una por alicuota, con las celdas de
/// [withholdingPdfColumns]. El numero del documento va en la columna de su
/// tipo; el total y el exento son del documento, asi que solo van en la
/// primera fila (en las demas se sumarian dos veces).
List<List<String>> withholdingPdfRows(WithholdingVoucher v) {
  String only(WithholdingDocumentKind kind) =>
      v.documentKind == kind ? v.documentNumber : '';
  return [
    for (final (index, line) in v.lines.indexed)
      [
        '${index + 1}',
        if (v.documentDate case final date?) formatShortDate(date) else '—',
        only(WithholdingDocumentKind.invoice),
        v.controlNumber ?? '—',
        only(WithholdingDocumentKind.creditNote),
        only(WithholdingDocumentKind.debitNote),
        v.affectedInvoice ?? '',
        if (index == 0) formatCentsDigits(v.documentTotalCents) else '',
        if (index == 0) formatCentsDigits(v.exemptCents) else '',
        formatCentsDigits(line.baseCents),
        formatRatePercent(line.ratePercent),
        formatCentsDigits(line.taxCents),
        formatCentsDigits(line.withheldCents),
      ],
  ];
}

/// La fila «TOTALES», alineada con [withholdingPdfColumns].
List<String> withholdingPdfTotalsRow(WithholdingVoucher v) {
  String bs(int cents) => '${formatCentsDigits(cents)} Bs.';
  final base = v.lines.fold(0, (sum, line) => sum + line.baseCents);
  return [
    'TOTALES',
    ...List.filled(6, ''),
    bs(v.documentTotalCents),
    bs(v.exemptCents),
    bs(base),
    '',
    bs(v.taxTotalCents),
    bs(v.withheldTotalCents),
  ];
}

/// El pie del comprobante: el que manda el core o, en un comprobante viejo
/// sin leyendas, el texto de la Providencia SNAT/2026/00093.
List<String> withholdingPdfLegends(WithholdingVoucher v) =>
    v.legends.isEmpty ? const [providenciaLegend] : v.legends;

/// El documento armado con [assets] ya leidos. Es sincrono y no toca el
/// bundle: se puede llamar desde otro isolate y revisar en los tests.
pw.Document withholdingPdfDocumentWith(
  WithholdingVoucher voucher,
  InvoicePdfAssets assets,
) => _WithholdingPdf(voucher, FiscalPdfKit.of(assets)).build();

class _WithholdingPdf {
  _WithholdingPdf(this.v, this.k);

  final WithholdingVoucher v;
  final FiscalPdfKit k;

  late final List<String> _legends = withholdingPdfLegends(v);

  pw.Document build() =>
      pw.Document(
        title: 'Comprobante de retención ${v.number}',
        author: v.agent.name,
        creator: 'SeniatApp',
      )..addPage(
        pw.MultiPage(
          pageFormat: withholdingPdfPageFormat,
          margin: FiscalPdfKit.margin,
          footer: (_) =>
              k.footer(legend: FiscalPdfKit.footerSplit(_legends).footer),
          build: (_) => [
            _header(),
            pw.SizedBox(height: 8),
            _period(),
            pw.SizedBox(height: 6),
            _parties(),
            pw.SizedBox(height: 8),
            _table(),
            pw.SizedBox(height: 10),
            ?_signature(),
            pw.SizedBox(height: 8),
            ...k.bodyLegends(_legends),
          ],
        ),
      );

  pw.Widget _header() => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      k.logos(),
      pw.SizedBox(width: 14),
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            k.text(
              withholdingPdfTitle,
              size: 11,
              font: k.bold,
              color: k.brand,
              align: pw.TextAlign.right,
            ),
            pw.SizedBox(height: 4),
            for (final (label, value) in withholdingPdfHeaderLines(v))
              k.headerLine(label, value),
          ],
        ),
      ),
      if (v.qrUrl case final url?) ...[pw.SizedBox(width: 8), k.qr(url)],
    ],
  );

  pw.Widget _period() => pw.Wrap(
    spacing: 16,
    runSpacing: 2,
    children: [
      k.field('Fecha', formatShortDate(v.issuedAt)),
      k.field('Período fiscal', withholdingFiscalPeriod(v)),
      k.field('Porcentaje retenido', '${v.percentage} %'),
      if (v.affectedVoucher case final voucher?)
        k.field('Comprobante afectado', voucher),
    ],
  );

  pw.Widget _parties() => k.box(
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              k.section('Datos del agente de retención'),
              k.field('Nombre o Razón Social', v.agent.name),
              k.field('RIF', formatRif(v.agent.taxId)),
            ],
          ),
        ),
        pw.SizedBox(width: 14),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              k.section('Datos del beneficiario'),
              k.field('RIF', formatRif(v.supplier.taxId)),
              k.field('Nombre o Razón Social', v.supplier.name),
            ],
          ),
        ),
      ],
    ),
  );

  /// Desde la columna del total, los montos van a la derecha.
  static const _firstAmount = 7;

  pw.Widget _table() {
    pw.TextAlign align(int column) =>
        column >= _firstAmount ? pw.TextAlign.right : pw.TextAlign.left;
    pw.TableRow row(
      List<String> cells, {
      bool head = false,
      bool strong = false,
    }) => pw.TableRow(
      verticalAlignment: pw.TableCellVerticalAlignment.bottom,
      decoration: head || strong
          ? pw.BoxDecoration(
              border: pw.Border(
                bottom: head
                    ? pw.BorderSide(color: k.rule, width: 0.5)
                    : pw.BorderSide.none,
                top: strong
                    ? pw.BorderSide(color: k.brand, width: 0.6)
                    : pw.BorderSide.none,
              ),
            )
          : null,
      children: [
        for (final (column, value) in cells.indexed)
          k.cell(
            value,
            font: head || strong ? k.bold : null,
            size: head ? 6.5 : 7,
            align: align(column),
          ),
      ],
    );
    return pw.Table(
      border: pw.TableBorder(
        bottom: pw.BorderSide(color: k.rule, width: 0.5),
      ),
      columnWidths: const {
        0: pw.FlexColumnWidth(0.9),
        1: pw.FlexColumnWidth(),
        2: pw.FlexColumnWidth(),
        3: pw.FlexColumnWidth(1.1),
        4: pw.FlexColumnWidth(),
        5: pw.FlexColumnWidth(),
        6: pw.FlexColumnWidth(),
        7: pw.FlexColumnWidth(1.2),
        8: pw.FlexColumnWidth(1.2),
        9: pw.FlexColumnWidth(1.2),
        10: pw.FlexColumnWidth(0.8),
        11: pw.FlexColumnWidth(1.1),
        12: pw.FlexColumnWidth(1.1),
      },
      children: [
        row(withholdingPdfColumns, head: true),
        for (final cells in withholdingPdfRows(v)) row(cells),
        row(withholdingPdfTotalsRow(v), strong: true),
      ],
    );
  }

  /// La firma electronica del agente, si el comprobante trae sus datos.
  pw.Widget? _signature() {
    final method = v.signatureMethod;
    final serial = v.certificateSerial;
    if (method == null && serial == null && v.fingerprint == null) {
      return null;
    }
    final detail = [
      'Firmado electrónicamente por el agente de retención',
      ?(method == null ? null : signatureMethodText(method)),
      ?(serial == null ? null : 'certificado $serial'),
    ].join(' · ');
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        k.text(
          'DOCUMENTO EMITIDO ELECTRÓNICAMENTE · NO REQUIERE SELLO HÚMEDO',
          size: 6.5,
          font: k.bold,
        ),
        k.text(detail, size: 6, color: k.secondary),
        if (v.fingerprint case final fingerprint?)
          k.text('Huella: $fingerprint', size: 5.5, color: k.faint),
      ],
    );
  }
}
