import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';

import '../../support/fake_address_catalogs.dart';

class _MockApi extends Mock implements TaxpayerUpdateApi {}

class _MockProfile extends Mock implements TaxpayerProfileSource {}

/// Fila del domicilio fiscal tal como la devolvio dev el 2026-10-01.
const _fiscalRowJson = <String, dynamic>{
  'id': 24406676,
  'fiscal': true,
  'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
  'road': {'typeCode': '02', 'name': 'LIBERTADOR'},
  'reference': 'AL LADO DE LA PLAZA',
  'postalCode': '1010',
  'primaryPhone': '02125551234',
  'secondaryPhone': '0416-5371047',
  'email': 'NO INDICA',
  'webPage': 'www.empresa.com',
  'country': 'VE',
};

const _address = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'EL VALLE'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1010', label: '1010'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACIÓN'),
  sectorName: ' LAS MERCEDES ',
  roadType: CatalogOption(code: '02', label: 'AVENIDA'),
  roadName: 'LIBERTADOR',
  buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
  buildingName: 'TORRE SUR',
  premisesType: CatalogOption(code: '03', label: 'OFICINA'),
  premisesName: 'PISO 4',
  reference: 'AL LADO DE LA PLAZA',
);

DioException _http(int statusCode, {String path = '/api/taxpayers'}) {
  final options = RequestOptions(path: path);
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: {'message': 'mensaje del servidor sin acentos', 'status': 400},
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UpdateFiscalAddressRequestDto(
        stateCode: '',
        municipalityCode: '',
        parishCode: '',
        cityCode: '',
      ),
    );
  });

  late _MockApi api;
  late _MockProfile profile;
  late FakeAddressCatalogs catalogs;
  late ApiTaxpayerUpdateRepository repository;

  setUp(() {
    api = _MockApi();
    profile = _MockProfile();
    catalogs = FakeAddressCatalogs();
    repository = ApiTaxpayerUpdateRepository(api, profile, catalogs);
  });

  final savedRow = TaxpayerAddressDto.fromJson(_fiscalRowJson);

  group('DTOs', () {
    test('la fila del padron se lee tolerando lo que falte', () {
      expect(savedRow.fiscal, isTrue);
      expect(savedRow.webPage, 'www.empresa.com');
      expect(savedRow.secondaryPhone, '0416-5371047');
      expect(savedRow.fax, isNull);
      expect(
        savedRow.version,
        isNull,
        reason: 'dev no devuelve version (verificado el 2026-10-01)',
      );

      final empty = TaxpayerAddressDto.fromJson(const {});
      expect(empty.fiscal, isFalse);
    });

    test('la version llega y se devuelve tal cual, sea del tipo que sea', () {
      final row = TaxpayerAddressDto.fromJson(const {'version': 'a1b2'});
      expect(row.version, 'a1b2');
    });

    test('el cuerpo de escritura omite lo vacio', () {
      const body = UpdateFiscalAddressRequestDto(
        stateCode: '01',
        municipalityCode: '01',
        parishCode: '03',
        cityCode: '001',
        roadName: ' ',
      );

      expect(body.toJson().containsKey('roadName'), isFalse);
    });
  });

  group('updateFiscalAddress', () {
    test('manda los codigos del catalogo y conserva la pagina web', () async {
      when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
      when(
        () => api.updateFiscalAddress(any()),
      ).thenAnswer((_) async => savedRow);

      final result = await repository.updateFiscalAddress(_address);

      expect(result, isA<Success<void>>());
      final body =
          verify(() => api.updateFiscalAddress(captureAny())).captured.single
              as UpdateFiscalAddressRequestDto;
      // Es el mismo cuerpo que se mando a mano contra dev el 2026-10-01 y
      // respondio 200.
      expect(body.toJson(), {
        'stateCode': '01',
        'municipalityCode': '01',
        'parishCode': '10',
        'cityCode': '001',
        'roadTypeCode': '02',
        'roadName': 'LIBERTADOR',
        'buildingTypeCode': '01',
        'buildingName': 'TORRE SUR',
        'premisesTypeCode': '03',
        'premisesName': 'PISO 4',
        'sectorTypeCode': '01',
        'sectorName': 'LAS MERCEDES',
        'reference': 'AL LADO DE LA PLAZA',
        'postalCode': '1010',
        'webPage': 'www.empresa.com',
      });
      verify(profile.invalidate).called(1);
    });

    test('reenvia la version si la lectura la trajo', () async {
      when(() => api.addresses()).thenAnswer(
        (_) async => [
          TaxpayerAddressDto.fromJson(const {'fiscal': true, 'version': 'h1'}),
        ],
      );
      when(
        () => api.updateFiscalAddress(any()),
      ).thenAnswer((_) async => savedRow);

      await repository.updateFiscalAddress(_address);

      final body =
          verify(() => api.updateFiscalAddress(captureAny())).captured.single
              as UpdateFiscalAddressRequestDto;
      expect(body.toJson()['version'], 'h1');
    });

    test('"No aplica" no manda nombre de local', () async {
      when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
      when(
        () => api.updateFiscalAddress(any()),
      ).thenAnswer((_) async => savedRow);

      await repository.updateFiscalAddress(
        _address.copyWith(premisesType: CatalogOption.premisesNotApplicable),
      );

      final body =
          verify(() => api.updateFiscalAddress(captureAny())).captured.single
              as UpdateFiscalAddressRequestDto;
      expect(body.toJson()['premisesTypeCode'], '00');
      expect(body.toJson().containsKey('premisesName'), isFalse);
    });

    test('sin los cuatro codigos geograficos no sale a la red', () async {
      final result = await repository.updateFiscalAddress(
        _address.copyWith(parish: null),
      );

      expect(
        result.failureOrNull?.message,
        ApiTaxpayerUpdateRepository.incompleteAddressMessage,
      );
      verifyNever(() => api.addresses());
    });

    test('si la lectura falla no escribe: borraria la pagina web', () async {
      when(() => api.addresses()).thenThrow(_http(500));

      final result = await repository.updateFiscalAddress(_address);

      expect(result.failureOrNull, isA<ServerFailure>());
      verifyNever(() => api.updateFiscalAddress(any()));
    });

    test('un 403 explica que la cuenta no puede modificar', () async {
      // El autorizado por internet lee, pero no escribe.
      when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
      when(() => api.updateFiscalAddress(any())).thenThrow(_http(403));

      final result = await repository.updateFiscalAddress(_address);

      expect(
        result.failureOrNull?.message,
        ApiTaxpayerUpdateRepository.forbiddenMessage,
      );
    });

    test('el 403 sin firmante explica que no se pudo identificar quien '
        'cambia, no que la cuenta no puede', () async {
      final options = RequestOptions(path: '/api/taxpayers/addresses/me');
      when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
      when(() => api.updateFiscalAddress(any())).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 403,
            data: {
              'message': 'No se pudo determinar quien realiza el cambio.',
              'status': 403,
              'code': 'TAXPAYER_ADDRESS_SIGNER_UNKNOWN',
            },
          ),
        ),
      );

      final result = await repository.updateFiscalAddress(_address);

      expect(
        result.failureOrNull?.message,
        ApiTaxpayerUpdateRepository.signerUnknownMessage,
      );
    });

    test('el code de la ventana de 48 horas decide aunque falte '
        'retryAvailableAt', () async {
      const message = 'Ya actualizó sus datos recientemente.';
      final options = RequestOptions(path: '/api/taxpayers/addresses/me');
      when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
      when(() => api.updateFiscalAddress(any())).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 409,
            data: {
              'message': message,
              'status': 409,
              'code': 'TAXPAYER_UPDATE_COOLDOWN',
            },
          ),
        ),
      );

      final result = await repository.updateFiscalAddress(_address);

      expect(result.failureOrNull, isA<RateLimitedFailure>());
      expect(result.failureOrNull?.message, message);
    });

    test('un 409 explica que el domicilio cambio en el medio', () async {
      when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
      when(() => api.updateFiscalAddress(any())).thenThrow(_http(409));

      final result = await repository.updateFiscalAddress(_address);

      expect(
        result.failureOrNull?.message,
        ApiTaxpayerUpdateRepository.conflictMessage,
      );
    });

    test('el 409 de la ventana de 48 horas muestra su fecha', () async {
      // tax-payer bloquea otra actualizacion por 48 h desde 2026-11-06. Su
      // 409 trae `retryAvailableAt` y un texto con la fecha; no es el de la
      // fila que cambio en el medio.
      const message =
          'Ya actualizó sus datos recientemente. Podrá modificarlos '
          'nuevamente a partir del 13/11/2026 a las 10:15 a. m.';
      final options = RequestOptions(path: '/api/taxpayers/addresses/me');
      when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
      when(() => api.updateFiscalAddress(any())).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: 409,
            data: {
              'message': message,
              'status': 409,
              'retryAvailableAt': '2026-11-13T10:15:30-04:00',
            },
          ),
        ),
      );

      final result = await repository.updateFiscalAddress(_address);

      // Una espera del servidor, no un dato mal escrito: quien la recibe
      // sabe que reintentar no sirve.
      expect(result.failureOrNull, isA<RateLimitedFailure>());
      expect(result.failureOrNull?.message, message);
    });

    test(
      'una respuesta que no encaja no crashea y descarta la cache',
      () async {
        // La escritura pudo haberse hecho: el perfil cacheado ya no sirve.
        when(() => api.addresses()).thenAnswer((_) async => [savedRow]);
        when(() => api.updateFiscalAddress(any())).thenThrow(TypeError());

        final result = await repository.updateFiscalAddress(_address);

        expect(result.failureOrNull, isA<UnknownFailure>());
        verify(profile.invalidate).called(1);
      },
    );
  });

  group('fiscalAddress', () {
    const fiscalRow = <String, dynamic>{
      'id': 24406676,
      'fiscal': true,
      'state': {'code': '01', 'description': 'DISTRITO CAPITAL'},
      'road': {'typeCode': '01', 'name': '9 CORTA'},
      'building': {'typeCode': '04', 'name': 'MI CASA'},
      'premises': {'typeCode': '00', 'name': 'NO APLICA'},
      'sector': {'typeCode': '01', 'name': 'EL PARAISO'},
      'reference': 'AL LADO DE LA PLAZA',
    };

    test('lee la fila fiscal y traduce los tipos con los catalogos', () async {
      when(api.addresses).thenAnswer(
        (_) async => [
          TaxpayerAddressDto.fromJson(const {
            'id': 1,
            'road': {'typeCode': '01', 'name': 'SUCURSAL'},
          }),
          TaxpayerAddressDto.fromJson(fiscalRow),
        ],
      );

      final address = (await repository.fiscalAddress()).valueOrNull;

      expect(
        address?.state,
        const CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
      );
      expect(
        address?.roadType,
        const CatalogOption(code: '01', label: 'CALLE'),
      );
      expect(address?.roadName, '9 CORTA');
      expect(
        address?.buildingType,
        const CatalogOption(code: '04', label: 'CASA'),
      );
      expect(address?.premisesType, CatalogOption.premisesNotApplicable);
      expect(
        address?.sectorType,
        const CatalogOption(code: '01', label: 'URBANIZACION'),
      );
      expect(address?.reference, 'AL LADO DE LA PLAZA');
      verifyNever(() => api.updateFiscalAddress(any()));
    });

    test('sin domicilio fiscal devuelve null, no un error', () async {
      when(api.addresses).thenAnswer(
        (_) async => [
          TaxpayerAddressDto.fromJson(const {'id': 1}),
        ],
      );

      final result = await repository.fiscalAddress();

      expect(result, isA<Success<FiscalAddress?>>());
      expect(result.valueOrNull, isNull);
      expect(catalogs.calls, isEmpty);
    });

    test('si la lectura falla no pide catalogos', () async {
      when(api.addresses).thenThrow(_http(500));

      final result = await repository.fiscalAddress();

      expect(result.failureOrNull, isNotNull);
      expect(catalogs.calls, isEmpty);
    });

    test(
      'si falla un catalogo de tipos no muestra el domicilio a medias',
      () async {
        when(
          api.addresses,
        ).thenAnswer((_) async => [TaxpayerAddressDto.fromJson(fiscalRow)]);
        catalogs.failing.add('tipos-edificacion');

        final result = await repository.fiscalAddress();

        expect(result.failureOrNull, isA<NetworkFailure>());
      },
    );
  });

  test('la demo responde bien sin llamar a nadie', () async {
    const demo = DemoTaxpayerUpdateRepository(latency: Duration.zero);

    expect(await demo.updateFiscalAddress(_address), isA<Success<void>>());
    expect(
      (await demo.fiscalAddress()).valueOrNull,
      DemoTaxpayerUpdateRepository.demoAddress,
    );
    expect(DemoTaxpayerUpdateRepository.demoAddress.hasRequiredFields, isTrue);
  });
}
