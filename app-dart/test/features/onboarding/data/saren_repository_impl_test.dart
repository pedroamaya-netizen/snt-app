import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/data/dtos/saren_dtos.dart';
import 'package:seniat/features/onboarding/data/saren_api.dart';
import 'package:seniat/features/onboarding/data/saren_repository_impl.dart';

class _MockApi extends Mock implements SarenApi {}

DioException _status(int statusCode) {
  final request = RequestOptions(path: '/api/saren/companies');
  return DioException(
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: statusCode),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  late _MockApi api;
  late ApiSarenRepository repository;

  setUp(() {
    api = _MockApi();
    repository = ApiSarenRepository(api);
  });

  test('consulta con el RIF en digitos y la letra aparte', () async {
    when(
      () => api.findCompany(rif: '500733780', letter: 'J'),
    ).thenAnswer(
      (_) async => const SarenCompanyResponseDto(
        data: SarenCompanyDto(
          denominacionm: 'SOLUCIONES TECH MEG 2627',
          rif: 'J-50073378-0',
        ),
      ),
    );

    final result = await repository.findCompany(
      letter: 'j',
      number: ' 500733780 ',
    );

    expect(result.valueOrNull?.profile.legalName, 'SOLUCIONES TECH MEG 2627');
  });

  test('un 404 dice que SAREN no tiene la empresa', () async {
    when(
      () => api.findCompany(
        rif: any(named: 'rif'),
        letter: any(named: 'letter'),
      ),
    ).thenThrow(_status(404));

    final result = await repository.findCompany(letter: 'J', number: '1');

    expect(result.failureOrNull, isA<NotFoundFailure>());
  });

  test('un 400 dice que el RIF no es valido', () async {
    when(
      () => api.findCompany(
        rif: any(named: 'rif'),
        letter: any(named: 'letter'),
      ),
    ).thenThrow(_status(400));

    final result = await repository.findCompany(letter: 'J', number: '1');

    expect(result.failureOrNull, isA<ValidationFailure>());
  });

  test('un 502 dice que SAREN no esta disponible', () async {
    when(
      () => api.findCompany(
        rif: any(named: 'rif'),
        letter: any(named: 'letter'),
      ),
    ).thenThrow(_status(502));

    final result = await repository.findCompany(letter: 'J', number: '1');

    final failure = result.failureOrNull;
    expect(failure, isA<ServerFailure>());
    expect(failure?.message, ApiSarenRepository.unavailableMessage);
  });

  test('una respuesta sin el formato esperado no revienta', () async {
    when(
      () => api.findCompany(
        rif: any(named: 'rif'),
        letter: any(named: 'letter'),
      ),
    ).thenThrow(TypeError());

    final result = await repository.findCompany(letter: 'J', number: '1');

    expect(result.failureOrNull, isA<UnknownFailure>());
  });

  group('FakeSarenRepository', () {
    const fake = FakeSarenRepository(latency: Duration.zero);

    test('encuentra la empresa de demo con sus personas', () async {
      final result = await fake.findCompany(
        letter: 'J',
        number:
            '${CompanyDemoSource.knownRifBody}'
            '${CompanyDemoSource.knownRifCheckDigit}',
      );

      final company = result.valueOrNull;
      expect(company?.profile, CompanyDemoSource.sarenCompany);
      expect(company?.people, isNotEmpty);
    });

    test('cualquier otro RIF no existe', () async {
      final result = await fake.findCompany(letter: 'J', number: '999999990');

      expect(result.failureOrNull, isA<NotFoundFailure>());
    });
  });
}
