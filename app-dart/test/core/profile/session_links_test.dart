import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

/// Relaciones del JWT de ejemplo de la coleccion Bruno (`exicol`).
const _exicolRelations = <CompanyRelation>[
  (
    rif: 'J401084400',
    legalName: 'MEDICAL & SAFETY GROUP, C.A ',
    relation: 'DIRECTIVO',
  ),
  (
    rif: 'E831941548',
    legalName: 'ECHEVERRY CANO DIANA PATRICIA',
    relation: 'PAGADOR AUTORIZADO',
  ),
  (
    rif: 'J401084400',
    legalName: 'MEDICAL & SAFETY GROUP, C.A ',
    relation: 'SOCIO',
  ),
  (
    rif: 'J313371661',
    legalName: 'EXICOL C.A ',
    relation: 'PAGADOR AUTORIZADO',
  ),
  (
    rif: 'V138546221',
    legalName: 'CANO PIRA FABIOLA',
    relation: 'PAGADOR AUTORIZADO',
  ),
];

void main() {
  test('rawRif quita guiones y espacios y pasa a mayuscula', () {
    expect(rawRif(' j-40108440-0 '), 'J401084400');
    expect(rawRif('J401084400'), 'J401084400');
  });

  group('SessionCompany.fromRelations', () {
    final companies = SessionCompany.fromRelations(_exicolRelations);

    test('solo empresas J y G, una fila por RIF, en orden de llegada', () {
      expect(companies.map((c) => c.rif), ['J401084400', 'J313371661']);
    });

    test('agrupa las relaciones de la misma empresa', () {
      expect(companies.first.relations, ['Directivo', 'Socio']);
      expect(companies.first.relationsLabel, 'Directivo · Socio');
    });

    test('limpia la razon social y formatea el RIF', () {
      expect(companies.first.legalName, 'MEDICAL & SAFETY GROUP, C.A');
      expect(companies.first.displayRif, 'J401084400');
    });

    test('descarta entradas sin RIF o con la cadena "null"', () {
      final result = SessionCompany.fromRelations(const [
        (rif: null, legalName: 'X', relation: 'SOCIO'),
        (rif: '', legalName: 'X', relation: 'SOCIO'),
        (rif: 'null', legalName: 'X', relation: 'SOCIO'),
        (rif: 'G200000001', legalName: null, relation: null),
      ]);
      expect(result.single.rif, 'G200000001');
      expect(result.single.legalName, 'G200000001');
      expect(result.single.relations, isEmpty);
    });
  });

  group('SessionLinks', () {
    final links = SessionLinks(
      companies: SessionCompany.fromRelations(_exicolRelations),
    );

    test('selectable excluye el RIF de la cuenta de origen', () {
      expect(
        links.selectable(homeRif: 'J313371661').map((c) => c.rif),
        ['J401084400'],
      );
    });

    test('nameOf busca por RIF crudo', () {
      expect(links.nameOf('J401084400'), 'MEDICAL & SAFETY GROUP, C.A');
      expect(links.nameOf('J999999999'), isNull);
    });

    test('none no tiene origen ni empresas', () {
      expect(SessionLinks.none.isSwitched, isFalse);
      expect(SessionLinks.none.companies, isEmpty);
    });
  });

  group('SessionOrigin', () {
    test('label usa el nombre o cae en el usuario', () {
      expect(
        const SessionOrigin(
          username: 'exicol',
          displayName: 'EXICOL C.A',
        ).label,
        'EXICOL C.A',
      );
      expect(
        const SessionOrigin(username: 'exicol').label,
        'Mi cuenta (exicol)',
      );
    });

    test('ida y vuelta por JSON', () {
      const origin = SessionOrigin(
        username: 'exicol',
        displayName: 'EXICOL C.A',
        rif: 'J313371661',
        isLegalEntity: true,
      );
      expect(SessionOrigin.tryParse(origin.toJson()), origin);
    });

    test('tryParse devuelve null ante basura', () {
      expect(SessionOrigin.tryParse('x'), isNull);
      expect(
        SessionOrigin.tryParse(const {'displayName': 'sin usuario'}),
        isNull,
      );
    });

    test('mergedWith solo toma el snapshot del mismo usuario', () {
      const fromToken = SessionOrigin(username: 'exicol');
      const snapshot = SessionOrigin(
        username: 'exicol',
        displayName: 'EXICOL C.A',
        rif: 'J313371661',
        isLegalEntity: true,
      );
      const other = SessionOrigin(username: 'otro', displayName: 'OTRO');
      expect(fromToken.mergedWith(snapshot), snapshot);
      expect(fromToken.mergedWith(other), fromToken);
      expect(fromToken.mergedWith(null), fromToken);
    });
  });

  group('companyRoleLabel', () {
    test('mapea los cargos al rol del diseño', () {
      expect(companyRoleLabel(['SOCIO']), 'Accionista');
      expect(companyRoleLabel(['REPRESENTANTE LEGAL']), 'Representante legal');
      expect(companyRoleLabel(['Autorizado uso internet']), 'Autorizado');
      expect(companyRoleLabel(['DIRECTIVO']), 'Directivo');
    });

    test('con varios gana el de menor codigo', () {
      expect(companyRoleLabel(['Directivo', 'Socio']), 'Accionista');
      expect(
        companyRoleLabel(['AUTORIZADO USO INTERNET', 'REPRESENTANTE LEGAL']),
        'Representante legal',
      );
    });

    test('un cargo desconocido va despues y con su nombre', () {
      expect(companyRoleLabel(['Asesor']), 'Asesor');
      expect(companyRoleLabel(['Asesor', 'Apoderado']), 'Apoderado');
      expect(companyRoleLabel(const []), '');
    });
  });

  // QA, STAPPCONTR-2: la empresa decia «Socio» y la persona «Accionista».
  group('companyCargoName', () {
    test('cada cargo con el nombre de la app, igual que en la persona', () {
      expect(companyCargoName('SOCIO'), 'Accionista');
      expect(companyCargoName('  socio '), 'Accionista');
      expect(companyCargoName('AUTORIZADO USO INTERNET'), 'Autorizado');
      expect(companyCargoName('REPRESENTANTE LEGAL'), 'Representante legal');
      expect(companyCargoName('PAGADOR AUTORIZADO'), 'Pagador autorizado');
    });

    test('un cargo fuera del catalogo pasa a oracion', () {
      expect(companyCargoName('ASESOR EXTERNO'), 'Asesor externo');
    });
  });
}
