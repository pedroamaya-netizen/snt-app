import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/features/home/data/contributor_types_api.dart';
import 'package:seniat/features/home/data/contributor_types_source.dart';

class _MockApi extends Mock implements ContributorTypesApi {}

void main() {
  late _MockApi api;

  const table = [
    ContributorTypeDto(
      codigoTipoContribuyente: '00',
      descripcionTipoContribuyente: 'CONTRIBUYENTE ORDINARIO',
    ),
    ContributorTypeDto(
      codigoTipoContribuyente: '10',
      descripcionTipoContribuyente: 'CONTRIBUYENTE ESPECIAL',
    ),
  ];

  setUp(() => api = _MockApi());

  test('devuelve la descripcion del codigo y cachea la tabla', () async {
    when(api.contributorTypes).thenAnswer((_) async => table);
    final source = ApiContributorTypesSource(api);

    expect(await source.descriptionFor('10'), 'CONTRIBUYENTE ESPECIAL');
    expect(await source.descriptionFor('00'), 'CONTRIBUYENTE ORDINARIO');
    verify(api.contributorTypes).called(1);
  });

  test('codigo desconocido o catalogo caido: null, sin lanzar', () async {
    when(api.contributorTypes).thenThrow(
      DioException(requestOptions: RequestOptions(path: '/x')),
    );
    final source = ApiContributorTypesSource(api);

    expect(await source.descriptionFor('10'), isNull);
  });

  test('un error no se cachea', () async {
    var calls = 0;
    when(api.contributorTypes).thenAnswer((_) async {
      if (++calls == 1) {
        throw DioException(requestOptions: RequestOptions(path: '/x'));
      }
      return table;
    });
    final source = ApiContributorTypesSource(api);

    await source.descriptionFor('10');

    expect(await source.descriptionFor('10'), 'CONTRIBUYENTE ESPECIAL');
  });
}
