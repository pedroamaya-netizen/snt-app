import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository_impl.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

class _MockApi extends Mock implements CatalogApi {}

void main() {
  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  late _MockApi api;
  late ApiAddressCatalogRepository repository;

  setUp(() {
    api = _MockApi();
    repository = ApiAddressCatalogRepository(api);
  });

  test('pide parroquias con estado y municipio', () async {
    when(() => api.catalog('parroquias', any())).thenAnswer(
      (_) async => const [
        CatalogEntryDto(codigo: '10', descripcion: 'EL VALLE'),
      ],
    );

    final result = await repository.parishes(state: '01', municipality: '01');

    expect(result.valueOrNull, const [
      CatalogOption(code: '10', label: 'EL VALLE'),
    ]);
    final parents = verify(
      () => api.catalog('parroquias', captureAny()),
    ).captured.single;
    expect(parents, {'estado': '01', 'municipio': '01'});
  });

  test('ciudades llevan los tres padres', () async {
    when(() => api.catalog('ciudades', any())).thenAnswer((_) async => []);

    await repository.cities(state: '01', municipality: '01', parish: '10');

    final parents = verify(
      () => api.catalog('ciudades', captureAny()),
    ).captured.single;
    expect(parents, {'estado': '01', 'municipio': '01', 'parroquia': '10'});
  });

  test('zonas postales solo con estado', () async {
    when(
      () => api.catalog('zonas-postales', any()),
    ).thenAnswer((_) async => []);

    await repository.postalZones(state: '01');

    final parents = verify(
      () => api.catalog('zonas-postales', captureAny()),
    ).captured.single;
    expect(parents, {'estado': '01'});
  });

  test('tipos de local agrega "No aplica" primero', () async {
    when(() => api.catalog('tipos-local', any())).thenAnswer(
      (_) async => const [
        CatalogEntryDto(codigo: '01', descripcion: 'APARTAMENTO'),
      ],
    );

    final result = await repository.premisesTypes();

    expect(result.valueOrNull, const [
      CatalogOption.premisesNotApplicable,
      CatalogOption(code: '01', label: 'APARTAMENTO'),
    ]);
  });

  test('no duplica "No aplica" si el backend empieza a mandarlo', () async {
    when(() => api.catalog('tipos-local', any())).thenAnswer(
      (_) async => const [
        CatalogEntryDto(codigo: '00', descripcion: 'NO APLICA'),
      ],
    );

    final result = await repository.premisesTypes();

    expect(result.valueOrNull, const [CatalogOption.premisesNotApplicable]);
  });

  test('cachea una consulta exitosa', () async {
    when(() => api.catalog('estados', any())).thenAnswer((_) async => []);

    await repository.states();
    await repository.states();

    verify(() => api.catalog('estados', any())).called(1);
  });

  test('no cachea una consulta fallida', () async {
    when(() => api.catalog('estados', any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/catalogos/estados'),
        type: DioExceptionType.connectionError,
      ),
    );

    final first = await repository.states();
    await repository.states();

    expect(first.failureOrNull, isA<NetworkFailure>());
    verify(() => api.catalog('estados', any())).called(2);
  });

  test('un JSON con otra forma es UnknownFailure, no un crash', () async {
    when(() => api.catalog('estados', any())).thenThrow(TypeError());

    final result = await repository.states();

    expect(result, isA<Error<List<CatalogOption>>>());
    expect(result.failureOrNull, isA<UnknownFailure>());
  });
}
