import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seniat/core/theme/app_colors.dart';

// Las piezas comunes de los PDF fiscales que arma el telefono (factura y
// nota, despacho, comprobante de retencion): recursos, colores, textos,
// recuadros, QR, logos y pie. Asi todos hablan el mismo lenguaje visual y un
// cambio de estilo se hace en un solo lugar.

/// La hoja de los documentos fiscales: carta vertical.
const PdfPageFormat invoicePdfPageFormat = PdfPageFormat.letter;

/// El texto de la Providencia SNAT/2026/00093, tal como lo manda el core en
/// las leyendas de la factura (`leyenda-providencia`). Es el respaldo de un
/// documento cuyo pie no vino del core.
const String providenciaLegend =
    'Documento que se emite de acuerdo a lo establecido en la Providencia '
    'Administrativa SNAT/2026/00093 publicada en la G.O. N° 43.484 del '
    '21/10/2026';

/// Las fuentes y los logos de los PDF fiscales, ya leidos del bundle.
///
/// El PDF se arma en otro isolate y el bundle no puede cruzar: se leen aqui
/// y viajan como bytes ([ByteData] y [Uint8List] se copian al enviarse).
class InvoicePdfAssets {
  /// Crea los recursos.
  const InvoicePdfAssets({
    required this.regular,
    required this.medium,
    required this.bold,
    required this.seniatLogo,
    required this.ministryLogo,
  });

  /// Georama regular.
  final ByteData regular;

  /// Georama media.
  final ByteData medium;

  /// Georama negrita.
  final ByteData bold;

  /// Logo extendido del SENIAT (PNG).
  final Uint8List seniatLogo;

  /// Logo del ministerio (PNG).
  final Uint8List ministryLogo;
}

/// Lee del bundle las fuentes y los logos de los PDF fiscales.
Future<InvoicePdfAssets> loadInvoicePdfAssets([AssetBundle? bundle]) async {
  final assets = bundle ?? rootBundle;
  Future<ByteData> font(String weight) =>
      assets.load('assets/fonts/Georama/static/Georama-$weight.ttf');
  Future<Uint8List> logo(String name) async =>
      (await assets.load('assets/logos/$name')).buffer.asUint8List();
  return InvoicePdfAssets(
    regular: await font('Regular'),
    medium: await font('Medium'),
    bold: await font('Bold'),
    seniatLogo: await logo('logo-seniat-extended-positive.png'),
    ministryLogo: await logo('logo-ministerio-economia-finanzas.png'),
  );
}

PdfColor _pdf(Color color) => PdfColor.fromInt(color.toARGB32());

/// Como autorizo la persona la firma, en palabras: `DISPOSITIVO` es la
/// llave del telefono; cualquier otro, la clave del certificado.
String signatureMethodText(String method) => method == 'DISPOSITIVO'
    ? 'firma del teléfono (biometría o clave)'
    : 'clave de firma';

/// Las piezas visuales compartidas, con las fuentes y los logos ya
/// convertidos para `pdf`. Se crea una por documento, dentro del isolate.
class FiscalPdfKit {
  /// Crea el kit con los recursos ya convertidos.
  FiscalPdfKit({
    required this.regular,
    required this.medium,
    required this.bold,
    required this.seniatLogo,
    required this.ministryLogo,
    this.issuerLogo,
  });

  /// El kit de [assets]; [issuerLogo] va debajo del logo del SENIAT.
  factory FiscalPdfKit.of(
    InvoicePdfAssets assets, {
    pw.ImageProvider? issuerLogo,
  }) => FiscalPdfKit(
    regular: pw.Font.ttf(assets.regular),
    medium: pw.Font.ttf(assets.medium),
    bold: pw.Font.ttf(assets.bold),
    seniatLogo: pw.MemoryImage(assets.seniatLogo),
    ministryLogo: pw.MemoryImage(assets.ministryLogo),
    issuerLogo: issuerLogo,
  );

  /// Georama regular.
  final pw.Font regular;

  /// Georama media.
  final pw.Font medium;

  /// Georama negrita.
  final pw.Font bold;

  /// Logo del SENIAT, arriba a la izquierda.
  final pw.ImageProvider seniatLogo;

  /// Logo del ministerio, en el pie.
  final pw.ImageProvider ministryLogo;

  /// Logo del emisor, debajo del del SENIAT; `null` sin logo.
  final pw.ImageProvider? issuerLogo;

  /// Margenes de la hoja.
  static const margin = pw.EdgeInsets.fromLTRB(32, 28, 32, 24);

  /// Caja del logo del emisor (pt), como en la web: cabe bajo el del SENIAT
  /// sin empujar el encabezado.
  static const _issuerLogoWidth = 120.0;
  static const _issuerLogoHeight = 34.0;

  /// Color de marca: titulos y numero del documento.
  final PdfColor brand = _pdf(AppColors.brand900);

  /// Rotulos de seccion.
  final PdfColor info = _pdf(AppColors.info);

  /// Texto principal.
  final PdfColor ink = _pdf(AppColors.neutral900);

  /// Texto secundario.
  final PdfColor secondary = _pdf(AppColors.neutral500);

  /// Texto tenue (huella, pie).
  final PdfColor faint = _pdf(AppColors.neutral400);

  /// Lineas y bordes.
  final PdfColor rule = _pdf(AppColors.neutral200);

  /// El estilo base: Georama regular a 7,5 pt en tinta.
  pw.TextStyle style({double size = 7.5, pw.Font? font, PdfColor? color}) =>
      pw.TextStyle(
        font: font ?? regular,
        fontSize: size,
        color: color ?? ink,
        lineSpacing: 1,
      );

  /// Un texto con [style].
  pw.Widget text(
    String value, {
    double size = 7.5,
    pw.Font? font,
    PdfColor? color,
    pw.TextAlign align = pw.TextAlign.left,
  }) => pw.Text(
    value,
    textAlign: align,
    style: style(size: size, font: font, color: color),
  );

  /// `Rotulo: valor` en una linea, el rotulo en negrita; sin valor, «—».
  pw.Widget field(String label, String? value, {double size = 7.5}) =>
      pw.RichText(
        text: pw.TextSpan(
          style: style(size: size),
          children: [
            pw.TextSpan(
              text: '$label: ',
              style: style(size: size, font: bold),
            ),
            pw.TextSpan(text: value == null || value.isEmpty ? '—' : value),
          ],
        ),
      );

  /// El rotulo de un bloque, en mayusculas.
  pw.Widget section(String label) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: text(label.toUpperCase(), size: 6.5, font: bold, color: info),
  );

  /// Un recuadro de bordes redondeados.
  pw.Widget box(pw.Widget child) => pw.Container(
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: rule, width: 0.6),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
    ),
    child: child,
  );

  /// Una linea del encabezado, alineada a la derecha: `Rotulo: valor`.
  pw.Widget headerLine(String label, String value) => pw.RichText(
    textAlign: pw.TextAlign.right,
    text: pw.TextSpan(
      style: style(color: secondary),
      children: [
        pw.TextSpan(text: '$label: '),
        pw.TextSpan(
          text: value,
          style: style(font: bold),
        ),
      ],
    ),
  );

  /// Una celda de tabla.
  pw.Widget cell(
    String value, {
    pw.Font? font,
    PdfColor? color,
    double size = 7,
    pw.TextAlign align = pw.TextAlign.left,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2.5, horizontal: 2),
    child: text(value, font: font, color: color, size: size, align: align),
  );

  /// El QR de [url] recuadrado, a la derecha del encabezado.
  pw.Widget qr(String url) => pw.Container(
    padding: const pw.EdgeInsets.all(3),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: rule, width: 0.6),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
    ),
    child: pw.BarcodeWidget(
      barcode: pw.Barcode.qrCode(),
      data: url,
      width: 64,
      height: 64,
    ),
  );

  /// El logo del SENIAT y, debajo, el del emisor si tiene (11/12), sin
  /// deformarlo dentro de su caja.
  pw.Widget logos() {
    final logo = issuerLogo;
    if (logo == null) return pw.Image(seniatLogo, height: 30);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Image(seniatLogo, height: 30),
        pw.SizedBox(height: 6),
        pw.SizedBox(
          width: _issuerLogoWidth,
          height: _issuerLogoHeight,
          child: pw.Image(
            logo,
            alignment: pw.Alignment.centerLeft,
          ),
        ),
      ],
    );
  }

  /// Las leyendas del core en el cuerpo, centradas, una debajo de la otra:
  /// todas menos la ultima, que va en el pie ([footer]). Asi se pinta el pie
  /// del despacho y del comprobante de retencion.
  List<pw.Widget> bodyLegends(List<String> legends) => [
    for (final legend in footerSplit(legends).body) ...[
      text(legend, size: 6.5, align: pw.TextAlign.center),
      pw.SizedBox(height: 4),
    ],
  ];

  /// [legends] partidas entre el cuerpo y el pie: con dos o mas, la ultima
  /// (el rango de control) va al pie de cada hoja.
  static ({List<String> body, String? footer}) footerSplit(
    List<String> legends,
  ) => legends.length < 2
      ? (body: legends, footer: null)
      : (
          body: legends.sublist(0, legends.length - 1),
          footer: legends.last,
        );

  /// El pie de cada hoja: [legend] centrada (si hay), el logo del ministerio
  /// y la identificacion del sistema.
  pw.Widget footer({String? legend}) => pw.Container(
    margin: const pw.EdgeInsets.only(top: 4),
    padding: const pw.EdgeInsets.only(top: 4),
    decoration: pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: rule, width: 0.6)),
    ),
    child: pw.Column(
      children: [
        if (legend != null) text(legend, size: 6.5, align: pw.TextAlign.center),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            pw.Image(ministryLogo, height: 16),
            pw.Spacer(),
            text(
              'Servicio Nacional Integrado de Administración Aduanera y '
              'Tributaria · Facturación Electrónica v1.0',
              size: 6,
              color: faint,
            ),
          ],
        ),
      ],
    ),
  );
}
