import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dispatch_pdf.dart';
import 'package:seniat/features/invoicing/data/invoice_pdf.dart';

import '../../../support/logo_bytes.dart';
import '../../../support/tiny_png.dart';
import '../dispatch_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el PDF de la guia se arma en una hoja', () async {
    final bytes = await buildDispatchPdf(sampleDispatch());

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    final document = dispatchPdfDocumentWith(
      sampleDispatch(),
      await loadInvoicePdfAssets(),
    );
    await document.save();
    expect(document.document.pdfPageList.pages, hasLength(1));
  });

  test('con vehículo y conductor completos sigue en una hoja', () async {
    final dispatch = sampleDispatch(
      extra: const {
        'transporte': {
          'placa': 'AB123CD',
          'vehiculo': 'Camión NPR blanco',
          'marca': 'Chevrolet',
          'modelo': 'NPR',
          'numeroTransporte': 'TR-0045',
          'conductorCedula': 'V12345678',
          'conductorNombre': 'PEDRO PÉREZ',
          'licencia': '5.ª',
          'contacto': '0414-1234567',
        },
      },
    );
    final document = dispatchPdfDocumentWith(
      dispatch,
      await loadInvoicePdfAssets(),
    );
    await document.save();

    expect(document.document.pdfPageList.pages, hasLength(1));
  });

  test('un despacho sin motivo se arma igual', () async {
    final bytes = await buildDispatchPdf(
      sampleDispatch(extra: const {'motivo': null, 'motivoEtiqueta': null}),
    );

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('la orden de una factura tambien se arma', () async {
    final bytes = await buildDispatchPdf(sampleOrder());

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('lleva el logo del emisor como los demas documentos', () async {
    final without = await buildDispatchPdf(sampleDispatch());
    final withLogo = await buildDispatchPdf(
      sampleDispatch(),
      issuerLogo: kTinyPng,
    );

    expect(withLogo.length, greaterThan(without.length));
  });

  test('un logo que no se puede dibujar no tumba el PDF', () async {
    final bytes = await buildDispatchPdf(
      sampleDispatch(),
      issuerLogo: pngHeader(200, 50),
    );

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('la leyenda propia dice que no lleva precios ni IVA', () {
    expect(dispatchPdfNotice, contains('No lleva precios ni IVA'));
    expect(dispatchPdfPricesNotice, contains('referenciales, sin IVA'));
  });

  test('con precios, peso y totales sigue en una hoja y pesa mas', () async {
    final assets = await loadInvoicePdfAssets();
    final document = dispatchPdfDocumentWith(saleDispatch(), assets);
    await document.save();
    expect(document.document.pdfPageList.pages, hasLength(1));

    final plain = await buildDispatchPdf(sampleDispatch());
    final priced = await buildDispatchPdf(saleDispatch());
    expect(priced.length, greaterThan(plain.length));
  });

  test('el anulado lleva su marca con fecha y motivo', () async {
    final voided = saleDispatch(
      validity: 'ANULADA',
      extra: {
        'anuladaEn': '2026-12-13T09:00:00-04:00',
        'motivoAnulacion': 'Pedido cancelado',
      },
    );

    final issued = await buildDispatchPdf(saleDispatch());
    final bytes = await buildDispatchPdf(voided);

    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(bytes.length, greaterThan(issued.length));
  });
}
