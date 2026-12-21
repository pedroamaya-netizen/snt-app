import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/features/invoicing/data/fiscal_pdf_kit.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/issuer_condition.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';

export 'package:seniat/features/invoicing/data/fiscal_pdf_kit.dart'
    show InvoicePdfAssets, invoicePdfPageFormat, loadInvoicePdfAssets;

// Representacion impresa de una factura o nota, armada en la app con el JSON
// del documento (decision del 2026-11-19: el core no genera PDF; la web arma
// el suyo).
//
// Distribucion de una factura de imprenta digital (ejemplo entregado el
// 2026-11-19): arriba el encabezado con el QR (tipo y numero, fecha y hora de
// emision, numero de control, fecha y hora de asignacion), luego emisor y
// cliente en una misma fila, las condiciones y el detalle; al pie de la hoja
// la tasa BCV y los totales (SubTotal, Exento, Descuento, Base imponible,
// IVA, IGTF y Total, en Bs. y en US$ si hay tasa) y la coletilla del core.
// Una factura corta cabe en una sola hoja; una larga sigue en las siguientes.
// El formato oficial de la Providencia SNAT/2026/00093 esta por validar.

/// Hasta cuantas lineas la factura se arma en una sola hoja, con los totales
/// al pie. Con mas, las lineas siguen en hojas nuevas.
const int invoicePdfSinglePageLines = 18;

PdfColor _pdf(Color color) => PdfColor.fromInt(color.toARGB32());

/// El PDF de [document], listo para guardar o compartir.
///
/// [issuerLogo] es el logo del emisor (Personalizacion, 11/12): va debajo
/// del logo del SENIAT. Sin el, el PDF sale como siempre.
///
/// Los recursos se leen aqui; el armado y la serializacion (fuentes, QR,
/// tablas) corren en otro isolate para no trabar la pantalla.
Future<Uint8List> buildInvoicePdf(
  FiscalDocument document, {
  AssetBundle? bundle,
  Uint8List? issuerLogo,
}) async => _renderInvoicePdf(
  document,
  await loadInvoicePdfAssets(bundle),
  issuerLogo,
);

/// Separada a proposito y no `async`: el cierre que va al isolate solo
/// captura estos valores, todos enviables (nada del bundle).
///
/// Un logo que no se puede dibujar (un WebP dañado: el core solo lee su
/// cabecera) no tumba el PDF: se arma de nuevo sin el.
Future<Uint8List> _renderInvoicePdf(
  FiscalDocument document,
  InvoicePdfAssets assets,
  Uint8List? issuerLogo,
) => Isolate.run(() async {
  if (issuerLogo == null) {
    return invoicePdfDocumentWith(document, assets).save();
  }
  try {
    return await invoicePdfDocumentWith(
      document,
      assets,
      issuerLogo: issuerLogo,
    ).save();
  } on Object {
    return invoicePdfDocumentWith(document, assets).save();
  }
});

/// El documento armado, antes de guardarlo. Separado para poder revisar su
/// contenido en los tests.
Future<pw.Document> invoicePdfDocument(
  FiscalDocument document, {
  AssetBundle? bundle,
  Uint8List? issuerLogo,
}) async => invoicePdfDocumentWith(
  document,
  await loadInvoicePdfAssets(bundle),
  issuerLogo: issuerLogo,
);

/// El documento armado con [assets] ya leidos. Es sincrono y no toca el
/// bundle: se puede llamar desde otro isolate. Un [issuerLogo] cuya
/// cabecera no se puede leer se omite.
pw.Document invoicePdfDocumentWith(
  FiscalDocument document,
  InvoicePdfAssets assets, {
  Uint8List? issuerLogo,
}) => _InvoicePdf(
  document,
  FiscalPdfKit.of(assets, issuerLogo: _imageOrNull(issuerLogo)),
).build();

pw.ImageProvider? _imageOrNull(Uint8List? bytes) {
  if (bytes == null || bytes.isEmpty) return null;
  try {
    return pw.MemoryImage(bytes);
  } on Object {
    return null;
  }
}

/// Arma el PDF de un documento; la pantalla recibe uno para poder cambiarlo
/// en los tests.
typedef InvoicePdfBuilder = Future<Uint8List> Function(FiscalDocument document);

/// El [InvoicePdfBuilder] de la app: [buildInvoicePdf] con las fuentes y los
/// logos del bundle.
Future<Uint8List> defaultInvoicePdfBuilder(FiscalDocument document) =>
    buildInvoicePdf(document);

/// La fecha y la hora por separado: `13/11/2026` y `04:18:41 p. m.`.
class _InvoicePdf {
  _InvoicePdf(this.d, this.k);

  final FiscalDocument d;

  /// Las piezas comunes con el despacho y el comprobante de retencion.
  final FiscalPdfKit k;

  pw.Font get regular => k.regular;
  pw.Font get medium => k.medium;
  pw.Font get bold => k.bold;
  PdfColor get brand => k.brand;
  PdfColor get ink => k.ink;
  PdfColor get secondary => k.secondary;
  PdfColor get faint => k.faint;
  PdfColor get rule => k.rule;
  final PdfColor danger = _pdf(AppColors.error);
  final PdfColor warning = _pdf(AppColors.warning);
  final PdfColor warningSurface = _pdf(AppColors.warningSurface);
  final PdfColor warningBorder = _pdf(AppColors.warningBorder);

  /// Las leyendas del pie, con la del emisor formal aparte: una sola vez y
  /// destacada (ver [documentLegends]).
  late final ({String? formal, List<String> legends}) _split = documentLegends(
    d,
  );

  bool get _note =>
      d.type == FiscalDocumentType.creditNote ||
      d.type == FiscalDocumentType.debitNote;

  pw.Widget _text(
    String value, {
    double size = 7.5,
    pw.Font? font,
    PdfColor? color,
    pw.TextAlign align = pw.TextAlign.left,
  }) => k.text(value, size: size, font: font, color: color, align: align);

  pw.Widget _field(String label, String? value) => k.field(label, value);

  pw.Widget _section(String label) => k.section(label);

  pw.Document build() {
    final doc = pw.Document(
      title: documentTitle(d),
      author: d.issuer.name,
      creator: 'SeniatApp',
    );
    final top = <pw.Widget>[
      _header(),
      pw.SizedBox(height: 8),
      _parties(),
      pw.SizedBox(height: 6),
      _conditions(),
      if (_note) ...[pw.SizedBox(height: 6), _adjusted()],
      if (d.status == FiscalDocumentStatus.annulled) ...[
        pw.SizedBox(height: 6),
        _annulled(),
      ],
      pw.SizedBox(height: 8),
    ];
    final bottom = <pw.Widget>[
      pw.SizedBox(height: 8),
      _summary(),
      pw.SizedBox(height: 6),
      if (_split.formal case final formal?) ...[
        _formalLegend(formal),
        pw.SizedBox(height: 6),
      ],
      _legends(),
    ];
    if (d.lines.length <= invoicePdfSinglePageLines) {
      // Una hoja: el detalle ocupa el espacio libre y los totales quedan al
      // pie, como en la factura de ejemplo.
      return doc..addPage(
        pw.Page(
          pageFormat: invoicePdfPageFormat,
          margin: FiscalPdfKit.margin,
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              ...top,
              _detail(),
              pw.Spacer(),
              ...bottom,
              _footer(),
            ],
          ),
        ),
      );
    }
    return doc..addPage(
      pw.MultiPage(
        pageFormat: invoicePdfPageFormat,
        margin: FiscalPdfKit.margin,
        footer: (_) => _footer(),
        build: (_) => [...top, _detail(), ...bottom],
      ),
    );
  }

  /// Un borrador (la vista previa antes de firmar) todavia no tiene numero
  /// ni numero de control: los asigna el core al emitir.
  static const _pendingText = 'se asigna al firmar';

  /// Una proforma nueva recibe su numero al guardarla, no al firmar.
  static const _pendingProformaText = 'se asigna al guardar';

  (String, String?) _titles() {
    final title = '${documentKindName(d.type).toUpperCase()} ELECTRÓNICA';
    if (_note) {
      final ref = d.reference;
      return (title, ref == null ? null : 'SOBRE LA FACTURA Nº ${ref.number}');
    }
    return (
      title,
      d.status == FiscalDocumentStatus.annulled
          ? 'ANULADA · COMPENSADA CON NOTA DE CRÉDITO'
          : null,
    );
  }

  pw.Widget _header() {
    final (title, subtitle) = _titles();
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
            _text(title, size: 8.5, font: bold, color: brand),
            if (subtitle != null)
              _text(subtitle, size: 6.5, font: medium, color: secondary),
            _text(
              d.number.isNotEmpty
                  ? 'Nº ${d.number}'
                  : d.type == FiscalDocumentType.proforma
                  ? 'Nº $_pendingProformaText'
                  : 'Nº $_pendingText',
              size: 14,
              font: bold,
              color: brand,
            ),
            line('Fecha de emisión', date),
            line('Hora de emisión', time),
            line(
              'Nº de control',
              // Una proforma nunca lleva numero de control.
              d.controlNumber ??
                  (d.number.isEmpty && d.type != FiscalDocumentType.proforma
                      ? _pendingText
                      : '—'),
            ),
            if (assigned != null) ...[
              line('Fecha de asignación', assigned.$1),
              line('Hora de asignación', assigned.$2),
            ],
          ],
        ),
        if (d.qrUrl case final url?) ...[
          pw.SizedBox(width: 8),
          k.qr(url),
        ],
      ],
    );
  }

  /// Del cliente ([contact] en `false`) van el nombre, el RIF y, solo si es
  /// persona juridica y lo trae, su domicilio fiscal (08/12); correo y
  /// telefono no se exponen (07/12).
  pw.Widget _party(String label, FiscalParty p, {bool contact = true}) =>
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _section(label),
          _field('Nombre o Razón Social', p.name),
          _field('RIF/CI', formatRif(p.taxId)),
          if (contact) ...[
            _field('Domicilio Fiscal', p.address),
            _field('Teléfono', p.phone),
            _field('Correo', p.email),
          ] else if (receiverAddressOf(p) case final address?)
            _field('Domicilio Fiscal', address),
          if (p.special ?? false) _field('Contribuyente especial', 'Sí'),
        ],
      );

  /// Emisor y cliente en la misma fila, dentro de un recuadro.
  pw.Widget _parties() => pw.Container(
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: rule, width: 0.6),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: _party('Emisor', d.issuer)),
        pw.SizedBox(width: 14),
        pw.Expanded(
          child: _party(
            _note ? 'Adquirente' : 'Adquirente / Cliente',
            d.receiver,
            contact: false,
          ),
        ),
      ],
    ),
  );

  pw.Widget _conditions() {
    final facts = documentConditionFacts(d)
        .where((f) => f.$1 != 'Tasa BCV')
        .toList();
    if (facts.isEmpty) return pw.SizedBox();
    return pw.Wrap(
      spacing: 16,
      runSpacing: 2,
      children: [for (final (label, value) in facts) _field(label, value)],
    );
  }

  pw.Widget _adjusted() {
    return pw.Wrap(
      spacing: 16,
      runSpacing: 2,
      children: [
        for (final (label, value) in invoicePdfAdjustedFacts(d))
          _field(label, value),
      ],
    );
  }

  pw.Widget _annulled() => pw.Container(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: danger, width: 1.2),
    ),
    child: _text(
      'FACTURA ANULADA · SIN EFECTOS FISCALES',
      font: bold,
      color: danger,
      align: pw.TextAlign.center,
    ),
  );

  pw.Widget _cell(
    String value, {
    pw.Font? font,
    PdfColor? color,
    double size = 7,
    pw.TextAlign align = pw.TextAlign.left,
  }) => k.cell(value, font: font, color: color, size: size, align: align);

  /// Las columnas del detalle de la factura de ejemplo, sin `Código` ni
  /// `Unid.`, que el core no tiene. «% Desc.» es la promocion o regalo de la
  /// linea sobre su monto (10/12), con su texto debajo de la descripcion, y
  /// el total de la linea ya va rebajado: asi la suma de las lineas es la
  /// base de los totales.
  pw.Widget _detail() {
    const right = pw.TextAlign.right;
    pw.Widget head(String v, {pw.TextAlign align = pw.TextAlign.left}) =>
        _cell(v, font: bold, size: 6.5, align: align);
    return pw.Table(
      border: pw.TableBorder(bottom: pw.BorderSide(color: rule, width: 0.5)),
      columnWidths: const {
        0: pw.FixedColumnWidth(28),
        1: pw.FlexColumnWidth(),
        2: pw.FixedColumnWidth(68),
        3: pw.FixedColumnWidth(40),
        4: pw.FixedColumnWidth(30),
        5: pw.FixedColumnWidth(68),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.5)),
          ),
          children: [
            head('Cant.'),
            head('Concepto / Descripción'),
            head('Precio Unitario', align: right),
            head('% Desc.', align: right),
            head('Alíc.', align: right),
            head('Total', align: right),
          ],
        ),
        for (final l in d.lines)
          pw.TableRow(
            verticalAlignment: pw.TableCellVerticalAlignment.top,
            children: [
              _cell(formatQuantity(l.quantity)),
              _lineDescription(l),
              _cell('${formatCentsDigits(l.unitPriceCents)} Bs.', align: right),
              _cell(
                discountPercentText(l.discountCents ?? 0, l.amountCents),
                align: right,
              ),
              _cell('(${l.rateCode})', align: right),
              _cell('${formatCentsDigits(l.netCents)} Bs.', align: right),
            ],
          ),
        // Las promociones y regalos (18/12): lineas en negativo al final.
        for (final p in d.promotions)
          pw.TableRow(
            verticalAlignment: pw.TableCellVerticalAlignment.top,
            children: [
              _cell(''),
              _cell(
                p.description.trim().isEmpty
                    ? 'Promoción / Regalo'
                    : p.description.trim(),
              ),
              _cell(''),
              _cell(''),
              _cell(''),
              _cell('-${formatCentsDigits(p.amountCents)} Bs.', align: right),
            ],
          ),
      ],
    );
  }

  /// La descripcion de una linea y, si tiene promocion o regalo, su texto y
  /// su monto debajo, en gris.
  pw.Widget _lineDescription(FiscalDocumentLine l) {
    final text = [l.description, ?lineRateMark(l.rateCode)].join(' ');
    final discount = l.discountCents ?? 0;
    if (discount <= 0) return _cell(text);
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5, horizontal: 2),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _text(text, size: 7),
          _text(
            invoicePdfDiscountText(l),
            size: 6,
            color: secondary,
          ),
        ],
      ),
    );
  }

  /// Al pie, a la izquierda la tasa BCV y la firma; a la derecha los totales.
  pw.Widget _summary() => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _signature(),
            if (d.bcvRate case final rate?) ...[
              pw.SizedBox(height: 4),
              _field(
                'Tipo de cambio BCV a la fecha de emisión',
                formatCentsDigits((rate * 100).round()),
              ),
            ],
            // La moneda de referencia (11/12), con los valores del documento.
            if (referenceEquivalentLine(d) case final reference?) ...[
              pw.SizedBox(height: 2),
              _text(reference, size: 7),
            ],
          ],
        ),
      ),
      pw.SizedBox(width: 14),
      pw.SizedBox(width: 250, child: _totals()),
    ],
  );

  /// En US$ al tipo de cambio de la emision, como la factura de ejemplo.
  String _usd(int cents) =>
      '${formatCentsDigits((cents / d.bcvRate!).round())} USD';

  pw.Widget _totals() {
    final t = d.totals;
    final withUsd = d.bcvRate != null && d.bcvRate! > 0;
    final rows = invoicePdfTotalRows(t);
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(),
        if (withUsd) 1: const pw.FixedColumnWidth(66),
        (withUsd ? 2 : 1): const pw.FixedColumnWidth(78),
      },
      children: [
        for (final (label, cents, strong) in rows)
          pw.TableRow(
            decoration: strong
                ? pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: brand, width: 0.6),
                    ),
                  )
                : null,
            children: [
              _cell('$label:', font: strong ? bold : regular, size: 7.5),
              if (withUsd)
                _cell(
                  _usd(cents),
                  font: strong ? bold : regular,
                  size: 7.5,
                  align: pw.TextAlign.right,
                ),
              _cell(
                '${formatCentsDigits(cents)} Bs.',
                font: strong ? bold : regular,
                size: 7.5,
                align: pw.TextAlign.right,
              ),
            ],
          ),
      ],
    );
  }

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
          '${signatureMethodText(s.method)} · '
          'certificado ${s.certificateSerial}',
          size: 6,
          color: secondary,
        ),
        if (d.fingerprint case final fingerprint?)
          _text('Huella: $fingerprint', size: 5.5, color: faint),
      ],
    );
  }

  /// La coletilla del core, repartida como en la factura de ejemplo: el
  /// parrafo de IGTF y cambio, la linea de la providencia en negrita y
  /// centrada, la direccion del SENIAT centrada y la del rango de control en
  /// el pie ([_footer]). Con menos de tres parrafos van todos seguidos.
  pw.Widget _legends() {
    final l = _split.legends;
    if (l.length < 3) {
      return _text(l.join(' '), size: 6.5, align: pw.TextAlign.justify);
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _text(l[0], size: 6.5, align: pw.TextAlign.justify),
        pw.SizedBox(height: 6),
        _text(
          l[1].toUpperCase(),
          size: 7,
          font: bold,
          align: pw.TextAlign.center,
        ),
        // Entre la providencia y el rango: la direccion del SENIAT.
        for (final middle in l.sublist(2, l.length - 1)) ...[
          pw.SizedBox(height: 4),
          _text(middle, size: 6.5, align: pw.TextAlign.center),
        ],
      ],
    );
  }

  /// La leyenda del emisor formal: recuadrada, en negrita y centrada, a lo
  /// ancho de la hoja, para que no se pierda entre las demas.
  pw.Widget _formalLegend(String text) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: pw.BoxDecoration(
      color: warningSurface,
      border: pw.Border.all(color: warningBorder, width: 0.8),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
    ),
    child: _text(
      text,
      size: 8,
      font: bold,
      color: warning,
      align: pw.TextAlign.center,
    ),
  );

  pw.Widget _footer() => k.footer(
    legend: _split.legends.length >= 3 ? _split.legends.last : null,
  );
}

/// La factura que ajusta una nota, como `(rotulo, valor)`; `null` sale «—».
///
/// El monto solo si el core lo manda (`referencia.total`; las notas emitidas
/// antes del 23/11 no lo traen). El tipo de ajuste, solo en las notas de
/// credito que lo traen (desde el 10/12).
List<(String, String?)> invoicePdfAdjustedFacts(FiscalDocument d) {
  final r = d.reference;
  return [
    ('Nº de Factura Afectada', r?.number),
    ('Nº de control', r?.controlNumber),
    (
      'Fecha de Factura Afectada',
      r == null ? null : formatShortDate(r.issuedAt),
    ),
    if (r?.totalCents case final total?)
      ('Monto de Factura Afectada', formatCents(total)),
    if (d.adjustmentType case final type?) ('Tipo de ajuste', type.label),
    ('Motivo', d.reason),
  ];
}

/// El texto de la promocion o regalo bajo la descripcion de una linea:
/// `Promoción 2x1: -50,00 Bs.`.
String invoicePdfDiscountText(FiscalDocumentLine l) {
  final text = (l.discountDescription ?? '').trim();
  final amount = '-${formatCentsDigits(l.discountCents ?? 0)} Bs.';
  return text.isEmpty ? 'Descuento: $amount' : '$text: $amount';
}

/// Las filas de totales del pie del PDF: `(rotulo, centimos, destacada)`.
///
/// «Descuento» es la suma de los descuentos por linea del contrato anterior
/// (10/12): el subtotal, las bases y el IVA ya vienen rebajados.
/// «Promociones y regalos» (18/12) son las lineas en negativo: no tocan la
/// base ni el IVA, y solo salen si el documento las lleva. La base y el IVA de
/// la alicuota adicional (`A`) solo salen si el documento la usa: la base como
/// «16,00 % + 15,00 %» y el IVA partido en «IVA 16,00 % (base adicional)» e
/// «IVA 15,00 % adicional» ([additionalVatSplit]).
List<(String, int, bool)> invoicePdfTotalRows(FiscalDocumentTotals t) {
  final (additionalGeneral, additionalExtra) = additionalVatSplit(
    t.additionalBase,
    t.additionalVat,
  );
  return [
    ('SubTotal', t.subtotal, false),
    ('Exento', t.exempt, false),
    ('Descuento', t.discount, false),
    ('Base imponible 16,00 %', t.generalBase, false),
    if (t.reducedBase != 0) ('Base imponible 8,00 %', t.reducedBase, false),
    if (t.additionalBase != 0)
      ('Base imponible 16,00 % + 15,00 %', t.additionalBase, false),
    ('IVA 16,00 %', t.generalVat, false),
    if (t.reducedVat != 0) ('IVA 8,00 %', t.reducedVat, false),
    if (t.additionalVat != 0) ...[
      ('IVA 16,00 % (base adicional)', additionalGeneral, false),
      ('IVA 15,00 % adicional', additionalExtra, false),
    ],
    if (t.promotions != 0) ('Promociones y regalos', -t.promotions, false),
    ('IGTF (3 %)', t.igtf, false),
    ('Total', t.totalToPay, true),
  ];
}
