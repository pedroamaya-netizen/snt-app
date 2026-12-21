import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/documents/document_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const doc = DocumentPdf(
    title: 'Constancia de cumplimiento',
    subtitle: 'Grupo 1',
    rif: 'J-12345678-9',
    fileName: 'constancia',
    rows: [('Estado', 'Vigente'), ('Fecha', '30/09/2026')],
  );

  test('el pie dice desde donde se genero y la fecha de emision', () {
    expect(
      documentPdfFooter(doc, DateTime(2026, 11, 4)),
      'Documento generado desde SeniatApp. Emitido el 04/11/2026.',
    );
  });

  test('una nota reemplaza el texto del pie, no la fecha', () {
    const withNote = DocumentPdf(
      title: 'Recibo',
      fileName: 'recibo',
      rows: [],
      note: 'Comprobante sin validez fiscal.',
    );
    expect(
      documentPdfFooter(withNote, DateTime(2026, 1, 9)),
      'Comprobante sin validez fiscal. Emitido el 09/01/2026.',
    );
  });

  test('el documento tiene una sola pagina', () async {
    final document = await documentPdfDocument(
      doc,
      issuedAt: DateTime(2026, 11, 4),
    );
    expect(document.document.pdfPageList.pages, hasLength(1));
  });

  test('con QR sigue en una sola pagina', () async {
    final document = await documentPdfDocument(
      const DocumentPdf(
        title: 'Certificado',
        fileName: 'certificado',
        rows: [('Número', 'CC-1')],
        qrData: 'https://example.com/verificar',
      ),
      issuedAt: DateTime(2026, 11, 4),
    );
    expect(document.document.pdfPageList.pages, hasLength(1));
  });

  test('los bytes son un pdf', () async {
    final bytes = await buildDocumentPdf(doc);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
