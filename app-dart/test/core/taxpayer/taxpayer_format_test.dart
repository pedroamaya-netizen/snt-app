import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/address_type_names.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

import '../../support/taxpayer_fixtures.dart';

void main() {
  final natural = TaxpayerProfileDto.fromJson(naturalProfileJson);
  final special = TaxpayerProfileDto.fromJson(specialProfileJson);

  group('clean', () {
    test('centinelas y vacios cuentan como ausentes', () {
      for (final value in [null, '', '  ', 'NO APLICA', 'no indica', 'null']) {
        expect(TaxpayerFormat.clean(value), isNull, reason: '$value');
      }
    });

    test('colapsa espacios repetidos', () {
      expect(TaxpayerFormat.clean('  CALLE   1 '), 'CALLE 1');
    });
  });

  test('rif: formateado, o No registrado', () {
    expect(TaxpayerFormat.rif('J000000035'), 'J000000035');
    expect(TaxpayerFormat.rif(null), 'No registrado');
  });

  test('cedula con la letra del RIF y puntos de miles', () {
    expect(
      TaxpayerFormat.nationalId('00000001', rif: 'V000000019'),
      'V-00.000.001',
    );
    expect(
      TaxpayerFormat.nationalId('17855550', rif: 'E178555509'),
      'E-17.855.550',
    );
    expect(TaxpayerFormat.nationalId(null, rif: 'V000000019'), isNull);
  });

  test('cedula compacta: letra del RIF, sin guion ni puntos', () {
    expect(
      TaxpayerFormat.compactNationalId('26848692', rif: 'V268486920'),
      'V26848692',
    );
    expect(
      TaxpayerFormat.compactNationalId('17855550', rif: 'E178555509'),
      'E17855550',
    );
    expect(TaxpayerFormat.compactNationalId(null, rif: 'V000000019'), isNull);
  });

  test('fecha ISO a dd/MM/yyyy', () {
    expect(TaxpayerFormat.date('2027-03-16'), '16/03/2027');
    expect(TaxpayerFormat.date('16/03/2027'), isNull);
    expect(TaxpayerFormat.date(null), isNull);
  });

  test('nombre: natural une nombre y apellido; juridica solo razon social', () {
    expect(TaxpayerFormat.name(natural), 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
    expect(TaxpayerFormat.name(special), 'EMPRESA ESPECIAL DE PRUEBA C.A');
    expect(
      TaxpayerFormat.name(const TaxpayerProfileDto(rif: 'J000000027')),
      'J000000027',
    );
  });

  test('direccion corta', () {
    expect(
      TaxpayerFormat.shortAddress(natural.fiscalAddress),
      'CARACAS, MUNICIPIO LIBERTADOR',
    );
    expect(
      TaxpayerFormat.shortAddress(
        const FiscalAddressDto(
          state: CodeDescriptionDto(description: 'Lara'),
        ),
      ),
      'LARA',
    );
    expect(TaxpayerFormat.shortAddress(null), isNull);
  });

  group('domicilio como lo imprime el comprobante', () {
    // Los catalogos `tipos-*` de dev (2026-11-11): los codigos son los de las
    // columnas `tipo_*` del padron que `profile/me` manda en `code`.
    const types = AddressTypeNames(
      road: {'01': 'CALLE', '02': 'AVENIDA', '06': 'CARRERA'},
      building: {
        '01': 'EDIFICIO',
        '02': 'CENTRO COMERCIAL',
        '03': 'QUINTA',
        '04': 'CASA',
      },
      premises: {'01': 'APARTAMENTO', '02': 'LOCAL', '03': 'OFICINA'},
      sector: {'01': 'URBANIZACION', '02': 'ZONA', '03': 'SECTOR'},
    );

    test('persona: el comprobante de la web de V267991886', () {
      const address = FiscalAddressDto(
        roadType: CodeDescriptionDto(code: '02', description: 'AV EL PLACER'),
        buildingType: CodeDescriptionDto(code: '04', description: 'TRIGALPA'),
        premisesType: CodeDescriptionDto(description: 'NO APLICA'),
        sectorType: CodeDescriptionDto(code: '01', description: 'TRIGAL'),
        city: CodeDescriptionDto(description: 'CABUDARE'),
        municipality: CodeDescriptionDto(description: 'PALAVECINO'),
        parish: CodeDescriptionDto(description: 'CABUDARE'),
        state: CodeDescriptionDto(description: 'LARA'),
      );

      // "AV" no es "AVENIDA": la web antepone el tipo ("AVENIDA AV").
      expect(
        TaxpayerFormat.printedAddress(address, types: types),
        'URBANIZACION TRIGAL, AVENIDA AV EL PLACER CASA TRIGALPA, CABUDARE, '
        'PALAVECINO, CABUDARE, LARA',
      );
    });

    test('empresa: el local aparte y la parroquia antes que la ciudad', () {
      // El comprobante de la web de J295791941.
      const address = FiscalAddressDto(
        roadType: CodeDescriptionDto(code: '02', description: '4TA'),
        buildingType: CodeDescriptionDto(
          code: '02',
          description: 'LA MARACAYA NIVEL PB',
        ),
        premisesType: CodeDescriptionDto(code: '02', description: '3'),
        sectorType: CodeDescriptionDto(
          code: '01',
          description: 'LA MARACAYA, MARACAY, EDO. ARAGUA',
        ),
        city: CodeDescriptionDto(description: 'MARACAY'),
        municipality: CodeDescriptionDto(description: 'GIRARDOT'),
        parish: CodeDescriptionDto(description: 'JOAQUIN CRESPO'),
        state: CodeDescriptionDto(description: 'ARAGUA'),
      );

      expect(
        TaxpayerFormat.printedAddress(address, types: types),
        'URBANIZACION LA MARACAYA, MARACAY, EDO. ARAGUA, AVENIDA 4TA CENTRO '
        'COMERCIAL LA MARACAYA NIVEL PB, LOCAL 3, JOAQUIN CRESPO, GIRARDOT, '
        'MARACAY, ARAGUA',
      );
    });

    test('EXICOL: en mayusculas y sin repetir el tipo', () {
      // El comprobante de la web de J313371661 (2026-11-17).
      const address = FiscalAddressDto(
        premisesType: CodeDescriptionDto(
          code: '03',
          description: 'Oficina mia',
        ),
        sectorType: CodeDescriptionDto(
          code: '01',
          description: 'Sector Exicol',
        ),
        city: CodeDescriptionDto(description: 'BARQUISIMETO'),
        municipality: CodeDescriptionDto(description: 'IRIBARREN'),
        parish: CodeDescriptionDto(description: 'CATEDRAL'),
        state: CodeDescriptionDto(description: 'LARA'),
      );

      expect(
        TaxpayerFormat.printedAddress(address, types: types),
        'URBANIZACION SECTOR EXICOL, OFICINA MIA, CATEDRAL, IRIBARREN, '
        'BARQUISIMETO, LARA',
      );
    });

    test('sin el catalogo van solo los nombres', () {
      expect(
        TaxpayerFormat.printedAddress(special.fiscalAddress),
        'CENTRO, 19 CRUCE CON CALLE 13 EDIFICIO UNO PISO MEZZANINA, M-1, '
        'CATEDRAL, IRIBARREN, BARQUISIMETO, LARA',
      );
    });

    test('el local que no aplica y los centinelas no se imprimen', () {
      expect(
        TaxpayerFormat.printedAddress(natural.fiscalAddress, types: types),
        'SECTOR DE PRUEBA, CALLE 1 CASA NRO 10, EL VALLE, '
        'LIBERTADOR, CARACAS, DISTRITO CAPITAL',
      );
      // Un tipo sin nombre no se imprime solo.
      expect(
        TaxpayerFormat.printedAddress(
          const FiscalAddressDto(
            roadType: CodeDescriptionDto(code: '02', description: 'NO APLICA'),
            state: CodeDescriptionDto(description: 'LARA'),
          ),
          types: types,
        ),
        'LARA',
      );
    });

    test('sin partes no hay domicilio', () {
      expect(TaxpayerFormat.printedAddress(null), isNull);
      expect(TaxpayerFormat.printedAddress(const FiscalAddressDto()), isNull);
    });
  });

  test('nonSpecial: "ordinario" se imprime "no especial", como la web', () {
    expect(
      TaxpayerFormat.nonSpecial('Contribuyente Ordinario del IVA'),
      'Contribuyente No Especial del IVA',
    );
    expect(
      TaxpayerFormat.nonSpecial('CONTRIBUYENTE ORDINARIO'),
      'CONTRIBUYENTE NO ESPECIAL',
    );
    expect(TaxpayerFormat.nonSpecial('ORDINARIO'), 'NO ESPECIAL');
    expect(TaxpayerFormat.nonSpecial('Ordinario'), 'No Especial');
    expect(
      TaxpayerFormat.nonSpecial('Contribuyente Formal del IVA'),
      'Contribuyente Formal del IVA',
    );
    expect(TaxpayerFormat.nonSpecial(null), isNull);
  });

  test('nombre de pila para el saludo', () {
    expect(TaxpayerFormat.givenName('JOSÉ ÁNGEL'), 'José');
    expect(TaxpayerFormat.givenName(null), isNull);
  });
  group('comprobante de RIF', () {
    test('cierre fiscal: dia y nombre del mes', () {
      expect(TaxpayerFormat.fiscalYearEnd('2024-12-31'), '31/Diciembre');
      expect(TaxpayerFormat.fiscalYearEnd('2005-03-01'), '01/Marzo');
      expect(TaxpayerFormat.fiscalYearEnd('no es fecha'), isNull);
      expect(TaxpayerFormat.fiscalYearEnd(null), isNull);
    });

    test('actividad economica: codigo y descripcion', () {
      expect(
        TaxpayerFormat.economicActivity('4719', 'COMERCIO'),
        '4719 — COMERCIO',
      );
      expect(TaxpayerFormat.economicActivity(null, 'COMERCIO'), 'COMERCIO');
      expect(TaxpayerFormat.economicActivity('4719', 'NO APLICA'), '4719');
      expect(TaxpayerFormat.economicActivity(null, '  '), isNull);
    });
  });
}
