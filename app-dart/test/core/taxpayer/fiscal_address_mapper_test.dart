import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/fiscal_address_mapper.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';

const AddressTypeCatalogs _types = (
  roads: [
    CatalogOption(code: '01', label: 'CALLE'),
    CatalogOption(code: '02', label: 'AVENIDA'),
  ],
  buildings: [CatalogOption(code: '01', label: 'EDIFICIO')],
  premises: [
    CatalogOption.premisesNotApplicable,
    CatalogOption(code: '03', label: 'OFICINA'),
  ],
  sectors: [CatalogOption(code: '01', label: 'URBANIZACION')],
);

/// Fila completa con la forma de `GET addresses/me`.
const _fullRow = <String, dynamic>{
  'id': 1182344,
  'fiscal': true,
  'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
  'road': {'typeCode': '02', 'name': 'LIBERTADOR'},
  'building': {'typeCode': '01', 'name': 'TORRE SUR'},
  'premises': {'typeCode': '03', 'name': 'PISO 4'},
  'sector': {'typeCode': '01', 'name': 'LAS MERCEDES'},
  'city': {'code': '001', 'description': 'CARACAS'},
  'parish': {'code': '10', 'description': 'EL RECREO'},
  'municipality': {'code': '01', 'description': 'LIBERTADOR'},
  'state': {'code': '01', 'description': 'DISTRITO CAPITAL'},
  'reference': 'AL LADO DE LA PLAZA',
  'postalCode': '1010',
  'webPage': 'www.empresa.com',
};

void main() {
  test('la fila completa queda con los codigos y textos del formulario', () {
    final address = TaxpayerAddressDto.fromJson(
      _fullRow,
    ).toFiscalAddress(types: _types);

    expect(
      address,
      const FiscalAddress(
        state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
        municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
        parish: CatalogOption(code: '10', label: 'EL RECREO'),
        city: CatalogOption(code: '001', label: 'CARACAS'),
        postalZone: CatalogOption(code: '1010', label: '1010'),
        sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
        sectorName: 'LAS MERCEDES',
        roadType: CatalogOption(code: '02', label: 'AVENIDA'),
        roadName: 'LIBERTADOR',
        buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
        buildingName: 'TORRE SUR',
        premisesType: CatalogOption(code: '03', label: 'OFICINA'),
        premisesName: 'PISO 4',
        reference: 'AL LADO DE LA PLAZA',
      ),
    );
    expect(address.hasRequiredFields, isTrue);
  });

  test('los blancos del padron son datos ausentes', () {
    // El padron rellena los nulos con un espacio.
    final address = TaxpayerAddressDto.fromJson(const {
      'fiscal': true,
      'state': {'code': ' 01 ', 'description': ' DISTRITO CAPITAL '},
      'municipality': {'code': ' ', 'description': ' '},
      'road': {'typeCode': ' ', 'name': ' 9 CORTA '},
      'reference': ' ',
      'postalCode': ' ',
    }).toFiscalAddress(types: _types);

    expect(
      address.state,
      const CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    );
    expect(address.municipality, isNull);
    expect(address.roadType, isNull);
    expect(address.roadName, '9 CORTA');
    expect(address.reference, '');
    expect(address.postalZone, isNull);
  });

  test('una fila vacia es un domicilio vacio, no un error', () {
    expect(
      TaxpayerAddressDto.fromJson(const {}).toFiscalAddress(types: _types),
      const FiscalAddress(),
    );
  });

  test('un tipo que el catalogo no publica conserva su codigo', () {
    // Perderlo cambiaria la direccion al guardar sin que nadie lo pidiera.
    final address = TaxpayerAddressDto.fromJson(const {
      'road': {'typeCode': '99', 'name': 'X'},
    }).toFiscalAddress(types: _types);

    expect(address.roadType, const CatalogOption(code: '99', label: '99'));
  });

  test('"No aplica" se reconoce y no lleva local', () {
    final address = TaxpayerAddressDto.fromJson(const {
      'premises': {'typeCode': '00', 'name': 'NO APLICA'},
    }).toFiscalAddress(types: _types);

    expect(address.premisesType, CatalogOption.premisesNotApplicable);
    expect(address.hasPremises, isFalse);
  });

  test('sin descripcion geografica se muestra el codigo', () {
    final address = TaxpayerAddressDto.fromJson(const {
      'city': {'code': '001'},
    }).toFiscalAddress(types: _types);

    expect(address.city, const CatalogOption(code: '001', label: '001'));
  });
}
