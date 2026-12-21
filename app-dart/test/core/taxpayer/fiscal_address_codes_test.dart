import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/fiscal_address_codes.dart';
import 'package:seniat/features/onboarding/data/dtos/registration_dtos.dart';

import '../../support/fake_address_catalogs.dart';

/// `direccion` con la forma de `GET /api/onboarding/process/address`.
const _row = <String, Object?>{
  'fiscal': true,
  'tipoDireccion': '00',
  'tipoVialidad': '01',
  'nombreVialidad': 'FRANCISCO DE MIRANDA',
  'tipoEdificacion': '04',
  'nombreEdificacion': 'QUINTA EJEMPLO PISO 8',
  'tipoLocal': '01',
  'nombreLocal': '8-B',
  'tipoSector': '01',
  'nombreSector': 'LOS PALOS GRANDES',
  'estado': '15',
  'municipio': '07',
  'parroquia': '10',
  'ciudad': '001',
  'zonaPostal': '1060',
  'referencia': 'FRENTE A LA PLAZA',
  'web': null,
};

/// [_row] con [changes] encima.
Map<String, Object?> _with(Map<String, Object?> changes) => {
  ..._row,
  ...changes,
};

void main() {
  test('resolves codes to catalog labels', () async {
    final address = await resolveFiscalAddress(
      FakeAddressCatalogs(),
      FiscalAddressCodes.fromJson(_row),
    );

    expect(
      address,
      const FiscalAddress(
        state: CatalogOption(code: '15', label: 'MIRANDA'),
        municipality: CatalogOption(code: '07', label: 'CHACAO'),
        parish: CatalogOption(code: '10', label: 'PARROQUIA 15'),
        city: CatalogOption(code: '001', label: 'CIUDAD 15'),
        postalZone: CatalogOption(code: '1060', label: '1060'),
        sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
        sectorName: 'LOS PALOS GRANDES',
        roadType: CatalogOption(code: '01', label: 'CALLE'),
        roadName: 'FRANCISCO DE MIRANDA',
        buildingType: CatalogOption(code: '04', label: 'CASA'),
        // El piso ya viene compuesto y se conserva tal cual.
        buildingName: 'QUINTA EJEMPLO PISO 8',
        premisesType: CatalogOption(code: '01', label: 'APARTAMENTO'),
        premisesName: '8-B',
        reference: 'FRENTE A LA PLAZA',
      ),
    );
  });

  test('unknown code keeps the code as label', () async {
    final address = await resolveFiscalAddress(
      FakeAddressCatalogs(),
      FiscalAddressCodes.fromJson(
        _with({
          'estado': '24',
          'tipoVialidad': '99',
        }),
      ),
    );

    expect(address?.state, const CatalogOption(code: '24', label: '24'));
    expect(address?.roadType, const CatalogOption(code: '99', label: '99'));
  });

  test('catalog failure gives no prefill', () async {
    final catalogs = FakeAddressCatalogs()..failing.add('parroquias');

    expect(
      await resolveFiscalAddress(catalogs, FiscalAddressCodes.fromJson(_row)),
      isNull,
    );
  });

  test('no aplica types stay empty', () async {
    final address = await resolveFiscalAddress(
      FakeAddressCatalogs(),
      FiscalAddressCodes.fromJson(
        _with({
          'tipoEdificacion': null,
          'nombreEdificacion': null,
          'tipoLocal': null,
          'nombreLocal': null,
          'tipoSector': '  ',
          'nombreSector': null,
          'zonaPostal': null,
        }),
      ),
    );

    expect(address?.buildingType, isNull);
    expect(address?.buildingName, '');
    expect(address?.premisesType, isNull);
    expect(address?.premisesName, '');
    expect(address?.sectorType, isNull);
    expect(address?.postalZone, isNull);
    expect(address?.hasRequiredFields, isFalse, reason: 'se piden otra vez');
  });

  test('without state there is nothing to look up below it', () async {
    final catalogs = FakeAddressCatalogs();
    final address = await resolveFiscalAddress(
      catalogs,
      FiscalAddressCodes.fromJson(_with({'estado': null})),
    );

    expect(address?.state, isNull);
    expect(address?.municipality, isNull);
    expect(catalogs.calls['municipios'], isNull);
  });

  test('padron fields match the registration body', () {
    const address = FiscalAddress(
      state: CatalogOption(code: '15', label: 'MIRANDA'),
      municipality: CatalogOption(code: '07', label: 'CHACAO'),
      parish: CatalogOption(code: '10', label: 'P'),
      city: CatalogOption(code: '001', label: 'C'),
      postalZone: CatalogOption(code: '1060', label: '1060'),
      sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
      sectorName: 'los palos grandes ',
      roadType: CatalogOption(code: '01', label: 'CALLE'),
      roadName: 'miranda',
      buildingType: CatalogOption(code: '04', label: 'CASA'),
      buildingName: 'quinta',
      premisesType: CatalogOption.premisesNotApplicable,
      reference: 'plaza',
    );

    final registration = FiscalAddressRequestDto.from(
      address: address,
      phone: '04141234567',
      email: 'a@b.com',
    ).fields;

    expect(padronAddressFields(address), {
      for (final entry in registration.entries)
        if (entry.key != 'telefonoPrincipal' && entry.key != 'correo')
          entry.key: entry.value,
    });
    expect(padronAddressFields(address)['nombreVialidad'], 'MIRANDA');
    expect(padronAddressFields(address)['fiscal'], isTrue);
  });
}
