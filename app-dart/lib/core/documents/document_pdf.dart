import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/theme/app_colors.dart';

part 'document_pdf.g.dart';

/// Lo que lleva el PDF de una pagina que descargan las pantallas v3: el
/// `DocPdf` de `acciones.tsx`.
///
/// No es el comprobante del RIF, que tiene su propio formato
/// (`buildTaxIdReceiptPdf`) y no cambia.
@immutable
class DocumentPdf {
  /// Crea el documento.
  const DocumentPdf({
    required this.title,
    required this.fileName,
    required this.rows,
    this.subtitle,
    this.rif,
    this.note,
    this.qrData,
  });

  /// Titulo ("Constancia de cumplimiento").
  final String title;

  /// Nombre del archivo, sin la extension.
  final String fileName;

  /// Datos en dos columnas: etiqueta y valor.
  final List<(String, String)> rows;

  /// Linea gris bajo el titulo.
  final String? subtitle;

  /// RIF del titular; va bajo el titulo como `RIF …`.
  final String? rif;

  /// Reemplaza "Documento generado desde SeniatApp." en el pie.
  final String? note;

  /// Enlace de verificacion. Con valor, la hoja lleva su QR.
  final String? qrData;

  @override
  bool operator ==(Object other) =>
      other is DocumentPdf &&
      other.title == title &&
      other.fileName == fileName &&
      listEquals(other.rows, rows) &&
      other.subtitle == subtitle &&
      other.rif == rif &&
      other.note == note &&
      other.qrData == qrData;

  @override
  int get hashCode => Object.hash(
    title,
    fileName,
    Object.hashAll(rows),
    subtitle,
    rif,
    note,
    qrData,
  );
}

/// Arma los bytes de un [DocumentPdf]. Existe para que los tests de pantalla
/// no dibujen un PDF real.
typedef DocumentPdfBuilder = Future<Uint8List> Function(DocumentPdf doc);

/// El armador que usan "Descargar" y "Exportar".
@Riverpod(keepAlive: true)
DocumentPdfBuilder documentPdfBuilder(Ref ref) => buildDocumentPdf;

/// Pie del documento: [DocumentPdf.note] o el texto de siempre, y la fecha.
String documentPdfFooter(DocumentPdf doc, DateTime issuedAt) {
  final day = issuedAt.day.toString().padLeft(2, '0');
  final month = issuedAt.month.toString().padLeft(2, '0');
  final text = doc.note ?? 'Documento generado desde SeniatApp.';
  return '$text Emitido el $day/$month/${issuedAt.year}.';
}

/// Los bytes del PDF de [doc], emitido hoy si no se dice otra fecha.
Future<Uint8List> buildDocumentPdf(
  DocumentPdf doc, {
  DateTime? issuedAt,
  AssetBundle? bundle,
}) async {
  final document = await documentPdfDocument(
    doc,
    issuedAt: issuedAt ?? DateTime.now(),
    bundle: bundle,
  );
  return document.save();
}

/// El documento armado, antes de guardarlo.
///
/// Una hoja carta con las medidas de `descargarPdf`: logo de 150 de ancho,
/// linea azul a 118, titulo de 20, filas con el valor a 190 del margen y el
/// pie abajo. Separado de [buildDocumentPdf] para poder contar sus paginas.
Future<pw.Document> documentPdfDocument(
  DocumentPdf doc, {
  required DateTime issuedAt,
  AssetBundle? bundle,
}) async {
  final assets = bundle ?? rootBundle;
  Future<pw.Font> font(String weight) async => pw.Font.ttf(
    await assets.load('assets/fonts/Georama/static/Georama-$weight.ttf'),
  );
  final regular = await font('Regular');
  final bold = await font('Bold');
  final logo = pw.MemoryImage(
    (await assets.load(
      'assets/logos/logo-seniat-positive.png',
    )).buffer.asUint8List(),
  );

  final brand = _pdf(AppColors.brand900);
  final muted = _pdf(AppColors.neutral500);
  final ink = _pdf(AppColors.neutral900);
  final line = _pdf(AppColors.neutral200);
  final faint = _pdf(AppColors.neutral400);

  pw.TextStyle style(pw.Font font, double size, PdfColor color) =>
      pw.TextStyle(font: font, fontSize: size, color: color);

  return pw.Document(title: doc.title, author: 'SENIAT', creator: 'SeniatApp')
    ..addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.fromLTRB(_margin, 44, _margin, 40),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            // La linea va a 118 del borde: 44 del margen y 74 del logo.
            pw.SizedBox(
              height: 74,
              child: pw.Align(
                alignment: pw.Alignment.topLeft,
                child: pw.Image(logo, width: 150),
              ),
            ),
            pw.Divider(color: brand, thickness: 1.5, height: 1.5),
            pw.SizedBox(height: 22),
            pw.Text(doc.title, style: style(bold, 20, brand)),
            pw.SizedBox(height: 8),
            if (doc.subtitle case final subtitle?)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(subtitle, style: style(regular, 11, muted)),
              ),
            if (doc.rif case final rif?)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text('RIF $rif', style: style(regular, 11, muted)),
              ),
            pw.SizedBox(height: 14),
            for (final (label, value) in doc.rows)
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 6),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: line, width: 0.5),
                  ),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(
                      width: 190,
                      child: pw.Text(label, style: style(regular, 11, muted)),
                    ),
                    pw.Expanded(
                      child: pw.Text(value, style: style(bold, 11, ink)),
                    ),
                  ],
                ),
              ),
            if (doc.qrData case final data?)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 24),
                child: pw.Center(
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: data,
                    width: 110,
                    height: 110,
                    color: brand,
                  ),
                ),
              ),
            pw.Spacer(),
            pw.Text(
              documentPdfFooter(doc, issuedAt),
              style: style(regular, 9, faint),
            ),
          ],
        ),
      ),
    );
}

/// Margen lateral de la hoja, en puntos.
const double _margin = 56;

PdfColor _pdf(Color color) => PdfColor.fromInt(color.toARGB32());
