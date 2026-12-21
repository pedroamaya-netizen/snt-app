import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/catalog_repository_impl.dart';
import 'package:seniat/features/invoicing/data/dtos/catalog_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

class _MockDio extends Mock implements Dio {}

Response<T> _ok<T>(T data, String path, [int status = 200]) => Response<T>(
  data: data,
  statusCode: status,
  requestOptions: RequestOptions(path: path),
);

/// El error tal como lo deja el `ErrorInterceptor`: con el `Failure` adjunto.
DioException _problem(int status, Object? body) {
  final options = RequestOptions(path: '/x');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(statusCode: status, requestOptions: options, data: body),
  );
  return exception.copyWith(error: failureFrom(exception));
}

T _valueOf<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => fail('se esperaba exito: $failure'),
};

Failure _failureOf<T>(Result<T> result) => switch (result) {
  Error(:final failure) => failure,
  Success() => fail('se esperaba un fallo'),
};

Map<String, dynamic> _catalogJson() => {
  'secciones': [
    {'id': 's2', 'nombre': 'Importados', 'orden': 2},
    {'id': 's1', 'nombre': 'Víveres', 'orden': 1},
  ],
  'productos': [
    {
      'id': 'p1',
      'nombre': 'Café molido 500 g',
      'alicuota': 'E',
      'seccionId': 's1',
      'codigo': 'VIV-CAF',
      'usos': 4,
      'ultimoUso': '2026-11-23T10:00:00-04:00',
      'precio': 4.5,
      'moneda': 'USD',
    },
    {
      'id': 'p2',
      'nombre': 'Caviar importado 50 g',
      'alicuota': 'A',
      'seccionId': 's2',
      'codigo': null,
      'usos': 0,
      'ultimoUso': null,
      // Sin moneda: bolivares.
      'precio': 1250,
    },
    {
      'id': 'p3',
      'nombre': 'Flete',
      'alicuota': 'G',
      'seccionId': null,
      'codigo': '',
      'usos': 1,
    },
    // Una alicuota que la app no conoce: se descarta.
    {'id': 'p4', 'nombre': 'Raro', 'alicuota': 'X', 'usos': 0},
  ],
  'combos': [
    {
      'id': 'k1',
      'nombre': 'Combo desayuno',
      'seccionId': 's1',
      'componentes': [
        {'productoId': 'p1', 'cantidad': 1},
        {'productoId': 'p3', 'cantidad': 0.5},
      ],
      'usos': 2,
    },
  ],
};

void main() {
  late _MockDio dio;
  late CatalogRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() {
    dio = _MockDio();
    repository = CatalogRepositoryImpl(dio);
  });

  group('catalog', () {
    test('maps the full catalog to entities', () async {
      const path = '/api/invoicing/catalog';
      when(
        () => dio.get<Map<String, dynamic>>(path),
      ).thenAnswer((_) async => _ok(_catalogJson(), path));

      final catalog = _valueOf(await repository.catalog());

      expect(catalog.sections.map((s) => s.name), ['Víveres', 'Importados']);
      expect(catalog.products.map((p) => p.id), ['p1', 'p2', 'p3']);
      final coffee = catalog.products.first;
      expect(coffee.vat, VatRate.exempt);
      expect(coffee.sectionId, 's1');
      expect(coffee.code, 'VIV-CAF');
      expect(coffee.uses, 4);
      expect(coffee.lastUsedAt, DateTime.parse('2026-11-23T14:00:00Z'));
      expect(coffee.priceCents, 450);
      expect(coffee.currency, CatalogCurrency.dollars);
      expect(catalog.products[1].priceCents, 125000);
      expect(catalog.products[1].currency, CatalogCurrency.bolivares);
      // Los de antes no traen precio.
      expect(catalog.products[2].priceCents, isNull);
      expect(catalog.products[2].currency, CatalogCurrency.bolivares);
      expect(catalog.products[1].vat, VatRate.additional);
      expect(catalog.products[1].code, isNull);
      expect(catalog.products[2].sectionId, isNull);
      expect(catalog.products[2].code, isNull);
      final combo = catalog.combos.single;
      expect(combo.components.map((c) => c.quantity), [1.0, 0.5]);
      expect(combo.uses, 2);
      expect(catalog.sectionName('s2'), 'Importados');
      expect(catalog.combosWith('p3'), [combo]);
    });

    test('a malformed body is an UnknownFailure', () async {
      const path = '/api/invoicing/catalog';
      when(
        () => dio.get<Map<String, dynamic>>(path),
      ).thenAnswer((_) async => _ok({'secciones': <Object>[]}, path));

      expect(_failureOf(await repository.catalog()), isA<UnknownFailure>());
    });
  });

  group('writes', () {
    test(
      'createProduct sends the code of the rate and no empty code',
      () async {
        const path = '/api/invoicing/catalog/products';
        when(
          () => dio.post<Map<String, dynamic>>(
            path,
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) async => _ok({
            'id': 'p9',
            'nombre': 'Caviar importado 50 g',
            'alicuota': 'A',
            'seccionId': null,
            'codigo': null,
            'usos': 0,
            'ultimoUso': null,
          }, path),
        );

        final product = _valueOf(
          await repository.createProduct(
            const CatalogProductDraft(
              name: '  Caviar importado 50 g ',
              vat: VatRate.additional,
              code: ' ',
            ),
          ),
        );

        expect(product.id, 'p9');
        final captured = verify(
          () => dio.post<Map<String, dynamic>>(
            path,
            data: captureAny(named: 'data'),
            options: captureAny(named: 'options'),
          ),
        ).captured;
        expect(captured.first, {
          'nombre': 'Caviar importado 50 g',
          'alicuota': 'A',
          'seccionId': null,
        });
        // Sin Idempotency-Key, el POST no se repite solo.
        expect(
          (captured.last as Options).extra?[RetryInterceptor.noRetryFlag],
          isTrue,
        );
      },
    );

    test('createProduct sends the price with its currency', () async {
      const path = '/api/invoicing/catalog/products';
      when(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => _ok({
          'id': 'p9',
          'nombre': 'Asesoría',
          'alicuota': 'G',
          'seccionId': null,
          'codigo': null,
          'usos': 0,
          'precio': 10,
          'moneda': 'EUR',
        }, path),
      );

      final product = _valueOf(
        await repository.createProduct(
          const CatalogProductDraft(
            name: 'Asesoría',
            vat: VatRate.general,
            priceCents: 1000,
            currency: CatalogCurrency.euros,
          ),
        ),
      );

      expect(product.priceCents, 1000);
      expect(product.currency, CatalogCurrency.euros);
      final captured = verify(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: captureAny(named: 'data'),
          options: any(named: 'options'),
        ),
      ).captured;
      expect(captured.single, {
        'nombre': 'Asesoría',
        'alicuota': 'G',
        'seccionId': null,
        'precio': 10.0,
        'moneda': 'EUR',
      });
    });

    test('a product without price sends neither price nor currency', () {
      final body = CatalogDto.productBody(
        const CatalogProductDraft(
          name: 'Flete',
          vat: VatRate.general,
          currency: CatalogCurrency.dollars,
        ),
      );
      expect(body.containsKey('precio'), isFalse);
      expect(body.containsKey('moneda'), isFalse);
    });

    test('createCombo writes whole quantities without decimals', () async {
      const path = '/api/invoicing/catalog/combos';
      when(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => _ok({
          'id': 'k9',
          'nombre': 'Combo',
          'seccionId': 's1',
          'componentes': [
            {'productoId': 'p1', 'cantidad': 2},
            {'productoId': 'p2', 'cantidad': 0.5},
          ],
          'usos': 0,
        }, path),
      );

      await repository.createCombo(
        const CatalogComboDraft(
          name: 'Combo',
          sectionId: 's1',
          components: [
            CatalogComboComponent(productId: 'p1', quantity: 2),
            CatalogComboComponent(productId: 'p2', quantity: 0.5),
          ],
        ),
      );

      final body =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  path,
                  data: captureAny(named: 'data'),
                  options: any(named: 'options'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(body, {
        'nombre': 'Combo',
        'seccionId': 's1',
        'componentes': [
          {'productoId': 'p1', 'cantidad': 2},
          {'productoId': 'p2', 'cantidad': 0.5},
        ],
      });
      expect(
        ((body['componentes'] as List).first as Map)['cantidad'],
        isA<int>(),
      );
    });

    test('SECCION_DUPLICADA carries the existing section', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          '/api/invoicing/catalog/sections',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        _problem(409, {
          'status': 409,
          'codigo': 'SECCION_DUPLICADA',
          'detail': 'Ya tienes una sección con ese nombre.',
          'seccionId': 's1',
        }),
      );

      final failure = _failureOf(await repository.createSection('viveres'));

      expect(failure.code, 'SECCION_DUPLICADA');
      expect(failure.message, 'Ya tienes una sección con ese nombre.');
      expect(
        (failure.cause! as CatalogSectionConflict).sectionId,
        's1',
      );
    });

    test('a write error shows the detail of the core', () async {
      when(
        () => dio.put<Map<String, dynamic>>(
          '/api/invoicing/catalog/products/p1',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        _problem(422, {
          'codigo': 'CATALOGO_NOMBRE_INVALIDO',
          'detail': 'El nombre debe tener de 2 a 120 caracteres.',
        }),
      );

      final failure = _failureOf(
        await repository.updateProduct(
          'p1',
          const CatalogProductDraft(name: 'x', vat: VatRate.general),
        ),
      );

      expect(failure.code, 'CATALOGO_NOMBRE_INVALIDO');
      expect(failure.message, 'El nombre debe tener de 2 a 120 caracteres.');
    });

    test('delete goes to the encoded id and a bad id never leaves', () async {
      when(
        () => dio.delete<Object?>(
          '/api/invoicing/catalog/combos/k1',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async =>
            _ok<Object?>(null, '/api/invoicing/catalog/combos/k1', 204),
      );

      expect(await repository.deleteCombo('k1'), isA<Success<void>>());
      expect(
        _failureOf(await repository.deleteProduct('../x')),
        isA<ValidationFailure>(),
      );
      verifyNever(
        () => dio.delete<Object?>(
          any(that: contains('..')),
          options: any(named: 'options'),
        ),
      );
    });

    test('recordUsage posts the ids and skips an empty usage', () async {
      const path = '/api/invoicing/catalog/usage';
      when(
        () => dio.post<Object?>(
          path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => _ok<Object?>({'productos': 1}, path));

      await repository.recordUsage(
        const CatalogUsage(productIds: {'p1', 'p2'}, comboIds: {'k1'}),
      );
      await repository.recordUsage(
        const CatalogUsage(productIds: {}, comboIds: {}),
      );

      final body = verify(
        () => dio.post<Object?>(
          path,
          data: captureAny(named: 'data'),
          options: any(named: 'options'),
        ),
      ).captured.single;
      expect(body, {
        'productos': ['p1', 'p2'],
        'combos': ['k1'],
      });
    });
  });
}
