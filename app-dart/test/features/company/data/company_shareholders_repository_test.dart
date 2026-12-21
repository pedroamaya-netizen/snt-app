import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/data/company_shareholders_api.dart';
import 'package:seniat/features/company/data/company_shareholders_dto.dart';
import 'package:seniat/features/company/data/company_shareholders_repository_impl.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';

class _MockApi extends Mock implements CompanyShareholdersApi {}

const _path = '/api/taxpayers/companies/me/shareholders';

/// El `DioException` que deja el `ErrorInterceptor`, con el `Failure` ya
/// adjunto, para el cuerpo y el estado dados.
DioException _dioError(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: _path);
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: body,
    ),
  );
  return exception.copyWith(error: mapDioException(exception));
}

void main() {
  group('mapeo', () {
    test('el ejemplo de la guia: nombre, cedula enmascarada y relacion', () {
      final shareholders = CompanyShareholdersDto.fromJson(
        DemoCompanyShareholdersRepository.example,
      ).toEntity();

      expect(
        shareholders,
        const CompanyShareholders(
          people: [
            CompanyRelatedPerson(
              name: 'ANA PEREZ',
              document: 'V-12***678',
              relation: 'Accionista',
            ),
            CompanyRelatedPerson(
              name: 'LUIS GOMEZ',
              document: 'E-87***432',
              relation: 'Presidente',
            ),
          ],
        ),
      );
      expect(shareholders.inRegistry, isTrue);
    });

    test('la participacion pasa cuando llega', () {
      const dto = CompanyShareholderDto(
        tipoDocumento: 'V',
        documento: '12345678',
        nombre: 'ANA',
        porcentajeAccionario: 40,
      );

      expect(dto.toPerson()?.shareholding, 40);
    });

    test('una empresa vinculada va con su documento completo', () {
      const dto = CompanyShareholderDto(
        tipoDocumento: 'j',
        documento: '00000005-1',
        nombre: 'HOLDING  SOCIA C.A',
        tipoRelacion: 'SOCIO',
      );

      expect(
        dto.toPerson(),
        const CompanyRelatedPerson(
          name: 'HOLDING SOCIA C.A',
          document: 'J-000000051',
          relation: 'Accionista',
        ),
      );
    });

    test('una cedula corta no se enmascara a medias', () {
      const dto = CompanyShareholderDto(
        tipoDocumento: 'V',
        documento: '12345',
        nombre: 'ANA',
      );

      expect(dto.toPerson()?.document, 'V-12345');
    });

    test('sin relacion es «Relacionado»; sin nombre, el documento', () {
      const dto = CompanyShareholderDto(
        tipoDocumento: 'V',
        documento: '12345678',
        tipoRelacion: ' ',
      );

      expect(
        dto.toPerson(),
        const CompanyRelatedPerson(
          name: 'V-12***678',
          document: 'V-12***678',
          relation: 'Relacionado',
        ),
      );
    });

    test('se descartan las personas vacias y lo que no es objeto', () {
      final shareholders = CompanyShareholdersDto.fromJson(const {
        'personas': [
          {'tipoRelacion': 'Accionista'},
          'no es un objeto',
          {
            'nombre': 7,
            'documento': '12345678',
            'porcentajeAccionario': 'mucho',
          },
        ],
      }).toEntity();

      expect(shareholders.people, const [
        CompanyRelatedPerson(
          name: '12345678',
          document: '12345678',
          relation: 'Relacionado',
        ),
      ]);
    });

    test('sin personas es una lista vacia', () {
      final shareholders = CompanyShareholdersDto.fromJson(const {
        'personas': <Object>[],
      }).toEntity();

      expect(shareholders.people, isEmpty);
      expect(shareholders.inRegistry, isTrue);
    });
  });

  group('ApiCompanyShareholdersRepository', () {
    late _MockApi api;
    late ApiCompanyShareholdersRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiCompanyShareholdersRepository(api);
    });

    test('lee la lista', () async {
      when(
        api.shareholders,
      ).thenAnswer((_) async => DemoCompanyShareholdersRepository.example);

      final result = await repository.load();

      expect(
        (result as Success<CompanyShareholders>).value.people,
        hasLength(2),
      );
    });

    test('el 404 del SAREN es una empresa que no esta ahi', () async {
      when(api.shareholders).thenThrow(
        _dioError(404, const {
          'message': 'La empresa no aparece registrada en el SAREN.',
          'status': 404,
          'code': 'COMPANY_SHAREHOLDERS_NOT_FOUND',
        }),
      );

      final result = await repository.load();

      expect(
        (result as Success<CompanyShareholders>).value,
        CompanyShareholders.notInRegistry,
      );
    });

    test('el otro 404 sigue siendo un error', () async {
      when(api.shareholders).thenThrow(
        _dioError(404, const {
          'message': 'El contribuyente solicitado no existe.',
          'status': 404,
          'code': 'TAXPAYER_NOT_FOUND',
        }),
      );

      final result = await repository.load();

      final failure = (result as Error<CompanyShareholders>).failure;
      expect(failure, isA<NotFoundFailure>());
      expect(failure.code, 'TAXPAYER_NOT_FOUND');
    });

    test('el 503 llega con el texto del servicio', () async {
      when(api.shareholders).thenThrow(
        _dioError(503, const {
          'message': 'No se pudo consultar los accionistas en el SAREN.',
          'status': 503,
          'code': 'COMPANY_SHAREHOLDERS_UNAVAILABLE',
        }),
      );

      final result = await repository.load();

      final failure = (result as Error<CompanyShareholders>).failure;
      expect(failure.code, 'COMPANY_SHAREHOLDERS_UNAVAILABLE');
    });

    test('un JSON con otra forma es UnknownFailure', () async {
      when(api.shareholders).thenAnswer((_) async => <Object>[]);

      final result = await repository.load();

      expect(
        (result as Error<CompanyShareholders>).failure,
        isA<UnknownFailure>(),
      );
    });
  });

  test('la demo devuelve el ejemplo de la guia', () async {
    final result = await const DemoCompanyShareholdersRepository(
      latency: Duration.zero,
    ).load();

    expect(
      (result as Success<CompanyShareholders>).value.people.map((p) => p.name),
      ['ANA PEREZ', 'LUIS GOMEZ'],
    );
  });
}
