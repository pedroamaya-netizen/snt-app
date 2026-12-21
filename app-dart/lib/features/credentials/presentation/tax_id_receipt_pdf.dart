import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// Nombre del archivo, el mismo que pone la web desde el 2026-11-11:
/// `comprobante-rif-V267991886.pdf`, con el RIF sin guiones.
String taxIdReceiptPdfFileName(TaxIdReceipt receipt) =>
    'comprobante-rif-${taxIdReceiptPrintedTaxId(receipt)}.pdf';

/// El RIF como lo imprime la web: solo letras y numeros (`V267991886`). Es
/// como lo manda `profile/me`; la credencial de pantalla usa el mismo formato.
String taxIdReceiptPrintedTaxId(TaxIdReceipt receipt) =>
    receipt.taxId.replaceAll(RegExp('[^A-Za-z0-9]'), '');

/// La condicion que imprime el comprobante: la condicion IVA, o el tipo de
/// contribuyente si no tiene. Asi lo hace la web: "Contribuyente No Especial
/// del IVA" en una empresa con IVA, "CONTRIBUYENTE NO ESPECIAL" en una
/// persona sin obligaciones de IVA. El "ordinario" del padron ya llega
/// cambiado por "no especial" desde el mapeo.
String? taxIdReceiptCondition(TaxIdReceipt receipt) =>
    receipt.vatClass ?? receipt.contributorType;

/// Enlace de verificacion que lleva el QR, el mismo del comprobante de la
/// web.
///
/// `null` si falta el numero de comprobante o la firma: la verificacion
/// recalcula la firma y rechaza el comprobante sin ella, y un QR que no se
/// puede verificar es peor que ninguno.
String? taxIdReceiptVerificationUrl(TaxIdReceipt receipt) {
  final number = receipt.receiptNumber;
  final signature = receipt.authorizedSignature;
  if (number == null || signature == null) return null;
  return Uri.https('dgpatrimonios.seniat.gob.ve', '/comprobanterif', {
    'certRif': number,
    'firma': signature,
  }).toString();
}

/// La unidad de adscripcion como la imprime la web: la unidad y, si la
/// hay, su sede tras una barra (`GERENCIA ... / SEDE ...`).
String? taxIdReceiptAdscription(TaxIdReceipt receipt) {
  final office = receipt.regionalOffice;
  final headquarters = receipt.regionalHeadquarters;
  if (office == null) return headquarters;
  return headquarters == null ? office : '$office / $headquarters';
}

/// Los datos de la grilla bajo el bloque del RIF, en el orden de la web.
/// Las firmas personales van aparte, a todo el ancho.
///
/// El que no llega no aparece, ni su etiqueta: el PDF no dice "No
/// disponible", a diferencia de la pantalla.
List<({String label, String value})> taxIdReceiptPdfFields(
  TaxIdReceipt receipt,
) => [
  if (receipt.registeredAt case final value?)
    (label: 'Fecha de inscripción', value: value),
  if (receipt.lastUpdatedAt case final value?)
    (label: 'Última actualización', value: value),
  if (taxIdReceiptAdscription(receipt) case final value?)
    (label: 'Unidad de adscripción', value: value),
  if (receipt.contributorType case final value?)
    (label: 'Tipo de Contribuyente', value: value),
  if (receipt.exporterRegistrationNumber case final value?)
    (label: 'Número registro nacional de exportadores', value: value),
];

/// El nombre que imprime el comprobante: en mayusculas, como la web.
String taxIdReceiptPrintedName(TaxIdReceipt receipt) =>
    receipt.printedHolderName ?? receipt.holderName.toUpperCase();

/// El PDF del comprobante, con el formato del que descarga la web.
///
/// Es una hoja carta armada con los widgets de `pdf`, no la captura del
/// documento de pantalla: la web tiene su propio formato y el PDF tiene que
/// salir igual desde los dos lados. Las medidas salen del PDF de la web. A
/// diferencia de aquel, que es una foto de la pagina, este lleva texto: se
/// puede seleccionar y buscar, y el QR sale nitido.
///
/// [bundle] es de donde se leen la tipografia y los logos.
Future<Uint8List> buildTaxIdReceiptPdf(
  TaxIdReceipt receipt, {
  AssetBundle? bundle,
}) async {
  final assets = await _Assets.load(bundle ?? rootBundle);
  final document =
      pw.Document(
        title: 'Comprobante de RIF ${receipt.taxId}',
        author: 'SENIAT',
        creator: 'SeniatApp',
      )..addPage(
        pw.Page(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(_pageMargin),
          // En una columna la tarjeta toma el alto de su contenido y no el de
          // la hoja, como en la web.
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [_Sheet(receipt: receipt, assets: assets)],
          ),
        ),
      );
  return document.save();
}

// Medidas en puntos, tomadas del PDF de la web.
const _pageMargin = 36.0;
const _sheetPadding = 24.0;
const _hairline = 0.75;
const _radius = 6.75;
const _columnGap = 24.0;
const _sectionGap = 24.0;
const _qrBox = 108.0;
// Sangria del `<ul>` de las firmas personales: 18 px.
const _listIndent = 13.5;
const _qrQuietZone = 4.8;
const _imageInset = 4.8;
const _seniatLogoWidth = 253.8;
const _ministryLogoWidth = 84.4;

/// Frase que sigue a la condicion IVA: la retencion es del 75 % si el
/// contribuyente tiene la obligacion `35` vigente y del 100 % si no, igual
/// que en la web.
String taxIdReceiptRetention(TaxIdReceipt receipt) {
  final percent = receipt.vatWithholdingObligation ? 75 : 100;
  return 'La condición de este contribuyente requiere la retención del '
      '$percent\u00a0% del impuesto causado.';
}

/// Nota de validez bajo la firma, en el PDF y en la pantalla.
const taxIdReceiptValidity =
    'La validez de este comprobante debe verificarse a través de '
    'www.seniat.gob.ve, Sistemas en Línea, mediante la opción "Consulta '
    'Comprobante Digital RIF". No requiere sello húmedo.';

PdfColor _pdf(Color color) => PdfColor.fromInt(color.toARGB32());

final PdfColor _ink = _pdf(AppColors.receiptInk);
final PdfColor _muted = _pdf(AppColors.receiptMuted);
final PdfColor _faint = _pdf(AppColors.receiptFaint);
final PdfColor _heading = _pdf(AppColors.receiptHeading);
final PdfColor _taxIdColor = _pdf(AppColors.receiptTaxId);
final PdfColor _accent = _pdf(AppColors.receiptAccent);
final PdfColor _panel = _pdf(AppColors.receiptPanel);
final PdfColor _panelBorder = _pdf(AppColors.receiptPanelBorder);
final PdfColor _rule = _pdf(AppColors.receiptRule);

/// Tipografia y logos. Se cargan antes de armar la hoja: los widgets de
/// `pdf` no esperan.
class _Assets {
  const _Assets({
    required this.taxId,
    required this.regular,
    required this.medium,
    required this.semiBold,
    required this.bold,
    required this.extraBold,
    required this.seniatLogo,
    required this.ministryLogo,
  });

  final pw.Font taxId;
  final pw.Font regular;
  final pw.Font medium;
  final pw.Font semiBold;
  final pw.Font bold;
  final pw.Font extraBold;
  final pw.ImageProvider seniatLogo;
  final pw.ImageProvider ministryLogo;

  static const _fonts = 'assets/fonts/Georama/static';

  static Future<_Assets> load(AssetBundle bundle) async {
    Future<pw.Font> font(String weight) async =>
        pw.Font.ttf(await bundle.load('$_fonts/Georama-$weight.ttf'));
    Future<pw.ImageProvider> image(String name) async => pw.MemoryImage(
      (await bundle.load('assets/logos/$name')).buffer.asUint8List(),
    );

    return _Assets(
      // El RIF va en Black: el ancho del de la web coincide con este peso.
      taxId: await font('Black'),
      regular: await font('Regular'),
      medium: await font('Medium'),
      semiBold: await font('SemiBold'),
      bold: await font('Bold'),
      extraBold: await font('ExtraBold'),
      seniatLogo: await image('logo-seniat-extended-positive.png'),
      ministryLogo: await image('logo-ministerio-economia-finanzas.png'),
    );
  }
}

/// La hoja: la tarjeta con borde, de arriba hacia abajo.
class _Sheet extends pw.StatelessWidget {
  _Sheet({required this.receipt, required this.assets});

  final TaxIdReceipt receipt;
  final _Assets assets;

  pw.TextStyle _style(
    pw.Font font,
    double size,
    PdfColor color, {
    double lineHeight = 0,
    double letterSpacing = 0,
  }) => pw.TextStyle(
    font: font,
    fontSize: size,
    color: color,
    letterSpacing: letterSpacing,
    // `lineSpacing` es lo que se suma entre renglones; la altura natural de
    // Georama es 1,194 veces el tamano.
    lineSpacing: lineHeight == 0 ? 0 : lineHeight - size * 1.194,
  );

  @override
  pw.Widget build(pw.Context context) {
    final fields = taxIdReceiptPdfFields(receipt);
    final signatures = receipt.personalSignatures?.names ?? const <String>[];
    final address = receipt.printedAddress;

    return pw.Container(
      // El borde de `pdf` no corre el contenido: se suma al relleno.
      padding: const pw.EdgeInsets.all(_sheetPadding + _hairline),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _rule, width: _hairline),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(_radius)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _header(),
          pw.SizedBox(height: 26.45),
          _registry(),
          if (fields.isNotEmpty || signatures.isNotEmpty) ...[
            pw.SizedBox(height: 26),
            _fields(fields, signatures),
          ],
          if (address != null) ...[
            _divider(after: 13.6),
            _label('Domicilio fiscal'),
            pw.SizedBox(height: 5.9),
            // En la web el domicilio va en peso normal; la grilla, en medio.
            pw.Text(
              address,
              style: _style(assets.regular, 10.5, _ink, lineHeight: 13.2),
            ),
          ],
          _divider(after: 17.3),
          _authenticity(),
          _divider(after: 19.6),
          _footer(),
        ],
      ),
    );
  }

  pw.TextStyle get _value =>
      _style(assets.medium, 10.5, _ink, lineHeight: 13.2);

  pw.Widget _label(String text) =>
      pw.Text(text, style: _style(assets.semiBold, 8.25, _muted));

  pw.Widget _divider({required double after}) => pw.Padding(
    padding: pw.EdgeInsets.only(top: _sectionGap + 0.3, bottom: after),
    child: pw.Container(height: _hairline, color: _rule),
  );

  pw.Widget _header() {
    final small = _style(assets.regular, 8.25, _muted);
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Image(assets.seniatLogo, width: _seniatLogoWidth),
        pw.Spacer(),
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 0.35),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'COMPROBANTE DE RIF',
                style: _style(assets.extraBold, 8.25, _heading),
              ),
              if (receipt.issuedAt case final issuedAt?) ...[
                pw.SizedBox(height: 1.35),
                pw.Text('Fecha de emisión: $issuedAt', style: small),
              ],
              if (receipt.receiptNumber case final number?) ...[
                pw.SizedBox(height: 3.75),
                pw.Text('Nro.: $number', style: small),
              ],
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _registry() => pw.Container(
    padding: const pw.EdgeInsets.fromLTRB(12, 19.7, 12, 18.7),
    decoration: pw.BoxDecoration(
      color: _panel,
      border: pw.Border.all(color: _panelBorder, width: 1.5),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(_radius)),
    ),
    child: pw.Column(
      children: [
        // En la web es `text-transform: uppercase` con 1 px de espaciado.
        pw.Text(
          'REGISTRO DE INFORMACIÓN FISCAL',
          style: _style(assets.regular, 8.25, _accent, letterSpacing: 0.75),
        ),
        pw.SizedBox(height: 2.15),
        pw.Text(
          taxIdReceiptPrintedTaxId(receipt),
          style: pw.TextStyle(
            font: assets.taxId,
            fontSize: 24,
            color: _taxIdColor,
          ),
        ),
        pw.SizedBox(height: 6.4),
        pw.Text(
          taxIdReceiptPrintedName(receipt),
          textAlign: pw.TextAlign.center,
          style: _style(assets.semiBold, 10.5, _muted),
        ),
      ],
    ),
  );

  /// Dos columnas, como en la web: la unidad de adscripcion y el tipo de
  /// contribuyente comparten la segunda fila, el numero de exportador cae
  /// en la tercera, y las firmas personales van al final a todo el ancho.
  pw.Widget _fields(
    List<({String label, String value})> fields,
    List<String> signatures,
  ) {
    const full = 540 - 2 * _hairline - 2 * _sheetPadding;
    const width = (full - _columnGap) / 2;
    return pw.Wrap(
      spacing: _columnGap,
      runSpacing: 13.5,
      children: [
        for (final field in fields)
          pw.SizedBox(
            width: width,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _label(field.label),
                pw.SizedBox(height: 0.9),
                pw.Text(field.value, style: _value),
              ],
            ),
          ),
        if (signatures.isNotEmpty)
          pw.SizedBox(
            width: full,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _label('Firmas personales: ${signatures.length}'),
                pw.SizedBox(height: 0.9),
                // Lista con vinetas, como el `<ul>` de la web.
                for (final name in signatures)
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.SizedBox(
                        width: _listIndent,
                        child: pw.Padding(
                          padding: const pw.EdgeInsets.only(left: 4.5),
                          child: pw.Text('•', style: _value),
                        ),
                      ),
                      pw.Expanded(child: pw.Text(name, style: _value)),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// QR, firma autorizada, condicion y nota de validez.
  pw.Widget _authenticity() {
    final url = taxIdReceiptVerificationUrl(receipt);
    final signature = receipt.authorizedSignature;
    final condition = taxIdReceiptCondition(receipt);
    final paragraph = _style(assets.regular, 8.25, _muted, lineHeight: 13.2);

    final text = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (signature != null) ...[
          pw.Text(signature, style: _style(assets.extraBold, 10.5, _ink)),
          pw.SizedBox(height: 3),
          _label('Firma autorizada'),
          pw.SizedBox(height: 10.3),
        ],
        if (condition != null) ...[
          pw.RichText(
            text: pw.TextSpan(
              style: paragraph,
              children: [
                pw.TextSpan(
                  text: 'Condición: $condition.',
                  style: _style(
                    assets.bold,
                    8.25,
                    _heading,
                    lineHeight: 13.2,
                  ),
                ),
                pw.TextSpan(text: ' ${taxIdReceiptRetention(receipt)}'),
              ],
            ),
          ),
          pw.SizedBox(height: 9.15),
        ],
        pw.Text(taxIdReceiptValidity, style: paragraph),
      ],
    );

    return pw.Padding(
      padding: pw.EdgeInsets.zero,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (url != null) ...[
            pw.Container(
              width: _qrBox,
              height: _qrBox,
              padding: const pw.EdgeInsets.all(_qrQuietZone),
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(
                  errorCorrectLevel: pw.BarcodeQRCorrectionLevel.medium,
                ),
                data: url,
                drawText: false,
              ),
            ),
            pw.SizedBox(width: 18),
          ],
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(top: 1.35),
              child: text,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _footer() => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Padding(
        padding: const pw.EdgeInsets.only(left: _imageInset),
        child: pw.Image(assets.ministryLogo, width: _ministryLogoWidth),
      ),
      pw.Spacer(),
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 5.6),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Servicio Nacional Integrado de Administración Aduanera y '
              'Tributaria',
              style: _style(assets.regular, 8.25, _muted),
            ),
            pw.SizedBox(height: 0.25),
            pw.Text(
              'RIF Digital v2.0',
              style: _style(assets.regular, 8.25, _faint),
            ),
          ],
        ),
      ),
    ],
  );
}
