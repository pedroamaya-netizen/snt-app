import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/catalog_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/catalog_screen.dart';

import '../../../support/catalog_select.dart';
import '../../../support/navigation_bar.dart';

class _MockRepository extends Mock implements CatalogRepository {}

const _catalog = Catalog(
  sections: [
    CatalogSection(id: 's1', name: 'Víveres', order: 1),
    CatalogSection(id: 's2', name: 'Importados', order: 2),
  ],
  products: [
    CatalogProduct(
      id: 'p1',
      name: 'Café molido 500 g',
      vat: VatRate.exempt,
      uses: 3,
      sectionId: 's1',
      code: 'VIV-CAF',
    ),
    CatalogProduct(
      id: 'p2',
      name: 'Harina de maíz precocida 1 kg',
      vat: VatRate.exempt,
      uses: 0,
      sectionId: 's1',
    ),
    CatalogProduct(
      id: 'p3',
      name: 'Caviar importado 50 g',
      vat: VatRate.additional,
      uses: 0,
      sectionId: 's2',
    ),
    CatalogProduct(id: 'p4', name: 'Flete', vat: VatRate.general, uses: 1),
  ],
  combos: [
    CatalogCombo(
      id: 'k1',
      name: 'Combo desayuno',
      uses: 2,
      sectionId: 's1',
      components: [
        CatalogComboComponent(productId: 'p1', quantity: 1),
        CatalogComboComponent(productId: 'p2', quantity: 1),
      ],
    ),
  ],
);

late _MockRepository _repository;

Future<void> _pump(
  WidgetTester tester, {
  Result<Catalog> result = const Success(_catalog),
  Size size = const Size(400, 3000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(() => _repository.catalog()).thenAnswer((_) async => result);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(_repository),
        invoicingAccountProvider.overrideWithValue(
          const InvoicingAccount(taxId: 'J000000011', name: 'HORIZONTE'),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: const CatalogScreen(onBack: _noop),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _noop() {}

/// Deja vencer el aviso emergente (3,5 s) para que no quede un timer.
Future<void> _settleToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const CatalogProductDraft(name: 'x', vat: VatRate.general),
    );
  });

  setUp(() => _repository = _MockRepository());

  testWidgets('lists products and combos with section and rate', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Combo desayuno'), findsOneWidget);
    expect(find.text('Combo, 2 productos'), findsOneWidget);
    expect(find.text('Caviar importado 50 g'), findsOneWidget);
    expect(find.text('Importados, 16 % + 15 %'), findsOneWidget);
    expect(find.text('Sin sección, 16 %'), findsOneWidget);
    expect(find.byKey(const Key('catalog_add_product')), findsOneWidget);
    expect(find.byKey(const Key('catalog_more')), findsOneWidget);
  });

  testWidgets('filters by section and searches by name or code', (
    tester,
  ) async {
    await _pump(tester);

    await chooseCatalogOption(tester, 'catalog_filter', 'Importados (1)');
    expect(find.text('Caviar importado 50 g'), findsOneWidget);
    expect(find.text('Flete'), findsNothing);
    expect(find.text('Combo desayuno'), findsNothing);

    await chooseCatalogOption(tester, 'catalog_filter', 'Todas (5)');
    await tester.enterText(
      find.byKey(const Key('catalog_search')),
      'viv-caf',
    );
    await tester.pump();
    expect(find.text('Café molido 500 g'), findsOneWidget);
    expect(find.text('Flete'), findsNothing);

    await tester.enterText(find.byKey(const Key('catalog_search')), 'zzz');
    await tester.pump();
    expect(find.byKey(const Key('catalog_no_results')), findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog_show_all')));
    await tester.pump();
    expect(find.text('Flete'), findsOneWidget);
  });

  testWidgets('shows 30 at a time with «Ver más»', (tester) async {
    await _pump(
      tester,
      result: Success(
        Catalog(
          sections: const [],
          products: [
            for (var i = 0; i < 35; i++)
              CatalogProduct(
                id: 'x$i',
                name: 'Producto $i',
                vat: VatRate.general,
                uses: 0,
              ),
          ],
          combos: const [],
        ),
      ),
    );

    expect(find.text('Producto 29'), findsOneWidget);
    expect(find.text('Producto 30'), findsNothing);
    expect(find.text('Ver 5 más'), findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog_show_more')));
    await tester.pump();
    expect(find.text('Producto 34'), findsOneWidget);
  });

  testWidgets('an empty catalog invites to build it', (tester) async {
    await _pump(tester, result: const Success(Catalog.empty));

    expect(find.text('Arma tu catálogo'), findsOneWidget);
  });

  testWidgets('a failed load offers to retry', (tester) async {
    await _pump(
      tester,
      result: const Error(NetworkFailure(message: 'Sin conexión.')),
    );

    expect(find.text('Sin conexión.'), findsOneWidget);
    when(
      () => _repository.catalog(),
    ).thenAnswer((_) async => const Success(_catalog));
    await tester.tap(find.byKey(const Key('catalog_retry')));
    await tester.pumpAndSettle();

    expect(find.text('Flete'), findsOneWidget);
  });

  testWidgets('adds an additional-rate product and reloads the catalog', (
    tester,
  ) async {
    await _pump(tester);
    when(() => _repository.createProduct(any())).thenAnswer(
      (_) async => const Success(
        CatalogProduct(
          id: 'p9',
          name: 'Whisky 12 años',
          vat: VatRate.additional,
          uses: 0,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('catalog_add_product')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('catalog_product_name')),
      'Whisky 12 años',
    );
    await chooseCatalogOption(
      tester,
      'catalog_product_vat',
      '16 % + 15 % (adicional suntuario)',
    );
    await tester.ensureVisible(find.byKey(const Key('catalog_product_save')));
    await tester.tap(find.byKey(const Key('catalog_product_save')));
    await tester.pumpAndSettle();

    final sent =
        verify(
              () => _repository.createProduct(captureAny()),
            ).captured.single
            as CatalogProductDraft;
    expect(sent.name, 'Whisky 12 años');
    expect(sent.vat, VatRate.additional);
    expect(sent.sectionId, isNull);
    verify(() => _repository.catalog()).called(2);
    expect(find.text('Producto guardado'), findsOneWidget);
    await _settleToast(tester);
  });

  testWidgets('warns about a same name in the same section', (tester) async {
    await _pump(tester);
    when(() => _repository.createProduct(any())).thenAnswer(
      (_) async => const Success(
        CatalogProduct(
          id: 'p9',
          name: 'Cafe molido 500 g',
          vat: VatRate.general,
          uses: 0,
        ),
      ),
    );

    await chooseCatalogOption(tester, 'catalog_filter', 'Víveres (2)');
    await tester.tap(find.byKey(const Key('catalog_add_product')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('catalog_product_name')),
      'CAFE MOLIDO 500 G',
    );
    await tester.ensureVisible(find.byKey(const Key('catalog_product_save')));
    await tester.tap(find.byKey(const Key('catalog_product_save')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('catalog_product_duplicate')),
      findsOneWidget,
    );
    verifyNever(() => _repository.createProduct(any()));

    await tester.tap(find.byKey(const Key('catalog_product_save_anyway')));
    await tester.pumpAndSettle();
    verify(() => _repository.createProduct(any())).called(1);
    await _settleToast(tester);
  });

  testWidgets('deleting a product warns about its combos', (tester) async {
    await _pump(tester);
    when(
      () => _repository.deleteProduct('p1'),
    ).thenAnswer((_) async => const Success(null));

    await tester.tap(find.byTooltip('Eliminar Café molido 500 g'));
    await tester.pumpAndSettle();

    expect(find.text('¿Eliminar Café molido 500 g?'), findsOneWidget);
    expect(find.text('También sale de: Combo desayuno.'), findsOneWidget);
    expect(
      find.text('Queda con un solo producto y se elimina: Combo desayuno.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('catalog_delete_confirm')));
    await tester.pumpAndSettle();

    verify(() => _repository.deleteProduct('p1')).called(1);
    expect(find.text('Producto eliminado'), findsOneWidget);
    await _settleToast(tester);
  });

  testWidgets('«Más acciones» renames the chosen section', (tester) async {
    await _pump(tester);
    when(() => _repository.renameSection('s2', 'Gourmet')).thenAnswer(
      (_) async =>
          const Success(CatalogSection(id: 's2', name: 'Gourmet', order: 2)),
    );

    await chooseCatalogOption(tester, 'catalog_filter', 'Importados (1)');
    await tester.tap(find.byKey(const Key('catalog_more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_more_combo')), findsOneWidget);
    expect(find.byKey(const Key('catalog_more_delete')), findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog_more_rename')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('catalog_section_name')),
      'Gourmet',
    );
    await tester.tap(find.byKey(const Key('catalog_section_save')));
    await tester.pumpAndSettle();

    verify(() => _repository.renameSection('s2', 'Gourmet')).called(1);
    await _settleToast(tester);
  });

  group('responsive', () {
    testWidgets('fits 320px at 160% and clears the navigation bar', (
      tester,
    ) async {
      simulateNavigationBar(tester);
      await _pump(tester, size: const Size(320, 640), textScale: 1.6);

      expect(tester.takeException(), isNull);
      expectListsClearNavigationBar(tester);
    });

    testWidgets('the product form fits 320px at 160%', (tester) async {
      await _pump(tester, size: const Size(320, 900), textScale: 1.6);

      await tester.tap(find.byKey(const Key('catalog_add_product')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('catalog_product_name')), findsOneWidget);
    });

    testWidgets('the combo form fits 320px at 160%', (tester) async {
      await _pump(tester, size: const Size(320, 900), textScale: 1.6);

      await tester.tap(find.byKey(const Key('catalog_combo_k1')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Harina de maíz precocida 1 kg'), findsWidgets);
    });
  });
}
