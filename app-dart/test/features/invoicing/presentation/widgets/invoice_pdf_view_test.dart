import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';

import '../../../../support/fixtures.dart';
import '../../../../support/invoice_pdf_fake.dart';

FiscalDocument _invoice() => FiscalDocumentDto.fromJson(
  fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
).toEntity();

Future<void> _pump(
  WidgetTester tester, {
  required InvoicePdfRenderer renderer,
  FiscalDocument? document,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [invoicePdfRendererProvider.overrideWithValue(renderer)],
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: InvoicePdfView(document: document ?? _invoice()),
        ),
      ),
    ),
  ),
);

/// Decodifica las paginas antes de tocarlas.
///
/// `Image.memory` no mide nada hasta decodificar el PNG, y esa decodificacion
/// corre fuera del reloj falso de `testWidgets`. Sin esto la pagina mide 0 de
/// alto y el toque no le da: la prueba pasaba solo si una anterior del mismo
/// archivo habia dejado la imagen en la cache a tiempo, y fallaba en el CI
/// (verify-test, pipeline #31770) y al correrla sola.
Future<void> _decodePages(WidgetTester tester) async {
  final context = tester.element(find.byType(InvoicePdfView));
  await tester.runAsync(
    () => precacheImage(MemoryImage(fakeInvoicePdfPage), context),
  );
  await tester.pump();
}

void main() {
  testWidgets('shows a placeholder while the PDF renders, then its pages', (
    tester,
  ) async {
    final pages = Completer<List<Uint8List>>();
    await _pump(tester, renderer: (_) => pages.future);

    expect(find.byKey(const Key('invoice_pdf_loading')), findsOneWidget);

    pages.complete([fakeInvoicePdfPage, fakeInvoicePdfPage]);
    await tester.pump();

    expect(find.byKey(const Key('invoice_pdf_loading')), findsNothing);
    expect(find.byKey(const Key('invoice_pdf_page_0')), findsOneWidget);
    expect(find.byKey(const Key('invoice_pdf_page_1')), findsOneWidget);
    expect(find.text('Toca el documento para ampliarlo.'), findsOneWidget);
  });

  testWidgets('renders the same document it receives', (tester) async {
    final rendered = <FiscalDocument>[];
    final invoice = _invoice();
    await _pump(
      tester,
      document: invoice,
      renderer: (document) async {
        rendered.add(document);
        return [fakeInvoicePdfPage];
      },
    );
    await tester.pump();

    expect(rendered, [invoice]);
  });

  testWidgets('a failure offers Reintentar, which renders again', (
    tester,
  ) async {
    var calls = 0;
    await _pump(
      tester,
      renderer: (_) async {
        calls++;
        if (calls == 1) throw StateError('sin visor');
        return [fakeInvoicePdfPage];
      },
    );
    await tester.pump();

    expect(find.byKey(const Key('invoice_pdf_error')), findsOneWidget);
    expect(find.text('No pudimos mostrar el documento'), findsOneWidget);

    await tester.tap(find.byKey(const Key('invoice_pdf_retry')));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.byKey(const Key('invoice_pdf_page_0')), findsOneWidget);
  });

  testWidgets('tapping a page opens it full screen and Cerrar closes it', (
    tester,
  ) async {
    await _pump(tester, renderer: (_) async => [fakeInvoicePdfPage]);
    await tester.pump();
    await _decodePages(tester);
    final page = find.byKey(const Key('invoice_pdf_page_0'));
    expect(tester.getSize(page).height, greaterThan(0));

    await tester.tap(page);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invoice_pdf_zoom')), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byKey(const Key('invoice_pdf_zoom_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invoice_pdf_zoom')), findsNothing);
  });
}
