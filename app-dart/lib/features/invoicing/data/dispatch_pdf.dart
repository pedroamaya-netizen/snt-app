import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/features/invoicing/data/fiscal_pdf_kit.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

// Representacion impresa de una orden de entrega o guia de despacho, armada
// en la app con el JSON del core (el core solo genera el XML firmado). Sigue
// el lenguaje de la factura: logos del SENIAT y del emisor, encabezado con
// numero y numero de control, partes, detalle y el pie del core tal cual.
// No lleva IVA: ampara el traslado. Desde el flujo unico lleva el precio
// referencial y el subtotal de cada linea si tiene precios, el peso si se
// informo, los totales y, si se anulo, la marca con fecha y motivo. El
// formato oficial esta por validar con fiscalizacion.

/// Arma el PDF de un despacho; las pantallas reciben uno para poder
/// cambiarlo en los tests.
typedef DispatchPdfBuilder = Future<Uint8List> Function(Dispatch dispatch);

/// El PDF de [dispatch]. [issuerLogo] es el logo del emisor (va debajo del
/// del SENIAT, como en los demas documentos propios). Los recursos se leen
/// aqui y el armado corre en otro isolate.
Future<Uint8List> buildDispatchPdf(
  Dispatch dispatch, {
  AssetBundle? bundle,
  Uint8List? issuerLogo,
}) async => _render(dispatch, await loadInvoicePdfAssets(bundle), issuerLogo);

/// Separada y no `async`: el cierre que va al isolate solo captura valores
/// enviables. Un logo que no se puede dibujar no tumba el PDF.
Future<Uint8List> _render(
  Dispatch dispatch,
  InvoicePdfAssets assets,
  Uint8List? issuerLogo,
) => Isolate.run(() async {
  if (issuerLogo == null) {
    return dispatchPdfDocumentWith(dispatch, assets).save();
  }
  try {
    return await dispatchPdfDocumentWith(
      dispatch,
      assets,
      issuerLogo: issuerLogo,
    ).save();
  } on Object {
    return dispatchPdfDocumentWith(dispatch, assets).save();
  }
});

/// El documento armado con [assets] ya leidos. Es sincrono y no toca el
/// bundle: se puede llamar desde otro isolate y revisar en los tests.
pw.Document dispatchPdfDocumentWith(
  Dispatch dispatch,
  InvoicePdfAssets assets, {
  Uint8List? issuerLogo,
}) => _DispatchPdf(
  dispatch,
  FiscalPdfKit.of(
    assets,
    issuerLogo: issuerLogo == null || issuerLogo.isEmpty
        ? null
        : pw.MemoryImage(issuerLogo),
  ),
).build();

/// La leyenda propia del despacho sin precios, antes del pie del core.
const String dispatchPdfNotice =
    'Documento que ampara el traslado de la mercancía. No lleva precios ni '
    'IVA y no sustituye a la factura.';

/// La leyenda propia del despacho con precios: son referenciales.
const String dispatchPdfPricesNotice =
    'Documento que ampara el traslado de la mercancía. Los precios son '
    'referenciales, sin IVA, y no sustituye a la factura.';

class _DispatchPdf {
  _DispatchPdf(this.d, this.k);

  final Dispatch d;

  /// Las piezas comunes con la factura y el comprobante de retencion.
  final FiscalPdfKit k;

  pw.Font get bold => k.bold;
  PdfColor get brand => k.brand;
  PdfColor get secondary => k.secondary;
  PdfColor get faint => k.faint;
  PdfColor get rule => k.rule;

  pw.Widget _text(
    String value, {
    double size = 7.5,
    pw.Font? font,
    PdfColor? color,
    pw.TextAlign align = pw.TextAlign.left,
  }) => k.text(value, size: size, font: font, color: color, align: align);

  pw.Widget _field(String label, String? value) => k.field(label, value);

  pw.Widget _section(String label) => k.section(label);

  pw.Widget _box(pw.Widget child) => k.box(child);

  pw.Document build() =>
      pw.Document(
        title: dispatchTitle(d),
        author: d.issuer.name,
        creator: 'SeniatApp',
      )..addPage(
        pw.MultiPage(
          pageFormat: invoicePdfPageFormat,
          margin: FiscalPdfKit.margin,
          footer: (_) => _footer(),
          build: (_) => [
            _header(),
            if (d.isVoided) ...[pw.SizedBox(height: 6), _voided()],
            pw.SizedBox(height: 8),
            _parties(),
            pw.SizedBox(height: 6),
            _conditions(),
            pw.SizedBox(height: 6),
            _transport(),
            pw.SizedBox(height: 8),
            _detail(),
            if (dispatchTotalsFacts(d) case final totals
                when totals.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    for (final (label, value) in totals) _field(label, value),
                  ],
                ),
              ),
            ],
            pw.SizedBox(height: 8),
            _signature(),
            pw.SizedBox(height: 4),
            _text(
              d.withPrices ? dispatchPdfPricesNotice : dispatchPdfNotice,
              size: 7,
              font: bold,
            ),
            pw.SizedBox(height: 4),
            ...k.bodyLegends(d.legends),
          ],
        ),
      );

  pw.Widget _header() {
    final (date, time) = formatDateAndTime(d.issuedAt);
    final assigned = d.controlAssignedAt == null
        ? null
        : formatDateAndTime(d.controlAssignedAt!);
    pw.Widget line(String label, String value) => k.headerLine(label, value);
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        k.logos(),
        pw.Spacer(),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _text(
              d.type.label.toUpperCase(),
              size: 8.5,
              font: bold,
              color: brand,
            ),
            _text('Nº ${d.number}', size: 14, font: bold, color: brand),
            line('Fecha de emisión', date),
            line('Hora de emisión', time),
            line('Nº de control', d.controlNumber ?? '—'),
            if (assigned != null) ...[
              line('Fecha de asignación', assigned.$1),
              line('Hora de asignación', assigned.$2),
            ],
            line('Estado', dispatchStateLabel(d)),
          ],
        ),
      ],
    );
  }

  /// Rojo de error de la app: el kit fiscal no trae uno propio.
  static final PdfColor _error = PdfColor.fromInt(
    AppColors.error.toARGB32(),
  );

  /// La marca del documento anulado: se conserva, con fecha y motivo.
  pw.Widget _voided() => pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(6),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _error, width: 0.8),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
    ),
    child: _text(
      [
        'DOCUMENTO ANULADO',
        if (d.voidedAt case final at?) 'el ${formatShortDate(at)}',
        if (d.voidReason case final reason? when reason.isNotEmpty)
          'Motivo: $reason',
      ].join(' · '),
      font: bold,
      color: _error,
    ),
  );

  pw.Widget _parties() => _box(
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _section('Emisor'),
              _field('Nombre o Razón Social', d.issuer.name),
              _field('RIF', formatRif(d.issuer.taxId)),
              _field('Domicilio Fiscal', d.issuer.address),
            ],
          ),
        ),
        pw.SizedBox(width: 14),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _section('Destinatario'),
              _field('Nombre o Razón Social', d.recipient.name),
              _field('RIF', formatRif(d.recipient.taxId)),
              _field('Dirección de destino', d.destination),
            ],
          ),
        ),
      ],
    ),
  );

  /// El traslado: lo corto (fecha, motivo) en una fila y la factura, que es
  /// un texto largo, en su propia linea. Un dato vacio no sale: no queda el
  /// rotulo suelto ni el hueco.
  pw.Widget _conditions() {
    const shown = {'Factura'};
    const hidden = {
      'Fecha de emisión',
      'Destinatario',
      'RIF del destinatario',
      'Dirección de destino',
    };
    final facts = [
      for (final (label, value) in dispatchFacts(d, pdf: true))
        if (!hidden.contains(label) && value.trim().isNotEmpty) (label, value),
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Wrap(
          spacing: 16,
          runSpacing: 2,
          children: [
            for (final (label, value) in facts)
              if (!shown.contains(label)) _field(label, value),
          ],
        ),
        for (final (label, value) in facts)
          if (shown.contains(label)) ...[
            pw.SizedBox(height: 2),
            _field(label, value),
          ],
      ],
    );
  }

  /// Una linea de un bloque: uno o dos datos lado a lado.
  pw.Widget _transportLine(List<(String, String)> row) => pw.Wrap(
    spacing: 16,
    runSpacing: 2,
    children: [for (final (label, value) in row) _field(label, value)],
  );

  /// El vehiculo y el conductor, uno junto al otro y en tres lineas cada uno
  /// (pedido del 18/12).
  pw.Widget _transport() {
    final lines = dispatchTransportLines(d.transport);
    pw.Widget block(String title, List<List<(String, String)>> rows) =>
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _section(title),
              for (final row in rows) ...[
                _transportLine(row),
                pw.SizedBox(height: 2),
              ],
            ],
          ),
        );
    return _box(
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          block('Vehículo', lines.vehicle),
          pw.SizedBox(width: 14),
          block('Conductor', lines.driver),
        ],
      ),
    );
  }

  pw.Widget _cell(
    String value, {
    pw.Font? font,
    double size = 7,
    pw.TextAlign align = pw.TextAlign.left,
  }) => k.cell(value, font: font, size: size, align: align);

  /// Las lineas: numero, cantidad, unidad, descripcion; el precio
  /// unitario y el subtotal si el documento lleva precios (Bs., sin IVA);
  /// el peso si alguna linea lo trae; y, en el despacho de una factura, la
  /// linea de la factura que ampara.
  pw.Widget _detail() {
    final withInvoice = d.lines.any((l) => l.invoiceLine != null);
    final withPrices = d.lines.any((l) => l.unitPriceCents != null);
    final withWeight = d.lines.any((l) => l.weightGrams != null);
    pw.Widget head(String v, {pw.TextAlign align = pw.TextAlign.left}) =>
        _cell(v, font: bold, size: 6.5, align: align);
    const right = pw.TextAlign.right;
    String money(int? cents) => cents == null ? '—' : formatCentsDigits(cents);
    final widths = <pw.TableColumnWidth>[
      const pw.FixedColumnWidth(22),
      const pw.FixedColumnWidth(44),
      const pw.FixedColumnWidth(34),
      const pw.FlexColumnWidth(),
      if (withPrices) ...[
        const pw.FixedColumnWidth(58),
        const pw.FixedColumnWidth(62),
      ],
      if (withWeight) const pw.FixedColumnWidth(48),
      if (withInvoice) const pw.FixedColumnWidth(40),
    ];
    return pw.Table(
      border: pw.TableBorder(bottom: pw.BorderSide(color: rule, width: 0.5)),
      columnWidths: widths.asMap(),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.5)),
          ),
          children: [
            head('Nº'),
            head('Cant.', align: right),
            head('Unid.'),
            head('Descripción'),
            if (withPrices) ...[
              head('Precio unit. (Bs.)', align: right),
              head('Subtotal ref. (Bs.)', align: right),
            ],
            if (withWeight) head('Peso (kg)', align: right),
            if (withInvoice) head('Línea fact.', align: right),
          ],
        ),
        for (final l in d.lines)
          pw.TableRow(
            children: [
              _cell('${l.line}'),
              _cell(formatDispatchQuantity(l.quantity), align: right),
              _cell(l.unit),
              _cell(l.description),
              if (withPrices) ...[
                _cell(money(l.unitPriceCents), align: right),
                _cell(money(l.subtotalCents), align: right),
              ],
              if (withWeight)
                _cell(
                  switch (l.weightGrams) {
                    final w? => formatWeight(w).replaceAll(' kg', ''),
                    null => '—',
                  },
                  align: right,
                ),
              if (withInvoice)
                _cell(l.invoiceLine?.toString() ?? '—', align: right),
            ],
          ),
      ],
    );
  }

  String _method(String method) =>
      method == 'DISPOSITIVO' ? 'firma del teléfono' : 'clave de firma';

  pw.Widget _signature() {
    final s = d.signature;
    if (s == null) return _text('Documento sin firmar.', color: secondary);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _text(
          'DOCUMENTO EMITIDO ELECTRÓNICAMENTE · NO REQUIERE SELLO HÚMEDO',
          size: 6.5,
          font: bold,
        ),
        _text(
          'Firmado por ${s.signer} el '
          '${formatDateTimeLabel(s.signedAt, withSeconds: true)} · '
          '${_method(s.method)} · certificado ${s.certificateSerial}',
          size: 6,
          color: secondary,
        ),
        if (d.fingerprint case final fingerprint?)
          _text('Huella: $fingerprint', size: 5.5, color: faint),
      ],
    );
  }

  pw.Widget _footer() =>
      k.footer(legend: FiscalPdfKit.footerSplit(d.legends).footer);
}

/// El PDF del despacho sin logo; las pantallas usan el de
/// `dispatchPdfBuilderProvider`, que agrega el logo de la cuenta.
Future<Uint8List> defaultDispatchPdfBuilder(Dispatch dispatch) =>
    buildDispatchPdf(dispatch);
