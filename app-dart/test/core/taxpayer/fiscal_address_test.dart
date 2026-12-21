import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

const _complete = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'EL VALLE'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1010', label: '1010'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'Los Jardines',
  roadType: CatalogOption(code: '01', label: 'CALLE'),
  roadName: '9 Corta',
  buildingType: CatalogOption(code: '04', label: 'CASA'),
  buildingName: 'Nro 278',
  premisesType: CatalogOption.premisesNotApplicable,
);

void main() {
  test('completo con "No aplica" y sin nombre de local', () {
    expect(_complete.hasRequiredFields, isTrue);
    expect(_complete.hasPremises, isFalse);
  });

  test('un local real exige su nombre', () {
    final address = _complete.copyWith(
      premisesType: const CatalogOption(code: '01', label: 'APARTAMENTO'),
    );

    expect(address.hasRequiredFields, isFalse);
    expect(address.copyWith(premisesName: '8-B').hasRequiredFields, isTrue);
  });

  test('sin ciudad no esta completo', () {
    expect(_complete.copyWith(city: null).hasRequiredFields, isFalse);
  });

  test('un nombre en blanco no cuenta', () {
    expect(_complete.copyWith(roadName: '  ').hasRequiredFields, isFalse);
  });

  test('oneLine arma la direccion sin "No aplica" ni comas dobles', () {
    expect(
      _complete.oneLine,
      'CALLE 9 Corta, CASA Nro 278, URBANIZACION Los Jardines, EL VALLE, '
      'LIBERTADOR, CARACAS, DISTRITO CAPITAL, CP 1010',
    );
  });

  test('oneLine incluye el local cuando esta', () {
    // El piso va dentro del nombre del local: el padron no tiene columna
    // propia para el.
    final address = _complete.copyWith(
      premisesType: const CatalogOption(code: '01', label: 'APARTAMENTO'),
      premisesName: 'Piso 4, 4-B',
    );

    expect(address.oneLine, contains('APARTAMENTO Piso 4, 4-B'));
  });

  test('vacio no tiene direccion', () {
    expect(const FiscalAddress().oneLine, isEmpty);
    expect(const FiscalAddress().hasRequiredFields, isFalse);
  });

  group('sameAs', () {
    const base = FiscalAddress(
      state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
      parish: CatalogOption(code: '10', label: 'LA CANDELARIA'),
      roadType: CatalogOption(code: '01', label: 'CALLE'),
      roadName: '9 CORTA',
      premisesType: CatalogOption.premisesNotApplicable,
    );

    test('mismos codigos con otros rotulos: es el mismo domicilio', () {
      final relabeled = base.copyWith(
        parish: const CatalogOption(code: '10', label: 'PARROQUIA 01'),
        roadName: ' 9 corta ',
      );

      expect(base.sameAs(relabeled), isTrue);
    });

    test('otro codigo o otro texto: es otro domicilio', () {
      expect(
        base.sameAs(
          base.copyWith(
            parish: const CatalogOption(code: '11', label: 'LA CANDELARIA'),
          ),
        ),
        isFalse,
      );
      expect(base.sameAs(base.copyWith(roadName: '10 CORTA')), isFalse);
    });

    test('sin local, el nombre del local no cuenta', () {
      expect(base.sameAs(base.copyWith(premisesName: 'PISO 4')), isTrue);
    });
  });
}
