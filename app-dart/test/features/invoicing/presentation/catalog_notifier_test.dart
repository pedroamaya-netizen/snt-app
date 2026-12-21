import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/catalog_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/presentation/catalog_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

class _MockRepository extends Mock implements CatalogRepository {}

/// La cuenta activa, cambiable desde el test.
class _Account extends Notifier<InvoicingAccount> {
  @override
  InvoicingAccount build() =>
      const InvoicingAccount(taxId: 'J000000011', name: 'HORIZONTE C.A.');

  InvoicingAccount get account => state;

  set account(InvoicingAccount account) => state = account;
}

final _accountProvider = NotifierProvider<_Account, InvoicingAccount>(
  _Account.new,
);

const _coffee = CatalogProduct(
  id: 'p1',
  name: 'Café molido 500 g',
  vat: VatRate.exempt,
  uses: 0,
  sectionId: 's1',
);

const _catalog = Catalog(
  sections: [CatalogSection(id: 's1', name: 'Víveres', order: 1)],
  products: [_coffee],
  combos: [],
);

const _newer = Catalog(
  sections: [
    CatalogSection(id: 's1', name: 'Víveres', order: 1),
    CatalogSection(id: 's2', name: 'Importados', order: 2),
  ],
  products: [
    _coffee,
    CatalogProduct(
      id: 'p2',
      name: 'Caviar',
      vat: VatRate.additional,
      uses: 0,
      sectionId: 's2',
    ),
  ],
  combos: [],
);

void main() {
  late _MockRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const CatalogProductDraft(name: 'x', vat: VatRate.general),
    );
    registerFallbackValue(const CatalogUsage(productIds: {}, comboIds: {}));
  });

  setUp(() => repository = _MockRepository());

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(repository),
        invoicingAccountProvider.overrideWith(
          (ref) => ref.watch(_accountProvider),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('build loads the catalog and builds its index', () async {
    when(() => repository.catalog())
        .thenAnswer((_) async => const Success(_catalog));
    final c = container();

    final catalog = await c.read(catalogProvider.future);

    expect(catalog.products.single.name, 'Café molido 500 g');
    expect(c.read(catalogIndexProvider)!.search('cafe'), hasLength(1));
  });

  test('a failed load is an error without automatic retries', () async {
    when(
      () => repository.catalog(),
    ).thenAnswer((_) async => const Error(NetworkFailure()));
    final c = container();

    await expectLater(c.read(catalogProvider.future), throwsA(anything));
    await Future<void>.delayed(const Duration(milliseconds: 400));

    verify(() => repository.catalog()).called(1);
    expect(failureOf(c.read(catalogProvider).error!), isA<NetworkFailure>());
  });

  test('a write reloads the catalog when it works', () async {
    var reads = 0;
    when(() => repository.catalog()).thenAnswer(
      (_) async => Success(reads++ == 0 ? _catalog : _newer),
    );
    when(() => repository.createProduct(any())).thenAnswer(
      (_) async => Success(_newer.products.last),
    );
    final c = container();
    await c.read(catalogProvider.future);

    final result = await c
        .read(catalogProvider.notifier)
        .saveProduct(
          const CatalogProductDraft(name: 'Caviar', vat: VatRate.additional),
        );

    expect(result, isA<Success<CatalogProduct>>());
    expect(c.read(catalogProvider).value!.products, hasLength(2));
    verify(() => repository.catalog()).called(2);
  });

  test('a rejected write keeps the catalog and does not reload', () async {
    when(
      () => repository.catalog(),
    ).thenAnswer((_) async => const Success(_catalog));
    when(() => repository.deleteProduct('p1')).thenAnswer(
      (_) async => const Error(
        NotFoundFailure(message: 'No encontramos ese producto.'),
      ),
    );
    final c = container();
    await c.read(catalogProvider.future);

    final result = await c.read(catalogProvider.notifier).deleteProduct('p1');

    expect((result as Error).failure.message, 'No encontramos ese producto.');
    expect(c.read(catalogProvider).value!.products, hasLength(1));
    verify(() => repository.catalog()).called(1);
  });

  test('if the reload fails, the catalog is dropped and read again', () async {
    var reads = 0;
    when(() => repository.catalog()).thenAnswer((_) async {
      reads++;
      return reads == 2 ? const Error(NetworkFailure()) : const Success(_newer);
    });
    when(
      () => repository.deleteSection('s2'),
    ).thenAnswer((_) async => const Success(null));
    final c = container();
    final sub = c.listen(catalogProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(catalogProvider.future);

    await c.read(catalogProvider.notifier).deleteSection('s2');
    await c.read(catalogProvider.future);

    expect(reads, 3);
  });

  group('saveProduct with a new section', () {
    test('creates the section and files the product in it', () async {
      when(
        () => repository.catalog(),
      ).thenAnswer((_) async => const Success(_catalog));
      when(() => repository.createSection('Importados')).thenAnswer(
        (_) async => const Success(
          CatalogSection(id: 's2', name: 'Importados', order: 2),
        ),
      );
      when(() => repository.createProduct(any())).thenAnswer(
        (_) async => Success(_newer.products.last),
      );
      final c = container();
      await c.read(catalogProvider.future);

      await c
          .read(catalogProvider.notifier)
          .saveProduct(
            const CatalogProductDraft(name: 'Caviar', vat: VatRate.additional),
            newSectionName: ' Importados ',
          );

      final sent =
          verify(
                () => repository.createProduct(captureAny()),
              ).captured.single
              as CatalogProductDraft;
      expect(sent.sectionId, 's2');
      expect(sent.vat, VatRate.additional);
    });

    test('uses the existing section on SECCION_DUPLICADA', () async {
      when(
        () => repository.catalog(),
      ).thenAnswer((_) async => const Success(_catalog));
      when(() => repository.createSection('Licores')).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'Ya existe.',
            code: 'SECCION_DUPLICADA',
            cause: CatalogSectionConflict('s9'),
          ),
        ),
      );
      when(() => repository.createProduct(any())).thenAnswer(
        (_) async => const Success(_coffee),
      );
      final c = container();
      await c.read(catalogProvider.future);

      await c
          .read(catalogProvider.notifier)
          .saveProduct(
            const CatalogProductDraft(name: 'Ron', vat: VatRate.general),
            newSectionName: 'Licores',
          );

      final sent =
          verify(
                () => repository.createProduct(captureAny()),
              ).captured.single
              as CatalogProductDraft;
      expect(sent.sectionId, 's9');
    });

    test('a section already in memory is not created again', () async {
      when(
        () => repository.catalog(),
      ).thenAnswer((_) async => const Success(_catalog));
      when(() => repository.updateProduct('p1', any())).thenAnswer(
        (_) async => const Success(_coffee),
      );
      final c = container();
      await c.read(catalogProvider.future);

      await c
          .read(catalogProvider.notifier)
          .saveProduct(
            const CatalogProductDraft(name: 'Café', vat: VatRate.exempt),
            id: 'p1',
            newSectionName: 'VIVERES',
          );

      verifyNever(() => repository.createSection(any()));
      final sent =
          verify(
                () => repository.updateProduct('p1', captureAny()),
              ).captured.single
              as CatalogProductDraft;
      expect(sent.sectionId, 's1');
    });
  });

  test('recordUsage ignores a failure and skips an empty usage', () async {
    when(
      () => repository.catalog(),
    ).thenAnswer((_) async => const Success(_catalog));
    when(
      () => repository.recordUsage(any()),
    ).thenAnswer((_) async => const Error(NetworkFailure()));
    final c = container();
    await c.read(catalogProvider.future);
    final notifier = c.read(catalogProvider.notifier);

    await notifier.recordUsage(
      const CatalogUsage(productIds: {'p1'}, comboIds: {}),
    );
    await notifier.recordUsage(
      const CatalogUsage(productIds: {}, comboIds: {}),
    );

    verify(() => repository.recordUsage(any())).called(1);
    expect(c.read(catalogProvider).value, same(_catalog));
  });

  test('another account builds a new catalog', () async {
    when(
      () => repository.catalog(),
    ).thenAnswer((_) async => const Success(_catalog));
    final c = container();
    final sub = c.listen(catalogProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(catalogProvider.future);

    c.read(_accountProvider.notifier).account = const InvoicingAccount(
      taxId: 'V123456789',
      name: 'MARIANA',
    );
    await c.read(catalogProvider.future);

    verify(() => repository.catalog()).called(2);
  });
}
