import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/data/api_process_address_repository.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

import '../../../support/fake_address_catalogs.dart';

class _MockApi extends Mock implements ReactivationApi {}

DioException _error(int status, String message, String code) {
  final options = RequestOptions(path: '/api/onboarding/process/address');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {'message': message, 'status': status, 'code': code},
    ),
  );
}

const _address = FiscalAddress(
  state: CatalogOption(code: '15', label: 'MIRANDA'),
  municipality: CatalogOption(code: '07', label: 'CHACAO'),
  parish: CatalogOption(code: '10', label: 'P'),
  city: CatalogOption(code: '001', label: 'C'),
  postalZone: CatalogOption(code: '1060', label: '1060'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'Los Palos Grandes',
  roadType: CatalogOption(code: '01', label: 'CALLE'),
  roadName: 'Miranda',
  buildingType: CatalogOption(code: '04', label: 'CASA'),
  buildingName: 'Quinta Ejemplo',
  premisesType: CatalogOption.premisesNotApplicable,
  reference: 'Plaza',
);

void main() {
  late _MockApi api;
  late FakeAddressCatalogs catalogs;
  late ApiProcessAddressRepository repository;

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() {
    api = _MockApi();
    catalogs = FakeAddressCatalogs();
    repository = ApiProcessAddressRepository(api, catalogs);
  });

  group('load', () {
    test('get null direccion is no address', () async {
      when(() => api.address(any())).thenAnswer(
        (_) async => {'direccion': null},
      );

      final reply = await repository.load('token-1');

      expect(reply, isA<RecoveryOk<FiscalAddress?>>());
      expect((reply as RecoveryOk<FiscalAddress?>).value, isNull);
      verify(() => api.address('token-1')).called(1);
    });

    test('resolves the codes with the catalogs', () async {
      when(() => api.address(any())).thenAnswer(
        (_) async => {
          'direccion': {
            'tipoVialidad': '01',
            'nombreVialidad': 'MIRANDA',
            'estado': '15',
            'municipio': '07',
            'parroquia': '10',
            'ciudad': '001',
          },
        },
      );

      final address =
          ((await repository.load('t')) as RecoveryOk<FiscalAddress?>).value;

      expect(address?.state?.label, 'MIRANDA');
      expect(address?.roadType?.label, 'CALLE');
      expect(address?.roadName, 'MIRANDA');
    });

    test('a catalog failure leaves the form empty', () async {
      catalogs.failing.add('estados');
      when(() => api.address(any())).thenAnswer(
        (_) async => {
          'direccion': {'estado': '15'},
        },
      );

      final reply = await repository.load('t');

      expect((reply as RecoveryOk<FiscalAddress?>).value, isNull);
    });

    test('expired session is sessionExpired', () async {
      when(() => api.address(any())).thenThrow(
        _error(
          400,
          'La inscripción no es válida o ya venció. Comience de nuevo.',
          'ONBOARDING_SESSION_INVALID',
        ),
      );

      expect(
        await repository.load('t'),
        isA<RecoveryRejected<FiscalAddress?>>().having(
          (r) => r.reason,
          'reason',
          RecoveryRejection.sessionExpired,
        ),
      );
    });
  });

  group('save', () {
    test('put sends direccion without piso', () async {
      when(() => api.saveAddress(any(), any())).thenAnswer(
        (_) async => {'direccion': <String, Object?>{}},
      );

      final reply = await repository.save(
        sessionToken: 'token-1',
        address: _address,
      );

      expect(reply, isA<RecoveryOk<void>>());
      final captured = verify(
        () => api.saveAddress(captureAny(), captureAny()),
      ).captured;
      final body = captured.first as Map<String, dynamic>;
      expect(body['sessionToken'], 'token-1');
      final direccion = body['direccion'] as Map<String, Object?>;
      expect(direccion['fiscal'], isTrue);
      expect(direccion['tipoDireccion'], '00');
      expect(direccion['estado'], '15');
      expect(direccion['nombreVialidad'], 'MIRANDA');
      expect(direccion['nombreEdificacion'], 'QUINTA EJEMPLO');
      expect(direccion.containsKey('piso'), isFalse);
      expect(direccion.containsKey('etiquetaPiso'), isFalse);
      expect(direccion.containsKey('telefonoPrincipal'), isFalse);
      expect(
        (captured.last as Options).receiveTimeout,
        ApiProcessAddressRepository.saveTimeout,
      );
    });

    test('address rejection shows the server message', () async {
      const message = 'Indique el tipo de edificación.';
      when(() => api.saveAddress(any(), any())).thenThrow(
        _error(400, message, 'ONBOARDING_ADDRESS_INVALID'),
      );

      expect(
        await repository.save(sessionToken: 't', address: _address),
        isA<RecoveryRejected<void>>()
            .having(
              (r) => r.reason,
              'reason',
              RecoveryRejection.addressRejected,
            )
            .having((r) => r.message, 'message', message),
      );
    });

    test('a 503 retry keeps the server message', () async {
      const message = 'No pudimos guardar su domicilio. Intente de nuevo.';
      when(() => api.saveAddress(any(), any())).thenThrow(
        _error(503, message, 'ONBOARDING_ADDRESS_RETRY'),
      );

      expect(
        await repository.save(sessionToken: 't', address: _address),
        isA<RecoveryRejected<void>>()
            .having(
              (r) => r.reason,
              'reason',
              RecoveryRejection.addressRejected,
            )
            .having((r) => r.message, 'message', message),
      );
    });
  });
}
