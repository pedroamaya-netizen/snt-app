import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/data/dtos/saren_dtos.dart';
import 'package:seniat/features/onboarding/data/saren_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';

/// Respuesta real de dev para `rif=500733780&letter=J` (2026-10-27).
const Map<String, Object?> _withPeople = {
  'message': 'La operación fue realizada exitosamente.',
  'data': {
    'numexpediente': '222-38889',
    'denominacionm': 'SOLUCIONES TECH MEG 2627',
    'rif': 'J-50073378-0',
    'letra': 'J',
    'rif_a': '500733780',
    'nombre_fonetico': 'SLSNSTKSMKTSMLSSNTSFNTST',
    'objetom': null,
    'fechacreacion': '2021-01-15T12:18:31.000Z',
    'idoficina': '222',
    'idcompannia': '2220000000000062075',
    'tomo': '2',
    'numdoctomo': '11',
    'relacionadorm': null,
    'capitalsuscrito': '19515.00',
    'idprotocolo': '1',
    'annotomo': '2021',
    'oficina':
        'REGISTRO MERCANTIL TERCERO DE LA CIRCUNSCRIPCION JUDICIAL DEL '
        'DISTRITO CAPITAL Y ESTADO BOLIVARIANO DE MIRANDA.',
    'personas': [
      {
        'tipoDocumento': 'cedula',
        'documento': 'V-15062033',
        'nombre': 'MARITZABEL DEL VALLE',
        'apellido': 'REQUENA RODRIGUEZ',
        'tipoRelacion': 'Accionista',
      },
      {
        'tipoDocumento': 'cedula',
        'documento': 'V-20417626',
        'nombre': 'NAYLIOVER JOSE',
        'apellido': 'ESPINOZA MARTINEZ',
        'tipoRelacion': 'Accionista',
      },
    ],
  },
  'code': 1000,
};

/// Respuesta real de dev para `rif=313371661&letter=J`: sin personas.
const Map<String, Object?> _withoutPeople = {
  'message': 'La operación fue realizada exitosamente.',
  'data': {
    'numexpediente': '0000058559',
    'denominacionm': 'EXICOL',
    'rif': 'J-31337166-1',
    'letra': 'J',
    'rif_a': '313371661',
    'fechacreacion': '2005-05-10T00:00:00.000Z',
    'tomo': '36',
    'numdoctomo': '8',
    'capitalsuscrito': null,
    'annotomo': '2005',
    'oficina': 'REGISTRO MERCANTIL SEGUNDO DEL ESTADO LARA',
    'personas': <Object>[],
  },
  'code': 1000,
};

void main() {
  group('SarenCompanyResponseDto.toEntity', () {
    test('la empresa lleva los datos que trae SAREN', () {
      final profile = SarenCompanyResponseDto.fromJson(
        _withPeople,
      ).toEntity().profile;

      expect(profile.legalName, 'SOLUCIONES TECH MEG 2627');
      expect(profile.rif, 'J-50073378-0');
      expect(profile.office, startsWith('REGISTRO MERCANTIL TERCERO'));
      expect(profile.document, 'Nro. 11 · Tomo 2 · Año 2021');
      expect(profile.registrationDate, '15/01/2021');
    });

    test('lo que SAREN no trae queda vacio, sin inventar', () {
      final profile = SarenCompanyResponseDto.fromJson(
        _withPeople,
      ).toEntity().profile;

      expect(profile.tradeName, isEmpty);
      expect(profile.acronym, isEmpty);
      expect(profile.economicActivity, isEmpty);
      expect(profile.activityStartDate, isEmpty);
    });

    test('cada persona sale con su cedula partida y su relacion', () {
      final people = SarenCompanyResponseDto.fromJson(
        _withPeople,
      ).toEntity().people;

      expect(people, hasLength(2));
      expect(
        people.first,
        const AuthorizedPerson(
          id: 'V-15062033',
          fullName: 'MARITZABEL DEL VALLE REQUENA RODRIGUEZ',
          role: 'Accionista',
          source: AuthorizedPersonSource.saren,
          idNumber: '15062033',
        ),
      );
      expect(people.last.matches('V', '20417626'), isTrue);
    });

    test('una empresa sin personas llega con la lista vacia', () {
      final company = SarenCompanyResponseDto.fromJson(
        _withoutPeople,
      ).toEntity();

      expect(company.profile.legalName, 'EXICOL');
      expect(company.people, isEmpty);
    });

    test('tolera que falten personas y datos del registro', () {
      final company = SarenCompanyResponseDto.fromJson(const {
        'data': {'denominacionm': 'ACME', 'rif': 'J-12345678-9'},
      }).toEntity();

      expect(company.profile.legalName, 'ACME');
      expect(company.profile.document, isEmpty);
      expect(company.profile.registrationDate, isEmpty);
      expect(company.people, isEmpty);
    });

    test('guarda numero, tomo y fecha del registro para precargar', () {
      final registry = SarenCompanyResponseDto.fromJson(
        _withPeople,
      ).toEntity().registry;

      expect(registry?.number, '11');
      expect(registry?.volume, '2');
      expect(registry?.date, DateTime.utc(2021, 1, 15, 12, 18, 31));
    });

    test('sin datos del registro, registry queda vacio', () {
      final registry = SarenCompanyResponseDto.fromJson(const {
        'data': {'denominacionm': 'ACME', 'rif': 'J-12345678-9'},
      }).toEntity().registry;

      expect(registry?.number, isNull);
      expect(registry?.volume, isNull);
      expect(registry?.date, isNull);
    });

    test('una persona sin documento no rompe y no coincide con nadie', () {
      final company = SarenCompanyResponseDto.fromJson(const {
        'data': {
          'denominacionm': 'CORPORACION MATRIX TV',
          'rif': 'J-29765594-8',
          'personas': [
            {
              'nombre': 'CORPORACION MATRIX TV',
              'apellido': null,
              'tipoRelacion': 'Accionista',
              'tipoDocumento': null,
              'documento': null,
            },
          ],
        },
      }).toEntity();

      expect(company.people.single.fullName, 'CORPORACION MATRIX TV');
      expect(company.people.single.matches('V', '12345678'), isFalse);
    });

    test('una cedula extranjera conserva la E', () {
      final company = SarenCompanyResponseDto.fromJson(const {
        'data': {
          'denominacionm': 'ACME',
          'rif': 'J-12345678-9',
          'personas': [
            {
              'tipoDocumento': 'cedula',
              'documento': 'E-81234567',
              'nombre': 'ANA',
              'apellido': 'PEREZ',
              'tipoRelacion': 'Director',
            },
          ],
        },
      }).toEntity();

      expect(company.people.single.matches('E', '81234567'), isTrue);
    });
  });
}
