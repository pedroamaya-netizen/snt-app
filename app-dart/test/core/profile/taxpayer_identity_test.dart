import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

void main() {
  group('formatRif', () {
    test('letra y nueve digitos, sin guiones (DECISIONES 10)', () {
      expect(formatRif('J313371661'), 'J313371661');
      expect(formatRif(' v000000019 '), 'V000000019');
    });

    test('un RIF con guiones queda igual que el crudo', () {
      expect(formatRif('J313371661'), 'J313371661');
      expect(formatRif('J313371661'), formatRif('J313371661'));
    });

    test('una forma inesperada se devuelve tal cual, en mayusculas', () {
      expect(formatRif('x12'), 'X12');
      expect(formatRif('J-3133-1'), 'J-3133-1');
    });
  });

  group('personhoodFromCode', () {
    test('3, 5 y 6 son juridicas', () {
      for (final code in ['3', '5', '6']) {
        expect(personhoodFromCode(code), Personhood.legal, reason: code);
      }
    });

    test('1, 2, 4, desconocido y ausente son naturales', () {
      for (final code in ['1', '2', '4', '9', null]) {
        expect(personhoodFromCode(code), Personhood.natural, reason: '$code');
      }
    });
  });

  group('TaxpayerIdentity.tryParse', () {
    test('sin RIF no hay identidad', () {
      expect(TaxpayerIdentity.tryParse(displayName: 'X'), isNull);
      expect(TaxpayerIdentity.tryParse(rif: '  '), isNull);
    });

    test('solo el codigo 10 es especial', () {
      TaxpayerIdentity parse(String code) => TaxpayerIdentity.tryParse(
        rif: 'J000000035',
        displayName: 'EMPRESA',
        personhoodCode: '3',
        regimeCode: code,
      )!;

      expect(parse('10').isSpecial, isTrue);
      for (final code in ['00', '11', '12', '99']) {
        expect(parse(code).isSpecial, isFalse, reason: code);
      }
    });

    test('agente de retencion solo con S', () {
      final yes = TaxpayerIdentity.tryParse(
        rif: 'J000000035',
        withholdingFlag: 's',
      )!;
      final no = TaxpayerIdentity.tryParse(
        rif: 'J000000035',
        withholdingFlag: 'N',
      )!;

      expect(yes.withholdingAgent, isTrue);
      expect(no.withholdingAgent, isFalse);
    });

    test('sin nombre usa el RIF formateado', () {
      final identity = TaxpayerIdentity.tryParse(rif: 'J000000027')!;

      expect(identity.displayName, 'J000000027');
      expect(identity.displayRif, 'J000000027');
    });

    test('igualdad por valor', () {
      TaxpayerIdentity make() => TaxpayerIdentity.tryParse(
        rif: 'V000000019',
        displayName: 'JOSÉ',
        personhoodCode: '1',
        regimeCode: '00',
        withholdingFlag: 'N',
      )!;

      expect(make(), make());
      expect(make().hashCode, make().hashCode);
    });
  });
}
