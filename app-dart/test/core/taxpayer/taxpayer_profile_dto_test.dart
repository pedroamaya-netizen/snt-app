import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

import '../../support/taxpayer_fixtures.dart';

void main() {
  test('natural: trae nombre de pila, cedula y domicilio', () {
    final dto = TaxpayerProfileDto.fromJson(naturalProfileJson);

    expect(dto.rif, 'V000000019');
    expect(dto.nationalId, '00000001');
    expect(dto.firstName, 'JOSÉ ÁNGEL');
    expect(dto.personhood?.code, '1');
    expect(dto.fiscalAddress?.city?.description, 'CARACAS');
    expect(dto.fiscalAddress?.premisesType?.code, isNull);
    expect(dto.certificateExpiry, '2027-03-16');
  });

  test('juridica: sin firstName, sin cedula, sin registro mercantil', () {
    final dto = TaxpayerProfileDto.fromJson(specialProfileJson);

    expect(dto.firstName, isNull);
    expect(dto.nationalId, isNull);
    expect(dto.lastName, 'EMPRESA ESPECIAL DE PRUEBA C.A');
    expect(dto.commercialRegistry, isNull);
  });

  test('las listas del backend no rompen el parseo', () {
    // `shareholders` y `taxObligations` no se modelan: el DTO tiene que
    // ignorarlas sin fallar.
    expect(
      () => TaxpayerProfileDto.fromJson(ordinaryProfileJson),
      returnsNormally,
    );
  });

  test('un cuerpo vacio produce un DTO vacio', () {
    final dto = TaxpayerProfileDto.fromJson(const {});

    expect(dto.rif, isNull);
    expect(dto.fiscalAddress, isNull);
  });
  test('lee el cierre fiscal', () {
    final dto = TaxpayerProfileDto.fromJson(naturalProfileJson);

    expect(dto.fiscalYearEnd, '2024-12-31');
  });

  test('de las firmas personales guarda solo la primera', () {
    final dto = TaxpayerProfileDto.fromJson({
      ...naturalProfileJson,
      'personalSignatures': [
        {
          'commercialName': 'FIRMA UNO',
          'economicActivityCode': '4719',
          'economicActivityDescription': 'COMERCIO AL POR MENOR',
          'registrationDate': '2019-11-12',
        },
        {'commercialName': 'FIRMA DOS', 'economicActivityCode': '9999'},
      ],
    });

    expect(dto.firstPersonalSignature?.economicActivityCode, '4719');
    expect(
      dto.firstPersonalSignature?.economicActivityDescription,
      'COMERCIO AL POR MENOR',
    );
    expect(dto.firstPersonalSignature?.registrationDate, '2019-11-12');
  });

  test('sin firmas personales, o con basura, no hay firma', () {
    expect(
      TaxpayerProfileDto.fromJson(naturalProfileJson).firstPersonalSignature,
      isNull,
    );
    expect(
      TaxpayerProfileDto.fromJson({
        ...naturalProfileJson,
        'personalSignatures': ['texto'],
      }).firstPersonalSignature,
      isNull,
    );
  });

  test('el registro mercantil trae la actividad y la fecha', () {
    final dto = TaxpayerProfileDto.fromJson({
      ...ordinaryProfileJson,
      'commercialRegistry': {
        'registryOffice': 'REGISTRO MERCANTIL PRIMERO',
        'documentNumber': '45',
        'economicActivityCode': '4651',
        'economicActivityDescription': 'COMERCIO AL POR MAYOR',
        'registrationDate': '2019-11-12',
      },
    });

    expect(dto.commercialRegistry?.economicActivityCode, '4651');
    expect(dto.commercialRegistry?.registrationDate, '2019-11-12');
  });

  test('lee los datos del comprobante de RIF', () {
    final dto = TaxpayerProfileDto.fromJson({
      ...naturalProfileJson,
      'registrationDate': '2026-10-23',
      'lastUpdatedOn': '2026-10-24',
      'certificateNumber': '202602Z0000067654536',
      'authorizedSignature': '1268486930-NVF',
      'vatClass': {
        'id': '00',
        'description': 'Contribuyente Ordinario del IVA',
      },
      'adscriptionOffice':
          'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN '
          'LOS LLANOS',
    });

    expect(dto.registrationDate, '2026-10-23');
    expect(dto.lastUpdatedOn, '2026-10-24');
    expect(dto.certificateNumber, '202602Z0000067654536');
    expect(dto.authorizedSignature, '1268486930-NVF');
    expect(dto.vatClass?.description, 'Contribuyente Ordinario del IVA');
    expect(
      dto.adscriptionOffice,
      'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN LOS LLANOS',
    );
  });

  test('la clase IVA puede venir sin condicion', () {
    // El backend manda la clase fijada al inscribir aunque no haya condicion
    // que imprimir.
    final dto = TaxpayerProfileDto.fromJson({
      ...naturalProfileJson,
      'vatClass': {'id': '00'},
    });

    expect(dto.vatClass?.description, isNull);
  });

  group('estado del RIF (2026-11-30)', () {
    test('lee la situacion del padron y rifActive', () {
      final dto = TaxpayerProfileDto.fromJson({
        ...naturalProfileJson,
        'situation': {'code': '03', 'description': 'CONTRIBUYENTE INACTIVO'},
        'rifActive': false,
      });

      expect(dto.situation?.code, '03');
      expect(dto.situation?.description, 'CONTRIBUYENTE INACTIVO');
      expect(dto.rifActive, isFalse);
    });

    test('situation null o ausente, y sin rifActive, quedan en null', () {
      // Un ambiente con el tax-payer anterior no manda ninguno de los dos:
      // no saber no es lo mismo que «no activo».
      final absent = TaxpayerProfileDto.fromJson(naturalProfileJson);
      final nulls = TaxpayerProfileDto.fromJson({
        ...naturalProfileJson,
        'situation': null,
        'rifActive': true,
      });

      expect(absent.situation, isNull);
      expect(absent.rifActive, isNull);
      expect(nulls.situation, isNull);
      expect(nulls.rifActive, isTrue);
    });
  });
}
