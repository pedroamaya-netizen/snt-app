import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/data/corporate_record_api.dart';
import 'package:seniat/features/company/data/corporate_record_dto.dart';
import 'package:seniat/features/company/data/corporate_record_repository_impl.dart';
import 'package:seniat/features/company/domain/entities/corporate_record.dart';

class _MockApi extends Mock implements CorporateRecordApi {}

/// El ejemplo de la guia con [changes] encima.
Map<String, dynamic> _json(Map<String, dynamic> changes) => {
  ...DemoCorporateRecordRepository.example,
  ...changes,
};

CorporateRecord _record(Map<String, dynamic> changes) =>
    CorporateRecordDto.fromJson(_json(changes)).toRecord();

DioException _error(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/corporate-record');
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
    test('el ejemplo de la guia queda listo para mostrar', () {
      expect(
        _record(const {}),
        const CorporateRecord(
          legalName: 'INVERSIONES EL SOL C.A.',
          taxId: 'J123456789',
          companyType: 'COMPAÑIA ANONIMA',
          registryOffice: 'REGISTRO MERCANTIL PRIMERO',
          volumeAndNumber: '12-A, número 34',
          registeredOn: '09/03/2015',
          fiscalAddress:
              'AV. PRINCIPAL, EDIF. SOL, PISO 2, SABANA GRANDE, EL RECREO, '
              'LIBERTADOR, CARACAS, DISTRITO CAPITAL, CP 1050',
          mainActivity: 'VENTA AL POR MENOR (CIIU 4711)',
          fiscalYear: '1 de enero al 31 de diciembre',
          adscriptionOffice: 'SECTOR CARACAS',
          subscribedCapital: 'Bs. 19.515,00',
        ),
      );
    });

    test('sin capital de SAREN, el capital queda en null', () {
      final record = _record(const {
        'subscribedCapital': null,
        'subscribedCapitalAvailable': false,
      });

      expect(record.subscribedCapital, isNull);
      expect(record.legalName, 'INVERSIONES EL SOL C.A.');
    });

    test('un capital que llega sin la bandera no se muestra', () {
      expect(
        _record(const {'subscribedCapitalAvailable': false}).subscribedCapital,
        isNull,
      );
    });

    test('el capital se muestra en bolivares con miles y centimos', () {
      expect(capitalText('19515.00'), 'Bs. 19.515,00');
      expect(capitalText('1234567.5'), 'Bs. 1.234.567,50');
      expect(capitalText('50000'), 'Bs. 50.000,00');
      expect(capitalText('0.10'), 'Bs. 0,10');
    });

    test('un capital con otra forma se muestra tal cual', () {
      expect(capitalText('19.515,00'), '19.515,00');
      expect(capitalText(' '), isNull);
      expect(capitalText(null), isNull);
    });

    test('los grupos nulos quedan en null', () {
      final record = _record(const {
        'fiscalAddress': null,
        'economicActivity': null,
        'fiscalYear': null,
      });

      expect(record.fiscalAddress, isNull);
      expect(record.mainActivity, isNull);
      expect(record.fiscalYear, isNull);
    });

    test('un texto en blanco del padron es un dato ausente', () {
      final record = _record(const {
        'legalName': '   ',
        'companyType': '',
        'volume': ' ',
        'number': null,
        'incorporationDate': null,
      });

      expect(record.legalName, isNull);
      expect(record.companyType, isNull);
      expect(record.volumeAndNumber, isNull);
      expect(record.registeredOn, isNull);
    });

    test('el domicilio salta las partes vacias', () {
      final record = _record(const {
        'fiscalAddress': {
          'state': 'ARAGUA',
          'municipality': null,
          'parish': ' ',
          'city': 'MARACAY',
          'road': 'CALLE 5',
          'building': null,
          'premises': null,
          'sector': null,
          'reference': 'FRENTE A LA PLAZA',
          'postalCode': null,
        },
      });

      expect(record.fiscalAddress, 'CALLE 5, MARACAY, ARAGUA');
    });

    test('un domicilio sin ninguna parte queda en null', () {
      final record = _record(const {'fiscalAddress': <String, dynamic>{}});

      expect(record.fiscalAddress, isNull);
    });

    test('tomo y numero, por separado', () {
      expect(volumeAndNumberText('12-A', null), '12-A');
      expect(volumeAndNumberText(null, '34'), 'Número 34');
    });

    test('una fecha con otra forma se muestra tal cual', () {
      expect(isoDateText('09/03/2015'), '09/03/2015');
    });

    test('el ejercicio que cierra en febrero empieza el 1 de marzo', () {
      final record = _record(const {
        'fiscalYear': {
          'startDay': 1,
          'startMonth': 3,
          'endDay': 28,
          'endMonth': 2,
        },
      });

      expect(record.fiscalYear, '1 de marzo al 28 de febrero');
    });

    test('un ejercicio con un mes que no existe no se inventa', () {
      final record = _record(const {
        'fiscalYear': {
          'startDay': 1,
          'startMonth': 13,
          'endDay': 31,
          'endMonth': 12,
        },
      });

      expect(record.fiscalYear, isNull);
    });

    test('la actividad sin descripcion muestra solo el CIIU', () {
      const activity = CorporateActivityDto(code: '4711');

      expect(activity.text(), 'CIIU 4711');
    });
  });

  group('ApiCorporateRecordRepository', () {
    late _MockApi api;
    late ApiCorporateRecordRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiCorporateRecordRepository(api);
    });

    test('devuelve el expediente', () async {
      when(
        () => api.record(),
      ).thenAnswer((_) async => DemoCorporateRecordRepository.example);

      final result = await repository.record();

      expect(
        (result as Success<CorporateRecord>).value.legalName,
        'INVERSIONES EL SOL C.A.',
      );
    });

    test(
      'el 403 llega con el texto que orienta a entrar a la empresa',
      () async {
        when(() => api.record()).thenThrow(
          _error(403, const {
            'message':
                'No tiene acceso al expediente de esta empresa. Para '
                'consultarlo, ingrese a la empresa desde su cuenta.',
            'status': 403,
            'error': 'Acceso denegado',
          }),
        );

        final failure = (await repository.record()).failureOrNull;

        expect(failure, isA<UnauthorizedFailure>());
        expect(
          failure!.message,
          'No tiene acceso al expediente de esta empresa. Para consultarlo, '
          'ingrese a la empresa desde su cuenta.',
        );
      },
    );

    test('el 404 de una sesion cambiada es NotFoundFailure', () async {
      when(() => api.record()).thenThrow(
        _error(404, const {
          'message':
              'El contribuyente solicitado no existe en nuestra Base de '
              'Datos.',
          'status': 404,
        }),
      );

      expect((await repository.record()).failureOrNull, isA<NotFoundFailure>());
    });

    test('el 500 del padron es ServerFailure', () async {
      when(() => api.record()).thenThrow(
        _error(500, const {
          'message':
              'Ocurrio un error al consultar al contribuyente solicitado.',
          'status': 500,
        }),
      );

      expect((await repository.record()).failureOrNull, isA<ServerFailure>());
    });

    test('un JSON con otra forma es UnknownFailure', () async {
      when(() => api.record()).thenAnswer((_) async => <String>['mal']);

      expect((await repository.record()).failureOrNull, isA<UnknownFailure>());
    });
  });
}
