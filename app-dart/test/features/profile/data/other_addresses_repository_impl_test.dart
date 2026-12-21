import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/profile/data/other_addresses_repository_impl.dart';
import 'package:seniat/features/profile/domain/other_address.dart';

import '../../../support/fake_address_catalogs.dart';

class _MockApi extends Mock implements TaxpayerUpdateApi {}

class _MockProfile extends Mock implements TaxpayerProfileSource {}

Map<String, dynamic> _row(
  int id,
  String typeCode,
  String typeDescription, {
  bool fiscal = false,
  String? webPage,
}) => {
  'id': id,
  'fiscal': fiscal,
  'addressType': {'code': typeCode, 'description': typeDescription},
  'state': {'code': '01', 'description': 'DISTRITO CAPITAL'},
  'municipality': {'code': '01', 'description': 'LIBERTADOR'},
  'parish': {'code': '10', 'description': 'EL VALLE'},
  'city': {'code': '001', 'description': 'CARACAS'},
  'road': {'typeCode': '02', 'name': 'CALLE $id'},
  'postalCode': '1010',
  'webPage': ?webPage,
};

/// Lo que devuelve `GET addresses/me`: el fiscal, dos sucursales, una de
/// notificacion y una de un tipo que la app no administra.
final List<TaxpayerAddressDto> _rows = [
  _row(10, '00', 'DOMICILIO FISCAL', fiscal: true),
  _row(11, '02', 'SUCURSAL COMERCIAL', webPage: 'www.tienda.com'),
  _row(12, '02', 'SUCURSAL COMERCIAL'),
  _row(13, '91', 'DIRECCION DE NOTIFICACION FISICA'),
  _row(14, '06', 'OFICINA ADMINISTRATIVA'),
].map(TaxpayerAddressDto.fromJson).toList();

const _address = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'EL VALLE'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1010', label: '1010'),
  roadType: CatalogOption(code: '02', label: 'AVENIDA'),
  roadName: ' LIBERTADOR ',
  reference: 'FRENTE A LA PLAZA',
);

DioException _rejected(int status, String code) {
  final options = RequestOptions(path: '/api/taxpayers/addresses/me/others');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: {'message': 'texto del servidor', 'status': status, 'code': code},
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const OtherAddressRequestDto(
        addressTypeCode: '',
        location: UpdateFiscalAddressRequestDto(
          stateCode: '',
          municipalityCode: '',
          parishCode: '',
          cityCode: '',
        ),
      ),
    );
  });

  late _MockApi api;
  late _MockProfile profile;
  late FakeAddressCatalogs catalogs;
  late ApiOtherAddressesRepository repository;

  setUp(() {
    api = _MockApi();
    profile = _MockProfile();
    catalogs = FakeAddressCatalogs();
    repository = ApiOtherAddressesRepository(api, profile, catalogs);
    when(() => api.addresses()).thenAnswer((_) async => _rows);
    when(() => api.addOtherAddress(any())).thenAnswer((_) async {});
    when(
      () => api.replaceOtherAddress(any(), any()),
    ).thenAnswer((_) async {});
    when(() => api.removeOtherAddress(any())).thenAnswer((_) async {});
  });

  group('lista', () {
    test('sin el fiscal, en el orden del padron', () async {
      final list = (await repository.otherAddresses()).valueOrNull!;

      expect(list.map((a) => a.id), [11, 12, 13, 14]);
    });

    test('rotula por tipo y numera los repetidos desde el segundo', () async {
      final list = (await repository.otherAddresses()).valueOrNull!;

      expect(list.map((a) => a.label), [
        'Sucursal comercial',
        'Sucursal comercial 2',
        'Dirección de notificación física',
        'Oficina administrativa',
      ]);
    });

    test('un tipo fuera de la tabla se muestra pero no se administra', () {
      return repository.otherAddresses().then((result) {
        final list = result.valueOrNull!;
        expect(list.map((a) => a.type), [
          OtherAddressType.commercialBranch,
          OtherAddressType.commercialBranch,
          OtherAddressType.physicalNotification,
          null,
        ]);
        expect(list.map((a) => a.isManaged), [true, true, true, false]);
      });
    });

    test('trae la ubicacion con los codigos del formulario', () async {
      final first = (await repository.otherAddresses()).valueOrNull!.first;

      expect(first.address.state?.code, '01');
      expect(first.address.city?.code, '001');
      expect(first.address.roadName, 'CALLE 11');
    });

    test('solo el fiscal: lista vacia', () async {
      when(() => api.addresses()).thenAnswer((_) async => [_rows.first]);

      expect((await repository.otherAddresses()).valueOrNull, isEmpty);
    });

    test('sin red, el fallo', () async {
      when(() => api.addresses()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/'),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(
        (await repository.otherAddresses()).failureOrNull,
        isA<NetworkFailure>(),
      );
    });

    test('sin el texto de un tipo de via no la muestra a medias', () async {
      catalogs.failing.add('tipos-vialidad');

      expect((await repository.otherAddresses()).failureOrNull, isNotNull);
    });
  });

  group('agregar', () {
    test('manda el tipo y la ubicacion, y descarta el perfil', () async {
      final reply = await repository.add(
        OtherAddressType.warehouse,
        _address,
      );

      expect(reply, isA<OtherAddressDone>());
      final body =
          verify(() => api.addOtherAddress(captureAny())).captured.single
              as OtherAddressRequestDto;
      expect(body.toJson(), {
        'stateCode': '01',
        'municipalityCode': '01',
        'parishCode': '10',
        'cityCode': '001',
        'roadTypeCode': '02',
        'roadName': 'LIBERTADOR',
        'reference': 'FRENTE A LA PLAZA',
        'postalCode': '1010',
        'addressTypeCode': '03',
      });
      // Renueva el certificado, igual que el domicilio fiscal.
      verify(() => profile.invalidate()).called(1);
    });

    test('sin estado, municipio, parroquia o ciudad no llama', () async {
      final reply = await repository.add(
        OtherAddressType.warehouse,
        const FiscalAddress(),
      );

      expect(
        (reply as OtherAddressFailed).failure,
        isA<ValidationFailure>(),
      );
      verifyNever(() => api.addOtherAddress(any()));
    });
  });

  group('editar', () {
    test('reemplaza por id y conserva la pagina web de la fila', () async {
      final reply = await repository.replace(
        11,
        OtherAddressType.commercialBranch,
        _address,
      );

      expect(reply, isA<OtherAddressDone>());
      final captured = verify(
        () => api.replaceOtherAddress(captureAny(), captureAny()),
      ).captured;
      expect(captured.first, 11);
      final body = (captured.last as OtherAddressRequestDto).toJson();
      expect(body['webPage'], 'www.tienda.com');
      expect(body['addressTypeCode'], '02');
    });

    test('si la fila ya no esta, no escribe y pide refrescar', () async {
      final reply = await repository.replace(
        99,
        OtherAddressType.commercialBranch,
        _address,
      );

      expect(
        (reply as OtherAddressRejected).reason,
        OtherAddressRejection.notFound,
      );
      verifyNever(() => api.replaceOtherAddress(any(), any()));
    });

    test('si no puede leer antes, no escribe a ciegas', () async {
      when(() => api.addresses()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/'),
          type: DioExceptionType.connectionError,
        ),
      );

      final reply = await repository.replace(
        11,
        OtherAddressType.commercialBranch,
        _address,
      );

      expect(reply, isA<OtherAddressFailed>());
      verifyNever(() => api.replaceOtherAddress(any(), any()));
    });
  });

  test('eliminar borra por id y descarta el perfil', () async {
    final reply = await repository.remove(13);

    expect(reply, isA<OtherAddressDone>());
    verify(() => api.removeOtherAddress(13)).called(1);
    verify(() => profile.invalidate()).called(1);
  });

  group('rechazos por code', () {
    for (final (status, code, reason) in [
      (409, 'ADDRESS_DUPLICATED', OtherAddressRejection.duplicated),
      (404, 'TAXPAYER_OTHER_ADDRESS_NOT_FOUND', OtherAddressRejection.notFound),
      (
        422,
        'TAXPAYER_OTHER_ADDRESS_FISCAL_PROTECTED',
        OtherAddressRejection.fiscalProtected,
      ),
      (
        422,
        'TAXPAYER_OTHER_ADDRESS_TYPE_NOT_MANAGED',
        OtherAddressRejection.typeNotManaged,
      ),
      (
        400,
        'TAXPAYER_OTHER_ADDRESS_TYPE_INVALID',
        OtherAddressRejection.typeInvalid,
      ),
    ]) {
      test('$code es ${reason.name}, con texto de la app', () async {
        when(() => api.removeOtherAddress(any())).thenThrow(
          _rejected(status, code),
        );

        final reply = await repository.remove(11) as OtherAddressRejected;

        expect(reply.reason, reason);
        expect(reply.message, isNot('texto del servidor'));
        verifyNever(() => profile.invalidate());
      });
    }

    test('la repetida dice lo que pide el diseno', () async {
      when(() => api.addOtherAddress(any())).thenThrow(
        _rejected(409, 'ADDRESS_DUPLICATED'),
      );

      final reply = await repository.add(
        OtherAddressType.warehouse,
        _address,
      ) as OtherAddressRejected;

      expect(reply.message, 'Esta dirección ya está registrada.');
    });

    test('el 403 de permisos es un fallo con el texto del domicilio', () async {
      when(() => api.removeOtherAddress(any())).thenThrow(
        _rejected(403, 'TAXPAYER_ADDRESS_UPDATE_FORBIDDEN'),
      );

      final reply = await repository.remove(11) as OtherAddressFailed;

      expect(reply.failure, isA<UnauthorizedFailure>());
      expect(
        reply.failure.message,
        ApiTaxpayerUpdateRepository.forbiddenMessage,
      );
    });
  });

  test('los seis tipos de la tabla, con su codigo', () {
    expect(OtherAddressType.values.map((t) => t.code), [
      '01',
      '02',
      '03',
      '04',
      '05',
      '91',
    ]);
    expect(
      OtherAddressType.values.map((t) => t.label),
      everyElement(isNot(matches(RegExp(r'^[A-Z ]+$')))),
      reason: 'en oracion, no en mayusculas del padron',
    );
  });
}
