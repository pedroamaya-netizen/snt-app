import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/presentation/contingency_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/contingency_screen.dart';

import '../../../support/fiscal_documents.dart';
import '../contingency_test_support.dart';

void main() {
  late FakeContingencyRepository repository;
  late int newTaps;
  late List<String> opened;

  setUp(() {
    repository = FakeContingencyRepository();
    newTaps = 0;
    opened = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(400, 2000),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        contingencyRepositoryProvider.overrideWithValue(repository),
        invoicingAccountProvider.overrideWithValue(contingencyAccount),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: ContingencyScreen(
            onBack: () {},
            onNew: () => newTaps++,
            onDocument: opened.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('explica el proceso y, sin facturas, muestra el vacio', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('INVERSIONES ORINOCO DIGITAL, C.A.'), findsOneWidget);
    expect(find.text('RIF J000000022'), findsOneWidget);
    expect(
      find.text('Sin luz o sin sistema, sigues facturando'),
      findsOneWidget,
    );
    expect(find.text('Cómo funciona'), findsOneWidget);
    expect(find.text('Factura en tu talonario'), findsOneWidget);
    expect(find.text('Confirma con tu biometría'), findsOneWidget);
    expect(find.text('Aún no has registrado facturas'), findsOneWidget);
  });

  testWidgets('muestra 15 registradas y el resto con «Ver más»', (
    tester,
  ) async {
    repository.registeredResult = Success([
      for (var i = 0; i < 20; i++) fiscalDoc(id: 'c$i', number: '${500 + i}'),
    ]);
    await pump(tester, size: const Size(400, 6000));

    expect(find.byKey(const Key('contingency_row_c14')), findsOneWidget);
    expect(find.byKey(const Key('contingency_row_c15')), findsNothing);
    expect(find.text('Ver 5 más'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('contingency_more_button')),
    );
    await tester.tap(find.byKey(const Key('contingency_more_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('contingency_row_c19')), findsOneWidget);
    expect(find.byKey(const Key('contingency_more_button')), findsNothing);
  });

  testWidgets('lista las registradas y al tocar una la abre', (tester) async {
    repository.registeredResult = Success(registeredDocuments());
    await pump(tester);

    expect(find.text('Aún no has registrado facturas'), findsNothing);
    expect(find.text('Una factura'), findsOneWidget);
    expect(find.text('INVERSIONES LARA 2020, C.A.'), findsOneWidget);
    expect(find.text('Contingencia'), findsWidgets);

    await tester.tap(find.text('INVERSIONES LARA 2020, C.A.'));
    expect(opened, ['8688895e-2d5b-4595-bb99-b22b46bb50fb']);
  });

  testWidgets('«Registrar factura en papel» abre el registro', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Registrar factura en papel'));

    expect(newTaps, 1);
  });

  testWidgets('un fallo se muestra con «Reintentar»', (tester) async {
    repository.registeredResult = const Error(NetworkFailure());
    await pump(tester);

    expect(find.byKey(const Key('contingency_error')), findsOneWidget);

    repository.registeredResult = Success(registeredDocuments());
    await tester.tap(find.byKey(const Key('contingency_retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('contingency_error')), findsNothing);
    expect(find.text('INVERSIONES LARA 2020, C.A.'), findsOneWidget);
  });

  group('responsive', () {
    testWidgets('entra en 320px con tipografía al 160%', (tester) async {
      repository.registeredResult = Success(registeredDocuments());
      await pump(tester, size: const Size(320, 4000), textScale: 1.6);

      expect(tester.takeException(), isNull);
    });

    testWidgets('el vacío entra en 320px con tipografía al 160%', (
      tester,
    ) async {
      await pump(tester, size: const Size(320, 4000), textScale: 1.6);

      expect(tester.takeException(), isNull);
    });
  });
}
