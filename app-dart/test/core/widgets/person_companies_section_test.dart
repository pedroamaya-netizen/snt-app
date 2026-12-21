import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/person_companies_section.dart';
import 'package:seniat/core/widgets/status_tag.dart';

import '../../support/load_app_fonts.dart';

const _acme = PersonCompany(
  rif: 'J313371661',
  legalName: 'INVERSIONES ACME, C.A.',
  role: 'REPRESENTANTE LEGAL',
  activated: true,
);

const _beta = PersonCompany(
  rif: 'J000000019',
  legalName: 'SERVICIOS BETA, S.A.',
  role: 'SOCIO',
  activated: false,
);

const _designNotice =
    'Las encontramos en el SAREN con tu cédula. Al terminar, las ves en '
    'Mis empresas con tu rol.';

Future<void> _pump(
  WidgetTester tester,
  PersonCompanies companies, {
  bool withNotice = false,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: PersonCompaniesSection(
            companies: companies,
            withNotice: withNotice,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Texto plano de los `RichText` de la pantalla, para las marcas en negrita.
Iterable<String> _richTexts(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText))
    .map((w) => w.text.toPlainText());

void main() {
  setUpAll(loadAppFonts);

  testWidgets('shows Vinculada and Sin activar', (tester) async {
    await _pump(tester, const PersonCompanies([_acme, _beta]));

    expect(find.text('Tus empresas'), findsOneWidget);
    expect(find.text('INVERSIONES ACME, C.A.'), findsOneWidget);
    expect(find.text('RIF J313371661, Representante legal'), findsOneWidget);
    expect(find.text('SERVICIOS BETA, S.A.'), findsOneWidget);
    expect(find.text('RIF J000000019, Socio'), findsOneWidget);
    final tags = tester.widgetList<StatusTag>(find.byType(StatusTag)).toList();
    expect(tags.map((t) => t.label), ['Vinculada', 'Sin activar']);
    expect(tags.map((t) => t.tone), [StatusTone.success, StatusTone.neutral]);
    expect(_richTexts(tester).where((t) => t.contains('SAREN')), isEmpty);
  });

  testWidgets('notice adds how to activate when one is not activated', (
    tester,
  ) async {
    await _pump(
      tester,
      const PersonCompanies([_acme, _beta]),
      withNotice: true,
    );

    expect(
      _richTexts(tester),
      contains(
        '$_designNotice Las que dicen Sin activar las activas desde Mis '
        'empresas.',
      ),
    );
  });

  testWidgets('notice keeps design text when all are activated', (
    tester,
  ) async {
    await _pump(tester, const PersonCompanies([_acme]), withNotice: true);

    expect(_richTexts(tester), contains(_designNotice));
  });

  testWidgets('empty companies paint nothing', (tester) async {
    await _pump(
      tester,
      const PersonCompanies(<PersonCompany>[]),
      withNotice: true,
    );

    expect(find.text('Tus empresas'), findsNothing);
    expect(_richTexts(tester).where((t) => t.contains('SAREN')), isEmpty);
  });

  testWidgets('survives text scale 1.6 at 320 px', (tester) async {
    await _pump(
      tester,
      const PersonCompanies([
        PersonCompany(
          rif: 'J313371661',
          legalName:
              'INVERSIONES Y DISTRIBUCIONES COMERCIALES DEL CENTRO '
              'OCCIDENTE, C.A.',
          role: 'AUTORIZADO USO INTERNET',
          activated: false,
        ),
        _acme,
      ]),
      withNotice: true,
      size: const Size(320, 640),
      textScale: 1.6,
    );
    expect(tester.takeException(), isNull);
  });
}
