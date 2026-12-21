import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_card.dart';

import '../../../support/load_app_fonts.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 640) * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, 640),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: card,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('muestra razon social, RIF y etiqueta', (tester) async {
    await _pump(
      tester,
      const CompanyCard(
        rif: 'J-00000001-1',
        legalName: 'Comercializadora Horizonte, C.A.',
        tag: 'Modo limitado',
      ),
    );

    expect(find.text('Comercializadora Horizonte, C.A.'), findsOneWidget);
    expect(find.text('RIF J000000011'), findsOneWidget);
    expect(find.text('Modo limitado'), findsOneWidget);
  });

  testWidgets('sin legalName dice Empresa con RIF', (tester) async {
    await _pump(tester, const CompanyCard(rif: 'J-50073378-0'));

    expect(find.text('Empresa con RIF'), findsOneWidget);
    expect(find.text('RIF J500733780'), findsOneWidget);
  });

  testWidgets('company_card_long_name', (tester) async {
    await _pump(
      tester,
      CompanyCard(
        rif: 'J-50073378-0',
        legalName: 'A' * 80,
        tag: 'Modo limitado',
      ),
      width: 320,
      textScale: 1.6,
    );

    expect(tester.takeException(), isNull);
    final rif = tester.widget<Text>(find.textContaining('J500733780'));
    expect(rif.softWrap, isFalse);
  });
}
