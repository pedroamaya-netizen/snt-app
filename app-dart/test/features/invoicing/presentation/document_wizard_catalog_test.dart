import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/catalog_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/quick_charge_screen.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';
import '../../../support/invoice_pdf_fake.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

class _MockCatalog extends Mock implements CatalogRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

const _account = InvoicingAccount(taxId: 'J000000011', name: 'HORIZONTE C.A.');

const _issuer = FiscalParty(
  taxId: 'J-00000001-1',
  name: 'HORIZONTE C.A.',
  address: 'AV. URDANETA, CARACAS',
);

const _client = FiscalParty(
  taxId: 'J-40345678-9',
  name: 'EDITORIAL CARABOBO C.A.',
  address: 'CALLE 5, VALENCIA',
);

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
      uses: 1,
      sectionId: 's1',
    ),
    CatalogProduct(
      id: 'p2',
      name: 'Harina de maíz 1 kg',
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
  ],
  combos: [
    CatalogCombo(
      id: 'k1',
      name: 'Combo desayuno',
      uses: 3,
      components: [
        CatalogComboComponent(productId: 'p1', quantity: 2),
        CatalogComboComponent(productId: 'p2', quantity: 1),
      ],
    ),
  ],
);

late _MockRepository _repository;
late _MockCatalog _catalogRepository;

Future<void> _pump(
  WidgetTester tester, {
  bool quick = false,
  Size size = const Size(400, 6000),
  double textScale = 1,
  Catalog catalog = _catalog,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(() => _repository.exchangeRates()).thenAnswer(
    (_) async => const Success(<ExchangeRate>[]),
  );
  when(() => _repository.exchangeRate()).thenAnswer(
    (_) async =>
        Success(ExchangeRate(rate: 650, valueDate: DateTime(2026, 11, 20))),
  );
  when(() => _repository.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: _account.taxId,
        certificateStatus: CertificateStatus.active,
        actions: const {},
      ),
    ),
  );
  when(
    () => _repository.taxpayer(_account.taxId),
  ).thenAnswer((_) async => const Success(_issuer));
  when(
    () => _repository.taxpayer('J403456789'),
  ).thenAnswer((_) async => const Success(_client));
  when(
    () => _catalogRepository.catalog(),
  ).thenAnswer((_) async => Success(catalog));
  final biometrics = _MockBiometrics();
  when(
    biometrics.availability,
  ).thenAnswer((_) async => BiometricAvailability.available);
  when(
    () => biometrics.authenticate(reason: any(named: 'reason')),
  ).thenAnswer((_) async => const BiometricConfirmed());
  final container = ProviderContainer(
    overrides: [
      fakeInvoicePdfRenderer(),
      fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
      catalogRepositoryProvider.overrideWithValue(_catalogRepository),
      invoicingAccountProvider.overrideWithValue(_account),
      biometricServiceProvider.overrideWithValue(biometrics),
      hasDeviceCertificateProvider.overrideWith((ref) async => false),
      deviceSigningKeyProvider.overrideWith((ref) async => null),
      signingKeyServiceProvider.overrideWithValue(FakeSigningKeyService()),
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
        home: quick
            ? QuickChargeScreen(rif: 'J403456789', onBack: () {})
            : InvoiceNewScreen(onBack: () {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pump();
}

Future<void> _toItems(WidgetTester tester) async {
  await _tap(tester, 'draft_client_rif_type');
  await tester.tap(find.text(documentTypeNames['J']!).last);
  await tester.pumpAndSettle();
  await _enter(tester, 'draft_client_rif', '403456789');
  await _tap(tester, 'draft_client_search');
  await _tap(tester, 'draft_continue');
}

TextField _field(WidgetTester tester, String key) => tester.widget<TextField>(
  find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextField),
  ),
);

void main() {
  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key(''));
    registerFallbackValue(const CatalogUsage(productIds: {}, comboIds: {}));
    registerFallbackValue(
      const CatalogProductDraft(name: 'x', vat: VatRate.general),
    );
    registerFallbackValue(
      const ProformaRequest(
        issuer: _issuer,
        receiver: _client,
        place: 'Caracas',
        items: [],
        form: PaymentForm.bolivares,
        condition: PaymentCondition.cash,
      ),
    );
  });

  setUp(() {
    _repository = _MockRepository();
    _catalogRepository = _MockCatalog();
  });

  group('precio guardado', () {
    const priced = Catalog(
      sections: [],
      products: [
        CatalogProduct(
          id: 'b1',
          name: 'Cuaderno rayado',
          vat: VatRate.general,
          uses: 0,
          priceCents: 1250,
        ),
        CatalogProduct(
          id: 'd1',
          name: 'Diseño de logo',
          vat: VatRate.general,
          uses: 0,
          priceCents: 1000,
          currency: CatalogCurrency.dollars,
        ),
        CatalogProduct(
          id: 'e1',
          name: 'Equipo importado',
          vat: VatRate.general,
          uses: 0,
          priceCents: 1000,
          currency: CatalogCurrency.euros,
        ),
        CatalogProduct(
          id: 'n1',
          name: 'Nota sin precio',
          vat: VatRate.general,
          uses: 0,
        ),
      ],
      combos: [],
    );

    testWidgets('the suggestion shows the price with its currency', (
      tester,
    ) async {
      await _pump(tester, catalog: priced);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_description_0', 'cu');
      expect(find.text('Sin sección, 16 %, Bs. 12,50'), findsOneWidget);
      await _enter(tester, 'contingency_item_description_0', 'di');
      expect(find.text(r'Sin sección, 16 %, US$ 10,00'), findsOneWidget);
    });

    testWidgets('a price in bolivares fills the line as it is', (tester) async {
      await _pump(tester, catalog: priced);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_description_0', 'cu');
      await tester.tap(find.text('Sin sección, 16 %, Bs. 12,50'));
      await tester.pumpAndSettle();

      expect(
        _field(tester, 'contingency_item_price_0').controller!.text,
        '12,50',
      );
    });

    testWidgets('a price in dollars is converted at the BCV rate', (
      tester,
    ) async {
      await _pump(tester, catalog: priced);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_description_0', 'di');
      await tester.tap(find.text(r'Sin sección, 16 %, US$ 10,00'));
      await tester.pumpAndSettle();

      // US\$ 10,00 a Bs. 650 = Bs. 6.500,00.
      expect(
        _field(tester, 'contingency_item_price_0').controller!.text,
        '6.500,00',
      );
    });

    testWidgets('without a rate for its currency the price is left to type', (
      tester,
    ) async {
      await _pump(tester, catalog: priced);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_description_0', 'eq');
      await tester.tap(find.text('Sin sección, 16 %, € 10,00'));
      await tester.pumpAndSettle();

      expect(
        _field(tester, 'contingency_item_description_0').controller!.text,
        'Equipo importado',
      );
      expect(_field(tester, 'contingency_item_price_0').controller!.text, '');
    });

    testWidgets('a product without price leaves the typed price alone', (
      tester,
    ) async {
      await _pump(tester, catalog: priced);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_price_0', '1500');
      await _enter(tester, 'contingency_item_description_0', 'no');
      await tester.tap(find.text('Sin sección, 16 %'));
      await tester.pumpAndSettle();

      expect(
        _field(tester, 'contingency_item_price_0').controller!.text,
        '15,00',
      );
    });

    testWidgets('«Guardar en mi catálogo» keeps the typed price', (
      tester,
    ) async {
      await _pump(tester);
      await _toItems(tester);
      when(() => _catalogRepository.createProduct(any())).thenAnswer(
        (_) async => const Success(
          CatalogProduct(
            id: 'p9',
            name: 'Asesoría contable',
            vat: VatRate.general,
            uses: 0,
            priceCents: 150000,
          ),
        ),
      );

      await _enter(tester, 'contingency_item_price_0', '150000');
      await _enter(
        tester,
        'contingency_item_description_0',
        'Asesoría contable',
      );
      await _tap(tester, 'catalog_save_0');
      expect(
        _field(tester, 'catalog_product_price').controller!.text,
        '1.500,00',
      );
      await _tap(tester, 'catalog_product_save');

      final sent =
          verify(
                () => _catalogRepository.createProduct(captureAny()),
              ).captured.single
              as CatalogProductDraft;
      expect(sent.priceCents, 150000);
      expect(sent.currency, CatalogCurrency.bolivares);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  });

  group('suggestions', () {
    testWidgets('start at two letters and a product fills name and rate', (
      tester,
    ) async {
      await _pump(tester);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_price_0', '1500');
      await _enter(tester, 'contingency_item_description_0', 'c');
      expect(
        find.byKey(const Key('catalog_item_0_suggestion_0')),
        findsNothing,
      );

      await _enter(tester, 'contingency_item_description_0', 'ca');
      // Empieza con «ca» primero; a igualdad, mas usos.
      expect(find.text('Combo, 2 productos'), findsNothing);
      expect(find.text('Víveres, Exento'), findsOneWidget);
      expect(find.text('Importados, 16 % + 15 %'), findsOneWidget);
      expect(find.byKey(const Key('catalog_item_0_use_typed')), findsOneWidget);

      await tester.tap(find.text('Importados, 16 % + 15 %'));
      await tester.pumpAndSettle();

      expect(
        _field(tester, 'contingency_item_description_0').controller!.text,
        'Caviar importado 50 g',
      );
      // El IVA es un segmentado desde el 30/11: queda marcado el 31 %.
      expect(
        tester
            .widget<SegmentedChoice<VatRate>>(
              find.byType(SegmentedChoice<VatRate>),
            )
            .selected,
        VatRate.additional,
      );
      expect(find.text('De Mi catálogo, Importados'), findsOneWidget);
      // El precio no se toca.
      expect(
        _field(tester, 'contingency_item_price_0').controller!.text,
        '15,00',
      );
      // Editar la descripcion le quita el origen.
      await _enter(tester, 'contingency_item_description_0', 'Caviar ruso');
      expect(find.text('De Mi catálogo, Importados'), findsNothing);
    });

    testWidgets('«Usar lo que escribiste» keeps the text', (tester) async {
      await _pump(tester);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_description_0', 'Harina');
      await _tap(tester, 'catalog_item_0_use_typed');

      expect(
        find.byKey(const Key('catalog_item_0_suggestion_0')),
        findsNothing,
      );
      expect(
        _field(tester, 'contingency_item_description_0').controller!.text,
        'Harina',
      );
    });

    testWidgets('a combo enters one line per product, grouped', (
      tester,
    ) async {
      await _pump(tester);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_description_0', 'combo');
      await tester.tap(find.text('Combo, 2 productos'));
      await tester.pumpAndSettle();

      expect(find.text('Combo desayuno, 2 ítems'), findsOneWidget);
      expect(
        _field(tester, 'contingency_item_description_0').controller!.text,
        'Café molido 500 g',
      );
      expect(
        _field(tester, 'contingency_item_quantity_0').controller!.text,
        '2',
      );
      expect(
        _field(tester, 'contingency_item_description_1').controller!.text,
        'Harina de maíz 1 kg',
      );

      await tester.tap(find.text('Quitar combo'));
      await tester.pumpAndSettle();

      expect(find.text('Combo desayuno, 2 ítems'), findsNothing);
      expect(
        find.byKey(const Key('contingency_item_description_0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('contingency_item_description_1')),
        findsNothing,
      );
    });
  });

  testWidgets('«Buscar en mi catálogo» adds several with quantities', (
    tester,
  ) async {
    await _pump(tester);
    await _toItems(tester);

    await _tap(tester, 'catalog_browse');
    if (find.byKey(const Key('catalog_browse_back')).evaluate().isNotEmpty) {
      await _tap(tester, 'catalog_browse_back');
    }
    await _tap(tester, 'catalog_browse_section_s1');
    await tester.tap(find.text('Café molido 500 g'));
    await tester.pump();
    await _tap(tester, 'catalog_browse_product_p1_more');
    await _tap(tester, 'catalog_browse_back');
    await _tap(tester, 'catalog_browse_section___combos');
    await tester.tap(find.text('Combo desayuno'));
    await tester.pump();
    expect(find.text('2 seleccionados'), findsOneWidget);
    await _tap(tester, 'catalog_browse_add');

    // El item vacio se reemplaza: cafe (2) y las dos lineas del combo.
    expect(
      _field(tester, 'contingency_item_description_0').controller!.text,
      'Café molido 500 g',
    );
    expect(
      _field(tester, 'contingency_item_quantity_0').controller!.text,
      '2',
    );
    expect(find.text('Combo desayuno, 2 ítems'), findsOneWidget);
    expect(
      find.byKey(const Key('contingency_item_description_2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('contingency_item_description_3')),
      findsNothing,
    );
  });

  testWidgets('«Guardar en mi catálogo» saves a typed item', (tester) async {
    await _pump(tester);
    await _toItems(tester);
    when(() => _catalogRepository.createProduct(any())).thenAnswer(
      (_) async => const Success(
        CatalogProduct(
          id: 'p9',
          name: 'Asesoría contable',
          vat: VatRate.general,
          uses: 0,
        ),
      ),
    );

    await _enter(tester, 'contingency_item_description_0', 'Asesoría contable');
    await _tap(tester, 'catalog_save_0');
    expect(
      _field(tester, 'catalog_product_name').controller!.text,
      'Asesoría contable',
    );
    await _tap(tester, 'catalog_product_save');

    final sent =
        verify(
              () => _catalogRepository.createProduct(captureAny()),
            ).captured.single
            as CatalogProductDraft;
    expect(sent.name, 'Asesoría contable');
    expect(find.text('Guardado en Mi catálogo'), findsOneWidget);
    expect(find.text('De Mi catálogo'), findsOneWidget);
    expect(find.byKey(const Key('catalog_save_0')), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('after signing, the usage is recorded; a failure is ignored', (
    tester,
  ) async {
    await _pump(tester);
    when(
      () => _repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async =>
          Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
    );
    when(
      () => _repository.convertProforma(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => Success(fullDoc(id: 'inv-9')));
    when(
      () => _catalogRepository.recordUsage(any()),
    ).thenAnswer((_) async => const Error(NetworkFailure()));
    await _toItems(tester);
    await _enter(tester, 'contingency_item_description_0', 'combo');
    await tester.tap(find.text('Combo, 2 productos'));
    await tester.pumpAndSettle();
    await _enter(tester, 'contingency_item_price_0', '1000');
    await _enter(tester, 'contingency_item_price_1', '500');
    await _tap(tester, 'draft_charge');
    await _tap(tester, 'sign_sheet_start');
    await _enter(tester, 'sign_sheet_key', 'Clave-123');
    await _tap(tester, 'sign_sheet_confirm');

    expect(find.text('Factura emitida'), findsOneWidget);
    final usage =
        verify(
              () => _catalogRepository.recordUsage(captureAny()),
            ).captured.single
            as CatalogUsage;
    expect(usage.productIds, {'p1', 'p2'});
    expect(usage.comboIds, {'k1'});
    final request =
        verify(
              () => _repository.createProforma(
                captureAny(),
                idempotencyKey: any(named: 'idempotencyKey'),
              ),
            ).captured.single
            as ProformaRequest;
    // El combo viaja como lineas normales, sin rastro del catalogo.
    expect(request.items.map((i) => i.description), [
      'Café molido 500 g',
      'Harina de maíz 1 kg',
    ]);
    expect(request.items.first.quantity, 2);
  });

  testWidgets('without a catalog the editor is the usual one', (
    tester,
  ) async {
    await _pump(tester);
    when(
      () => _catalogRepository.catalog(),
    ).thenAnswer((_) async => const Error(NetworkFailure()));
    await _toItems(tester);

    expect(find.byKey(const Key('catalog_browse')), findsNothing);
    await _enter(tester, 'contingency_item_description_0', 'caviar');
    expect(find.byKey(const Key('catalog_item_0_use_typed')), findsNothing);
  });

  testWidgets('the quick charge suggests from the catalog too', (
    tester,
  ) async {
    await _pump(tester, quick: true);

    await _enter(tester, 'contingency_item_description_0', 'cav');
    await tester.tap(find.text('Importados, 16 % + 15 %'));
    await tester.pumpAndSettle();

    expect(find.text('De Mi catálogo, Importados'), findsOneWidget);
    expect(find.byKey(const Key('contingency_item_0_vat_A')), findsOneWidget);
    expect(find.byKey(const Key('catalog_browse')), findsOneWidget);
  });

  group('responsive', () {
    testWidgets('suggestions and a combo fit 320px at 160%', (tester) async {
      await _pump(tester, size: const Size(320, 6000), textScale: 1.6);
      await _toItems(tester);

      await _enter(tester, 'contingency_item_description_0', 'ca');
      expect(tester.takeException(), isNull);
      await _enter(tester, 'contingency_item_description_0', 'combo');
      await tester.tap(find.text('Combo, 2 productos').first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Combo desayuno, 2 ítems'), findsOneWidget);
    });

    testWidgets('the browse sheet fits 320px at 160%', (tester) async {
      await _pump(tester, size: const Size(320, 900), textScale: 1.6);
      await _toItems(tester);

      await _tap(tester, 'catalog_browse');
      // La hoja recuerda la ultima seccion abierta (la de otro test).
      if (find.byKey(const Key('catalog_browse_back')).evaluate().isNotEmpty) {
        await _tap(tester, 'catalog_browse_back');
      }
      await _tap(tester, 'catalog_browse_section_s1');
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Café molido 500 g'));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('1 seleccionado'), findsOneWidget);
    });

    testWidgets('the quick charge with A fits 320px at 160%', (tester) async {
      await _pump(
        tester,
        quick: true,
        size: const Size(320, 6000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('contingency_item_0_vat_A')), findsOneWidget);
    });
  });
}
