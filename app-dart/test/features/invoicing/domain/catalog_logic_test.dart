import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';

CatalogProduct _p(
  String id,
  String name, {
  int uses = 0,
  String? code,
  String? section,
  VatRate vat = VatRate.general,
}) => CatalogProduct(
  id: id,
  name: name,
  vat: vat,
  uses: uses,
  code: code,
  sectionId: section,
);

void main() {
  group('precio del producto', () {
    ExchangeRate? rates(String currency) => switch (currency) {
      'USD' => ExchangeRate(rate: 650, valueDate: DateTime(2026, 12, 18)),
      'EUR' => ExchangeRate(
        currency: 'EUR',
        rate: 700.5,
        valueDate: DateTime(2026, 12, 18),
      ),
      _ => null,
    };
    ExchangeRate? none(String currency) => null;

    CatalogProduct priced(int? cents, CatalogCurrency currency) =>
        CatalogProduct(
          id: 'x',
          name: 'X',
          vat: VatRate.general,
          uses: 0,
          priceCents: cents,
          currency: currency,
        );

    test('the label shows the symbol and the amount, or nothing', () {
      expect(
        catalogPriceLabel(priced(150000, CatalogCurrency.bolivares)),
        'Bs. 1.500,00',
      );
      expect(
        catalogPriceLabel(priced(450, CatalogCurrency.dollars)),
        r'US$ 4,50',
      );
      expect(catalogPriceLabel(priced(1000, CatalogCurrency.euros)), '€ 10,00');
      expect(catalogPriceLabel(priced(null, CatalogCurrency.dollars)), isNull);
      expect(catalogPriceLabel(priced(0, CatalogCurrency.dollars)), isNull);
    });

    test('the detail adds the price at the end', () {
      const catalog = Catalog(
        sections: [CatalogSection(id: 's1', name: 'Víveres', order: 1)],
        products: [],
        combos: [],
      );
      const withPrice = CatalogProduct(
        id: 'x',
        name: 'X',
        vat: VatRate.exempt,
        uses: 0,
        sectionId: 's1',
        priceCents: 450,
        currency: CatalogCurrency.dollars,
      );
      expect(productDetail(catalog, withPrice), r'Víveres, Exento, US$ 4,50');
      expect(
        productDetail(catalog, priced(null, CatalogCurrency.bolivares)),
        'Sin sección, 16 %',
      );
    });

    test('bolivares go as they are, with no rate needed', () {
      expect(
        catalogPriceInBolivares(
          priced(2500, CatalogCurrency.bolivares),
          none,
        ),
        2500,
      );
    });

    test('dollars and euros are converted at the BCV rate of the day', () {
      // US$ 10,00 a 650 = Bs. 6.500,00; € 10,00 a 700,5 = Bs. 7.005,00.
      expect(
        catalogPriceInBolivares(priced(1000, CatalogCurrency.dollars), rates),
        650000,
      );
      expect(
        catalogPriceInBolivares(priced(1000, CatalogCurrency.euros), rates),
        700500,
      );
    });

    test('rounds to the cent', () {
      // 1 céntimo de dólar a 650,5 son 650,5 céntimos de bolívar → 651.
      final rate = ExchangeRate(rate: 650.5, valueDate: DateTime(2026, 12, 18));
      expect(
        catalogPriceInBolivares(
          priced(1, CatalogCurrency.dollars),
          (_) => rate,
        ),
        651,
      );
    });

    test('without a price, or without a rate for the foreign one, null', () {
      expect(
        catalogPriceInBolivares(priced(null, CatalogCurrency.dollars), rates),
        isNull,
      );
      expect(
        catalogPriceInBolivares(priced(1000, CatalogCurrency.dollars), none),
        isNull,
      );
    });
  });

  group('CatalogIndex.search', () {
    final catalog = Catalog(
      sections: const [CatalogSection(id: 's1', name: 'Víveres', order: 1)],
      products: [
        _p('1', 'Café molido 500 g', uses: 1),
        _p('2', 'Harina de maíz', code: 'VIV-CAFE'),
        _p('3', 'Pan de café', uses: 9),
        _p('4', 'Descafeinado', uses: 20),
        _p('5', 'Cafetera (eléctrica)', uses: 3),
        _p('6', 'Té verde'),
      ],
      combos: const [
        CatalogCombo(
          id: 'k1',
          name: 'Café y pan',
          uses: 5,
          components: [
            CatalogComboComponent(productId: '1', quantity: 1),
            CatalogComboComponent(productId: '3', quantity: 1),
          ],
        ),
      ],
    );
    final index = CatalogIndex(catalog);

    test('ranks starts > word starts > contains or code, then uses', () {
      final names = index.search('cafe').map((m) => m.name).toList();

      expect(names, [
        // Empiezan con «cafe»: mas usos primero.
        'Café y pan',
        'Cafetera (eléctrica)',
        'Café molido 500 g',
        // Una palabra empieza con «cafe».
        'Pan de café',
        // Lo contiene, o lo contiene su codigo.
        'Descafeinado',
        'Harina de maíz',
      ]);
    });

    test('ignores accents and capitals in both directions', () {
      expect(index.search('CAFÉ').first.name, 'Café y pan');
      expect(index.search('te ve').single.name, 'Té verde');
    });

    test('starts suggesting from two letters and caps at six', () {
      expect(index.search('c'), isEmpty);
      expect(index.search('  '), isEmpty);
      expect(index.search('ca'), hasLength(6));
      expect(index.search('a', limit: 3), isEmpty);
    });

    test('tells products from combos', () {
      final matches = index.search('cafe y');

      expect(matches.single, isA<ComboMatch>());
      expect(index.search('verde').single, isA<ProductMatch>());
    });

    test('measures fast enough with 2.000 products', () {
      final big = Catalog(
        sections: const [],
        products: [
          for (var i = 0; i < 2000; i++)
            _p('$i', 'Zapato deportivo Nike B$i', code: 'SKU-$i', uses: i % 7),
        ],
        combos: const [],
      );
      final bigIndex = CatalogIndex(big);
      // La mejor de 5 corridas, despues de calentar: una sola medicion
      // falla por ruido cuando la suite completa carga la maquina.
      expect(bigIndex.search('nike'), hasLength(6));
      var best = 1 << 30;
      for (var i = 0; i < 5; i++) {
        final watch = Stopwatch()..start();
        bigIndex.search('nike');
        watch.stop();
        if (watch.elapsedMilliseconds < best) best = watch.elapsedMilliseconds;
      }

      expect(best, lessThan(50));
    });
  });

  test('highlightParts marks what matched, without accents', () {
    expect(highlightParts('Café molido', 'cafe'), [
      ('Café', true),
      (' molido', false),
    ]);
    expect(highlightParts('Pan de café', 'CAF'), [
      ('Pan de ', false),
      ('caf', true),
      ('é', false),
    ]);
    expect(highlightParts('Té', 'x'), [('Té', false)]);
  });

  test('duplicateProduct compares name and section without accents', () {
    final catalog = Catalog(
      sections: const [],
      products: [_p('1', 'Café molido', section: 's1')],
      combos: const [],
    );

    expect(duplicateProduct(catalog, ' cafe MOLIDO', 's1')?.id, '1');
    expect(duplicateProduct(catalog, 'Café molido', null), isNull);
    expect(
      duplicateProduct(catalog, 'Café molido', 's1', exceptId: '1'),
      isNull,
    );
    expect(catalogHasName(catalog, 'CAFE MOLIDO'), isTrue);
    expect(catalogHasName(catalog, 'Pan'), isFalse);
  });

  test(
    'a combo quantity enters the invoice as a whole number of at least 1',
    () {
      expect(lineQuantityOf(2), 2);
      expect(lineQuantityOf(0.5), 1);
      expect(lineQuantityOf(0.2), 1);
      expect(lineQuantityOf(2.6), 3);
    },
  );

  test('details under a name', () {
    final catalog = Catalog(
      sections: const [CatalogSection(id: 's1', name: 'Importados', order: 1)],
      products: [
        _p('1', 'Caviar', section: 's1', vat: VatRate.additional),
        _p('2', 'Flete'),
      ],
      combos: const [],
    );

    expect(
      productDetail(catalog, catalog.products[0]),
      'Importados, 16 % + 15 %',
    );
    expect(productDetail(catalog, catalog.products[1]), 'Sin sección, 16 %');
    expect(
      comboDetail(
        const CatalogCombo(
          id: 'k',
          name: 'K',
          uses: 0,
          components: [
            CatalogComboComponent(productId: '1', quantity: 1),
            CatalogComboComponent(productId: '2', quantity: 1),
          ],
        ),
      ),
      'Combo, 2 productos',
    );
  });
}
