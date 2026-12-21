import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/domain/entities/company_operator_check.dart';

/// RIF crudo de la empresa del acceso empresarial.
const _companyRif = 'J000000022';

CompanyOperatorCheck _evaluate({
  String idNumber = '12345678',
  String? accountIdNumber = '12345678',
  String? accountRif = 'V123456784',
  bool accountIsLegalEntity = false,
  Iterable<String> associatedCompanyRifs = const [_companyRif],
  String companyRif = _companyRif,
  bool requireAssociation = true,
}) => CompanyOperatorCheck.evaluate(
  idNumber: idNumber,
  accountIdNumber: accountIdNumber,
  accountRif: accountRif,
  accountIsLegalEntity: accountIsLegalEntity,
  associatedCompanyRifs: associatedCompanyRifs,
  companyRif: companyRif,
  requireAssociation: requireAssociation,
);

void main() {
  test('acepta a la persona con la cedula escrita y asociada a la empresa', () {
    expect(_evaluate(), CompanyOperatorCheck.accepted);
  });

  group('con documentoIdentidad', () {
    test('acepta aunque el RIF no lleve la cedula', () {
      // Es el caso por el que se pidio el campo: hay personas cuyo RIF no
      // se armo con su cedula.
      expect(
        _evaluate(accountRif: 'V987654321'),
        CompanyOperatorCheck.accepted,
      );
    });

    test('manda sobre el RIF: otro numero rechaza aunque el RIF coincida', () {
      expect(
        _evaluate(accountIdNumber: '87654321'),
        CompanyOperatorCheck.otherPerson,
      );
    });

    test('compara como numero: los ceros de relleno no cuentan', () {
      expect(
        _evaluate(idNumber: '00000001', accountIdNumber: '1'),
        CompanyOperatorCheck.accepted,
      );
      expect(
        _evaluate(idNumber: '1', accountIdNumber: '00000001'),
        CompanyOperatorCheck.accepted,
      );
    });
  });

  group('sin documentoIdentidad, con el RIF', () {
    test('compara la cedula sin los ceros con que el RIF la rellena', () {
      expect(
        _evaluate(
          idNumber: '1',
          accountIdNumber: null,
          accountRif: 'V000000010',
        ),
        CompanyOperatorCheck.accepted,
      );
    });

    test('acepta los RIF con guiones y en minuscula', () {
      expect(
        _evaluate(
          accountIdNumber: null,
          accountRif: 'v-12345678-4',
          associatedCompanyRifs: const ['j-00000002-2'],
          companyRif: 'J-00000002-2',
        ),
        CompanyOperatorCheck.accepted,
      );
    });

    test('rechaza la cuenta de otra persona', () {
      expect(
        _evaluate(accountIdNumber: null, accountRif: 'V876543210'),
        CompanyOperatorCheck.otherPerson,
      );
    });
  });

  test('la nacionalidad no se compara, solo el numero', () {
    expect(
      _evaluate(accountIdNumber: null, accountRif: 'E123456784'),
      CompanyOperatorCheck.accepted,
    );
  });

  test('rechaza la cuenta de una empresa aunque este asociada', () {
    expect(
      _evaluate(
        accountIdNumber: null,
        accountRif: _companyRif,
        accountIsLegalEntity: true,
      ),
      CompanyOperatorCheck.legalEntityAccount,
    );
  });

  test('sin documento ni RIF no hay cedula con que comparar', () {
    expect(
      _evaluate(accountIdNumber: null, accountRif: null),
      CompanyOperatorCheck.otherPerson,
    );
    expect(
      _evaluate(accountIdNumber: '', accountRif: ''),
      CompanyOperatorCheck.otherPerson,
    );
  });

  test('rechaza a la persona que no esta asociada a la empresa', () {
    expect(
      _evaluate(associatedCompanyRifs: const ['J401084400']),
      CompanyOperatorCheck.notAssociated,
    );
    expect(
      _evaluate(associatedCompanyRifs: const []),
      CompanyOperatorCheck.notAssociated,
    );
  });

  group('sin exigir la asociacion (camino B)', () {
    test('acepta a la persona aunque no este asociada a la empresa', () {
      expect(
        _evaluate(
          associatedCompanyRifs: const [],
          requireAssociation: false,
        ),
        CompanyOperatorCheck.accepted,
      );
    });

    test('sigue rechazando la cuenta de otra persona', () {
      expect(
        _evaluate(
          accountIdNumber: '87654321',
          associatedCompanyRifs: const [],
          requireAssociation: false,
        ),
        CompanyOperatorCheck.otherPerson,
      );
    });

    test('sigue rechazando la cuenta de una empresa', () {
      expect(
        _evaluate(accountIsLegalEntity: true, requireAssociation: false),
        CompanyOperatorCheck.legalEntityAccount,
      );
    });
  });

  test('la cedula se mira antes que la asociacion', () {
    // Si se mirara al reves, quien entra con la cuenta de otro socio
    // recibiria "no estas asociado", que es falso y no le dice que hacer.
    expect(
      _evaluate(accountIdNumber: '87654321', associatedCompanyRifs: const []),
      CompanyOperatorCheck.otherPerson,
    );
  });
}
