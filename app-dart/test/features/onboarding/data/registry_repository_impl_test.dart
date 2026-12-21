import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/registry_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

class _MockApi extends Mock implements InscriptionApi {}

void main() {
  late _MockApi api;

  setUp(() => api = _MockApi());

  test('busca por el RIF en mayusculas y sin espacios', () async {
    when(() => api.searchByPreviousRif('V178555509')).thenAnswer(
      (_) async => const PreregistrationSearchDto(
        yaInscrito: true,
        contribuyenteId: 32436195,
      ),
    );

    final result = await ApiRegistryRepository(
      api,
    ).searchByRif(' v178555509 ');

    expect(
      result.valueOrNull,
      const RegistryStatus.registered(taxpayerId: 32436195),
    );
  });

  test('un 400 del backend sale como Failure', () async {
    final request = RequestOptions(path: '/api/v1/inscripciones/busqueda');
    when(() => api.searchByPreviousRif(any())).thenThrow(
      DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 400),
        type: DioExceptionType.badResponse,
      ),
    );

    final result = await ApiRegistryRepository(api).searchByRif('V1');

    expect(result.failureOrNull, isA<Failure>());
  });

  test('la fuente de demo responde inscrito', () async {
    final result = await const FakeRegistryRepository(
      latency: Duration.zero,
    ).searchByRif('V000000010');

    expect(result.valueOrNull, isA<RegisteredTaxpayer>());
  });
}
