import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';

/// Una pagina PNG de 1x1: el visor nativo no existe en un test.
final Uint8List fakeInvoicePdfPage = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
  'hKmMIQAAAABJRU5ErkJggg==',
);

/// Los documentos que se pidieron mostrar, en orden.
final List<FiscalDocument> renderedInvoicePdfs = [];

/// Reemplaza el render del PDF en pantalla por una pagina fija y anota cada
/// documento en [renderedInvoicePdfs].
Override fakeInvoicePdfRenderer() =>
    invoicePdfRendererProvider.overrideWithValue((document) async {
      renderedInvoicePdfs.add(document);
      return [fakeInvoicePdfPage];
    });
