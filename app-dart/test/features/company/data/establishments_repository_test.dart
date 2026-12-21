import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/fiscal_address_mapper.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';
import 'package:seniat/features/company/data/company_branches_api.dart';
import 'package:seniat/features/company/data/establishment_mapper.dart';
import 'package:seniat/features/company/data/establishments_repository_impl.dart';
import 'package:seniat/features/company/data/new_branch_request_dto.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';

import '../../../support/fake_address_catalogs.dart';

class _MockApi extends Mock implements TaxpayerUpdateApi {}

class _MockBranches extends Mock implements CompanyBranchesApi {}

/// Una sucursal completa, como la deja el formulario.
const _branch = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '01', label: 'EL RECREO'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1010', label: '1010'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: ' EL RECREO ',
  roadType: CatalogOption(code: '02', label: 'AVENIDA'),
  roadName: 'LIBERTADOR',
  buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
  buildingName: 'TORRE B',
  premisesType: CatalogOption(code: '03', label: 'OFICINA'),
  premisesName: 'OFICINA 4-B',
  reference: 'FRENTE A LA PLAZA',
);

/// Una fila de `addresses/me` con la forma del ejemplo de la documentacion.
Map<String, dynamic> _row({
  int id = 1182344,
  bool fiscal = true,
  String typeCode = '00',
  String typeDescription = 'DOMICILIO FISCAL',
  String city = 'CARACAS',
  String state = 'DISTRITO CAPITAL',
  String? reference = 'AL LADO DE LA PLAZA',
  String? phone = '02125551234',
  String? email = 'contacto@empresa.com',
}) => {
  'id': id,
  'fiscal': fiscal,
  'addressType': {'code': typeCode, 'description': typeDescription},
  'road': {'typeCode': '01', 'name': 'LIBERTADOR'},
  'building': {'typeCode': '04', 'name': 'TORRE NORTE'},
  'premises': {'typeCode': '01', 'name': 'OFICINA 4'},
  'sector': {'typeCode': '01', 'name': 'LAS MERCEDES'},
  'city': {'code': '001', 'description': city},
  'parish': {'code': '10', 'description': 'EL RECREO'},
  'municipality': {'code': '01', 'description': 'LIBERTADOR'},
  'state': {'code': '01', 'description': state},
  'reference': reference,
  'postalCode': '1010',
  'primaryPhone': phone,
  'email': email,
  'country': 'VE',
};

TaxpayerAddressDto _dto(Map<String, dynamic> json) =>
    TaxpayerAddressDto.fromJson(json);

const AddressTypeCatalogs _types = (
  roads: [CatalogOption(code: '01', label: 'AVENIDA')],
  buildings: [CatalogOption(code: '04', label: 'EDIFICIO')],
  premises: [CatalogOption(code: '01', label: 'OFICINA')],
  sectors: [CatalogOption(code: '01', label: 'URBANIZACION')],
);

Establishment _map(Map<String, dynamic> json) =>
    _dto(json).toEstablishment(types: _types, fallbackId: 'row-0');

DioException _dioError(int status, {Object? body}) {
  final options = RequestOptions(path: '/api/taxpayers/addresses/me');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data:
          body ??
          {
            'message':
                'El contribuyente solicitado no existe en nuestra Base de '
                'Datos.',
            'status': status,
          },
    ),
  );
  return exception.copyWith(error: mapDioException(exception));
}

void main() {
  group('EstablishmentMapper', () {
    test('el domicilio fiscal es la sede principal', () {
      expect(
        _map(_row()),
        const Establishment(
          id: '1182344',
          name: 'Sede principal',
          isMain: true,
          kind: 'Principal',
          address:
              'AVENIDA LIBERTADOR, EDIFICIO TORRE NORTE, OFICINA OFICINA 4, '
              'URBANIZACION LAS MERCEDES, EL RECREO, LIBERTADOR, CARACAS, '
              'DISTRITO CAPITAL, CP 1010',
          reference: 'AL LADO DE LA PLAZA',
          phone: '02125551234',
          email: 'contacto@empresa.com',
        ),
      );
    });

    test('la 02 es una sucursal con el nombre de su ciudad', () {
      final branch = _map(
        _row(
          id: 2,
          fiscal: false,
          typeCode: '02',
          typeDescription: 'SUCURSAL COMERCIAL',
          city: 'MARACAY',
          state: 'ARAGUA',
        ),
      );

      expect(branch.name, 'Sucursal, Maracay');
      expect(branch.kind, 'Sucursal');
      expect(branch.isMain, isFalse);
    });

    test('otro tipo usa su descripción del padrón', () {
      final depot = _map(
        _row(
          fiscal: false,
          typeCode: '05',
          typeDescription: 'DEPOSITO',
          city: 'PUERTO LA CRUZ',
        ),
      );

      expect(depot.kind, 'Deposito');
      expect(depot.name, 'Deposito, Puerto la Cruz');
    });

    test('sin tipo ni ciudad se llama Establecimiento', () {
      final json = _row(fiscal: false)
        ..remove('addressType')
        ..remove('city');

      expect(_map(json).name, 'Establecimiento');
    });

    test('los valores en blanco del padrón no se muestran', () {
      final establishment = _map(
        _row(reference: ' ', phone: '', email: null),
      );

      expect(establishment.reference, isNull);
      expect(establishment.phone, isNull);
      expect(establishment.email, isNull);
    });

    test('una fila sin id usa el de respaldo', () {
      expect(_map(_row()..remove('id')).id, 'row-0');
    });
  });

  group('ApiEstablishmentsRepository', () {
    late _MockApi api;
    late _MockBranches branches;
    late FakeAddressCatalogs catalogs;
    late ApiEstablishmentsRepository repository;

    setUpAll(() {
      registerFallbackValue(NewBranchRequestDto.from(_branch));
      registerFallbackValue(Options());
    });

    setUp(() {
      api = _MockApi();
      branches = _MockBranches();
      catalogs = FakeAddressCatalogs();
      repository = ApiEstablishmentsRepository(api, catalogs, branches);
    });

    Future<Failure> failure() async =>
        (await repository.establishments() as Error).failure;

    test(
      'la sede va primero y las sucursales en el orden del padrón',
      () async {
        when(() => api.addresses()).thenAnswer(
          (_) async => [
            _dto(
              _row(id: 3, fiscal: false, typeCode: '02', city: 'VALENCIA'),
            ),
            _dto(_row()),
            _dto(
              _row(id: 5, fiscal: false, typeCode: '02', city: 'MARACAY'),
            ),
          ],
        );

        final value =
            (await repository.establishments() as Success<List<Establishment>>)
                .value;

        expect(value.map((e) => e.name), [
          'Sede principal',
          'Sucursal, Valencia',
          'Sucursal, Maracay',
        ]);
        // Los tipos se traducen con los catalogos reales del formulario.
        expect(value.first.address, startsWith('CALLE LIBERTADOR, CASA'));
      },
    );

    test('sin direcciones es una lista vacía y no pide catálogos', () async {
      when(() => api.addresses()).thenAnswer((_) async => const []);

      final value =
          (await repository.establishments() as Success<List<Establishment>>)
              .value;

      expect(value, isEmpty);
      expect(catalogs.calls, isEmpty);
    });

    test('un error del padrón llega con su mensaje', () async {
      when(() => api.addresses()).thenThrow(_dioError(404));

      final result = await failure();

      expect(result, isA<NotFoundFailure>());
      expect(result.message, startsWith('El contribuyente solicitado'));
    });

    test('si falla un catálogo no muestra direcciones a medias', () async {
      when(() => api.addresses()).thenAnswer((_) async => [_dto(_row())]);
      catalogs.failing.add('tipos-vialidad');

      expect(await failure(), isA<NetworkFailure>());
    });

    test('una respuesta ilegible es un error de contrato', () async {
      when(() => api.addresses()).thenThrow(const FormatException('x'));

      final result = await failure();

      expect(result, isA<UnknownFailure>());
      expect(
        result.message,
        ApiEstablishmentsRepository.unexpectedResponseMessage,
      );
    });
  });

  group('addBranch', () {
    late _MockBranches branches;
    late ApiEstablishmentsRepository repository;

    setUpAll(() {
      registerFallbackValue(NewBranchRequestDto.from(_branch));
      registerFallbackValue(Options());
    });

    setUp(() {
      branches = _MockBranches();
      repository = ApiEstablishmentsRepository(
        _MockApi(),
        FakeAddressCatalogs(),
        branches,
      );
    });

    void whenAdd(Object Function() answer) => when(
      () => branches.addBranch(any(), any()),
    ).thenAnswer((_) async => answer());

    Future<Failure> failure() async =>
        (await repository.addBranch(_branch) as Error).failure;

    test('manda el cuerpo del contrato, sin reintento y con 40 s', () async {
      whenAdd(() => {'id': 4821377});

      final result = await repository.addBranch(
        _branch,
        phoneDigits: '02125551234',
      );

      expect(result, isA<Success<void>>());
      final captured = verify(
        () => branches.addBranch(captureAny(), captureAny()),
      ).captured;
      expect((captured[0] as NewBranchRequestDto).toJson(), {
        'tipoVialidad': '02',
        'nombreVialidad': 'LIBERTADOR',
        'tipoEdificacion': '01',
        'nombreEdificacion': 'TORRE B',
        'tipoLocal': '03',
        'nombreLocal': 'OFICINA 4-B',
        'tipoSector': '01',
        'nombreSector': 'EL RECREO',
        'estado': '01',
        'municipio': '01',
        'parroquia': '01',
        'ciudad': '001',
        'zonaPostal': '1010',
        'referencia': 'FRENTE A LA PLAZA',
        'telefonoPrincipal': '02125551234',
      });
      expect(
        (captured[1] as Options).receiveTimeout,
        const Duration(seconds: 40),
      );
    });

    test('un 403 dice que la cuenta no puede agregar sucursales', () async {
      when(() => branches.addBranch(any(), any())).thenThrow(
        _dioError(403, body: {'message': 'Solo la cuenta de la empresa...'}),
      );

      final result = await failure();

      expect(result, isA<UnauthorizedFailure>());
      expect(
        result.message,
        ApiEstablishmentsRepository.forbiddenBranchMessage,
      );
    });

    test('un 409 trae el texto del servicio', () async {
      when(() => branches.addBranch(any(), any())).thenThrow(
        _dioError(
          409,
          body: {
            'message':
                'La empresa ya tiene una sucursal con estos mismos '
                'datos.',
          },
        ),
      );

      expect((await failure()).message, startsWith('La empresa ya tiene'));
    });

    test('un 400 trae lo que falta', () async {
      when(() => branches.addBranch(any(), any())).thenThrow(
        _dioError(
          400,
          body: {'message': 'Debe indicar el tipo y el nombre del sector.'},
        ),
      );

      final result = await failure();

      expect(result, isA<ValidationFailure>());
      expect(result.message, 'Debe indicar el tipo y el nombre del sector.');
    });

    test(
      'un 503 trae el texto del servicio; un 5xx sin él, uno propio',
      () async {
        when(() => branches.addBranch(any(), any())).thenThrow(
          _dioError(
            503,
            body: {
              'message':
                  'Hay otro cambio en curso para esta empresa. Intente '
                  'de nuevo en unos segundos.',
            },
          ),
        );
        expect((await failure()).message, startsWith('Hay otro cambio'));

        when(
          () => branches.addBranch(any(), any()),
        ).thenThrow(_dioError(502, body: '<html>'));
        expect(
          (await failure()).message,
          ApiEstablishmentsRepository.branchServerMessage,
        );
      },
    );

    test('sin respuesta avisa que pudo quedar registrada', () async {
      final options = RequestOptions(path: '/api/taxpayers/companies/me');
      final timeout = DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
      when(
        () => branches.addBranch(any(), any()),
      ).thenThrow(timeout.copyWith(error: mapDioException(timeout)));

      final result = await failure();

      expect(result, isA<NetworkFailure>());
      expect(
        result.message,
        ApiEstablishmentsRepository.unconfirmedBranchMessage,
      );
    });
  });

  group('NewBranchRequestDto', () {
    test('un local que no aplica viaja como NO APLICA', () {
      final json = NewBranchRequestDto.from(
        _branch.copyWith(
          premisesType: CatalogOption.premisesNotApplicable,
          premisesName: '',
        ),
      ).toJson();

      expect(json['tipoLocal'], CatalogOption.premisesNotApplicable.code);
      expect(json['nombreLocal'], 'NO APLICA');
    });

    test('la referencia y el teléfono vacíos no viajan', () {
      final json = NewBranchRequestDto.from(
        _branch.copyWith(reference: '  '),
        phoneDigits: '',
      ).toJson();

      expect(json.containsKey('referencia'), isFalse);
      expect(json.containsKey('telefonoPrincipal'), isFalse);
    });
  });

  test('la demo trae la sede, la sucursal y las que se agreguen', () async {
    final demo = DemoEstablishmentsRepository(latency: Duration.zero);
    await demo.addBranch(_branch, phoneDigits: '02125551234');

    final result = await demo.establishments();

    final value = (result as Success<List<Establishment>>).value;
    expect(value.map((e) => e.kind), ['Principal', 'Sucursal', 'Sucursal']);
    expect(value.last.name, 'Sucursal, CARACAS');
    expect(value.last.phone, '02125551234');
  });
}
