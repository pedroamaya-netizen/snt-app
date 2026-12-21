import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/presentation/screens/company_home_view.dart';
import 'package:seniat/features/home/presentation/screens/personal_home_view.dart';

import '../../../support/load_app_fonts.dart';

/// Entradas a la facturacion desde los Inicios: la tarjeta «Facturación
/// electrónica» y el «Lector QR» del encabezado.
void main() {
  setUpAll(loadAppFonts);

  Future<List<HomeDestination>> pumpView(
    WidgetTester tester, {
    required bool company,
    required bool enabled,
    double width = 390,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = Size(width, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requested = <HomeDestination>[];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: Scaffold(
            body: company
                ? CompanyHomeView(
                    data: HomeDemoSource.company,
                    canManagePeople: true,
                    notices: const [],
                    onDestination: requested.add,
                    invoicingEnabled: enabled,
                  )
                : PersonalHomeView(
                    data: HomeDemoSource.personal,
                    notices: const [],
                    onDestination: requested.add,
                    invoicingEnabled: enabled,
                  ),
          ),
        ),
      ),
    );
    await tester.pump();
    return requested;
  }

  testWidgets('Inicio personal con FACTURACION: va en la cuadricula, junto '
      'a Mis empresas y del mismo tamaño', (tester) async {
    await pumpView(tester, company: false, enabled: true);

    expect(find.byKey(const Key('quick_access_featured')), findsNothing);
    final invoicing = find.ancestor(
      of: find.text('Facturación electrónica'),
      matching: find.byType(InkWell),
    );
    final companies = find.ancestor(
      of: find.text('Mis empresas'),
      matching: find.byType(InkWell),
    );
    final rif = find.ancestor(
      of: find.text('Mi RIF'),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(invoicing.first), tester.getSize(rif.first));
    // Segunda fila de la cuadricula: Mis empresas y Facturacion, lado a lado.
    expect(
      tester.getTopLeft(invoicing.first).dy,
      tester.getTopLeft(companies.first).dy,
    );
  });

  testWidgets('Inicio de la empresa con FACTURACION: sigue destacada abajo', (
    tester,
  ) async {
    await pumpView(tester, company: true, enabled: true);

    expect(find.byKey(const Key('quick_access_featured')), findsOneWidget);
  });

  for (final company in [false, true]) {
    final name = company ? 'Inicio de la empresa' : 'Inicio personal';

    testWidgets('$name con FACTURACION: la tarjeta pide la facturacion', (
      tester,
    ) async {
      final requested = await pumpView(tester, company: company, enabled: true);

      expect(find.text('Facturación electrónica'), findsOneWidget);
      expect(find.text('Emite y recibe facturas'), findsOneWidget);
      // Ocupa el lugar de la «Próximamente».
      expect(
        find.byKey(const Key('quick_access_coming_soon')),
        findsNothing,
      );
      await tester.ensureVisible(find.text('Emite y recibe facturas'));
      await tester.tap(find.text('Emite y recibe facturas'));
      expect(requested, [HomeDestination.invoicing]);
    });

    testWidgets('$name sin FACTURACION: solo «Próximamente», sin lector', (
      tester,
    ) async {
      await pumpView(tester, company: company, enabled: false);

      // La tarjeta deshabilitada de dev (KIT-08), no la que abre.
      expect(
        find.byKey(const Key('quick_access_coming_soon')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('quick_access_featured')), findsNothing);
      expect(find.text('Emite y recibe facturas'), findsNothing);
      expect(find.byKey(const Key('home_qr_reader_button')), findsNothing);
    });

    testWidgets('$name: la tarjeta entra en 320 px con la letra al 160 %', (
      tester,
    ) async {
      await pumpView(
        tester,
        company: company,
        enabled: true,
        width: 320,
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Facturación electrónica'), findsOneWidget);
    });

    testWidgets('$name con FACTURACION: el Lector QR va antes de la campana '
        'y abre el lector', (tester) async {
      final requested = await pumpView(tester, company: company, enabled: true);

      final qr = find.byKey(const Key('home_qr_reader_button'));
      final bell = find.byKey(const Key('home_notifications_button'));
      expect(qr, findsOneWidget);
      expect(
        tester.getTopLeft(qr).dx,
        lessThan(tester.getTopLeft(bell).dx),
      );
      expect(find.bySemanticsLabel('Lector QR'), findsOneWidget);

      await tester.tap(qr);
      expect(requested, [HomeDestination.invoicingQrReader]);
    });
  }
}
