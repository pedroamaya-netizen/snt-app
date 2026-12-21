import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/features/home/presentation/screens/services_screen.dart';

import '../../../support/load_app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<List<ServicesDestination>> pump(
    WidgetTester tester, {
    double textScale = 1,
    double width = 390,
  }) async {
    tester.view
      ..physicalSize = Size(width, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <ServicesDestination>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: Scaffold(
          body: ServicesScreen(actions: const [], onDestination: opened.add),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('trae las secciones del diseño, sin fiscalizacion', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Servicios'), findsOneWidget);
    // Sin bajada desde el diseno del 12/11.
    expect(find.text('Todo lo que puede hacer en la app.'), findsNothing);
    for (final title in [
      'Mi RIF y pagos',
      'Documentos',
    ]) {
      expect(find.text(title), findsWidgets, reason: title);
    }
    expect(find.textContaining('iscaliza'), findsNothing);
    expect(find.text('Facturas'), findsNothing);
    expect(find.text('Declarar'), findsNothing);
    expect(find.text('Estado de cuenta'), findsOneWidget);
    expect(find.text('Mis pagos'), findsNothing);
    expect(find.text('Declaraciones'), findsNothing);
  });

  testWidgets('Documentos: solo la Cartelera fiscal, sin Mi expediente', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Cartelera fiscal'), findsOneWidget);
    expect(find.text('Por pagar y pagadas'), findsOneWidget);
    // «Mi expediente» es de la empresa (diseño del 21/11).
    expect(find.text('Mi expediente'), findsNothing);
    expect(find.textContaining('allet'), findsNothing);
  });

  testWidgets('sin Ayuda y comunicación: el asesor apagado y las consultas '
      'borradas', (tester) async {
    await pump(tester);

    expect(ServicesScreen.helpSectionEnabled, isFalse);
    for (final gone in [
      'Ayuda y comunicación',
      'Consultas públicas',
      'Asesor tributario',
      'Notificaciones',
    ]) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
  });

  testWidgets('cada fila lleva a su destino', (tester) async {
    final opened = await pump(tester);

    for (final row in [
      'Datos y comprobante del RIF',
      'Transacciones y compromisos',
      'Por pagar y pagadas',
    ]) {
      await tester.ensureVisible(find.text(row));
      await tester.tap(find.text(row));
    }

    expect(opened, [
      ServicesDestination.taxId,
      ServicesDestination.accountStatement,
      ServicesDestination.portfolio,
    ]);
    // Sin Declaraciones como consulta (diseño del 21/11).
    expect(find.text('Declaraciones'), findsNothing);
  });

  testWidgets('entra en 320 px con la letra al 160 %', (tester) async {
    await pump(tester, textScale: 1.6, width: 320);
  });

  Future<List<ServicesDestination>> pumpInvoicing(
    WidgetTester tester, {
    required bool enabled,
    bool showWithholdings = false,
  }) async {
    final opened = <ServicesDestination>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ServicesScreen(
          actions: const [],
          onDestination: opened.add,
          invoicingEnabled: enabled,
          showWithholdings: showWithholdings,
        ),
      ),
    );
    return opened;
  }

  testWidgets('con FACTURACION: Documentos y facturas con Facturas y '
      'Verificar una factura deshabilitada', (tester) async {
    final opened = await pumpInvoicing(tester, enabled: true);

    expect(find.text('Documentos y facturas'), findsOneWidget);
    expect(find.text('Documentos'), findsNothing);
    // La Cartelera sigue; «Mi expediente» es de la empresa (diseño del
    // 21/11).
    expect(find.text('Cartelera fiscal'), findsOneWidget);
    expect(find.text('Mi expediente'), findsNothing);
    expect(find.text('Emitidas, recibidas y borradores'), findsOneWidget);
    expect(find.text('Escanea su código QR'), findsOneWidget);

    final verify = tester.widget<ListRow>(
      find.byKey(const Key('services_row_Verificar una factura')),
    );
    expect(verify.onTap, isNull);

    await tester.ensureVisible(find.text('Emitidas, recibidas y borradores'));
    await tester.tap(find.text('Emitidas, recibidas y borradores'));
    expect(opened, [ServicesDestination.invoicing]);
  });

  testWidgets('sin FACTURACION: Documentos sin filas de facturas', (
    tester,
  ) async {
    await pumpInvoicing(tester, enabled: false);

    expect(find.text('Documentos'), findsOneWidget);
    expect(find.text('Documentos y facturas'), findsNothing);
    expect(find.text('Facturas'), findsNothing);
    expect(find.text('Verificar una factura'), findsNothing);
    expect(find.text('Emitidas, recibidas y borradores'), findsNothing);
    expect(find.text('Facturación electrónica'), findsNothing);
    expect(find.text('Libros de compra y venta'), findsNothing);
  });

  testWidgets('con FACTURACION: Facturación electrónica trae Despachos, '
      'Libros y Catálogo, y cada fila abre su destino', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = await pumpInvoicing(tester, enabled: true);
    await tester.pumpAndSettle();

    expect(find.text('Facturación electrónica'), findsOneWidget);
    for (final title in [
      'Órdenes y guías de despacho',
      'Libros de compra y venta',
      'Mi catálogo',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
    }
    expect(opened, [
      ServicesDestination.dispatches,
      ServicesDestination.books,
      ServicesDestination.catalog,
    ]);
    // Sin agente de retención no hay fila de retenciones.
    expect(find.text('Comprobantes de retención'), findsNothing);
  });

  testWidgets('el agente de retención ve Comprobantes de retención', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = await pumpInvoicing(
      tester,
      enabled: true,
      showWithholdings: true,
    );
    await tester.pumpAndSettle();

    expect(find.text('Comprobantes de retención'), findsOneWidget);
    await tester.ensureVisible(find.text('Comprobantes de retención'));
    await tester.tap(find.text('Comprobantes de retención'));
    expect(opened, [ServicesDestination.withholdings]);
  });
}
