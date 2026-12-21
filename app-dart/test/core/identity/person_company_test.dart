import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/identity/person_company.dart';

void main() {
  group('PersonCompanies.fromJson', () {
    test('parses companies with role and activation', () {
      final companies = PersonCompanies.fromJson([
        {
          'rif': 'J313371661',
          'legalName': 'INVERSIONES ACME, C.A.',
          'role': {'code': '01', 'name': 'REPRESENTANTE LEGAL'},
          'activated': true,
        },
        {
          'rif': 'J000000019',
          'legalName': 'SERVICIOS BETA, S.A.',
          'role': {'code': '02', 'name': 'SOCIO'},
          'activated': false,
        },
      ]);

      expect(companies, isNotNull);
      expect(companies!.items, const [
        PersonCompany(
          rif: 'J313371661',
          legalName: 'INVERSIONES ACME, C.A.',
          role: 'REPRESENTANTE LEGAL',
          activated: true,
        ),
        PersonCompany(
          rif: 'J000000019',
          legalName: 'SERVICIOS BETA, S.A.',
          role: 'SOCIO',
          activated: false,
        ),
      ]);
      expect(companies.hasUnactivated, isTrue);
    });

    test('null or non list is unknown', () {
      expect(PersonCompanies.fromJson(null), isNull);
      expect(PersonCompanies.fromJson('x'), isNull);
      expect(PersonCompanies.fromJson(const {'rif': 'J1'}), isNull);
    });

    test('empty list is no companies', () {
      final companies = PersonCompanies.fromJson(const <Object?>[]);
      expect(companies, isNotNull);
      expect(companies!.items, isEmpty);
    });

    test('blank legal name falls back to rif', () {
      final companies = PersonCompanies.fromJson(const [
        {'rif': 'J1', 'legalName': '  ', 'role': null, 'activated': 'true'},
        {'legalName': 'SIN RIF'},
        'no es un mapa',
      ])!;

      expect(companies.items, const [
        PersonCompany(rif: 'J1', legalName: 'J1', role: '', activated: false),
      ]);
    });

    test('role falls back to its code', () {
      final companies = PersonCompanies.fromJson(const [
        {
          'rif': 'J1',
          'legalName': 'A',
          'role': {'code': '05'},
          'activated': true,
        },
      ])!;
      expect(companies.items.single.role, '05');
    });
  });

  test('role label is sentence case', () {
    const company = PersonCompany(
      rif: 'J1',
      legalName: 'A',
      role: 'AUTORIZADO USO INTERNET',
      activated: true,
    );
    expect(company.roleLabel, 'Autorizado uso internet');
    expect(
      const PersonCompany(
        rif: 'J1',
        legalName: 'A',
        role: '',
        activated: true,
      ).roleLabel,
      '',
    );
  });

  test('equality compares the items', () {
    PersonCompanies one() => const PersonCompanies([
      PersonCompany(rif: 'J1', legalName: 'A', role: 'SOCIO', activated: true),
    ]);
    expect(one(), one());
    expect(one(), isNot(const PersonCompanies(<PersonCompany>[])));
  });
}
