import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/relationships/relationship_format.dart';

void main() {
  test('personDocumentOfRif separa la letra y quita el digito final', () {
    expect(personDocumentOfRif('V138546221'), 'V-13854622');
    expect(personDocumentOfRif('E813546221'), 'E-81354622');
  });

  test('personDocumentOfRif es null si no es de una persona', () {
    expect(personDocumentOfRif('J313371661'), isNull);
    expect(personDocumentOfRif(null), isNull);
    expect(personDocumentOfRif(''), isNull);
  });

  group('personRifOf', () {
    test('calcula el digito verificador del ejemplo de la API', () {
      // `juridica/06-invitar-persona`: V-13854622-1.
      expect(personRifOf('V-13854622'), 'V-13854622-1');
    });

    test('completa la cedula a ocho digitos', () {
      // 4*1 + 3*0 + 2*1 + 7*2 + 6*3 + 5*4 + 4*5 + 3*6 + 2*7 = 110,
      // 110 mod 11 = 0 y el digito es 0.
      expect(personRifOf('V-1234567'), 'V-01234567-0');
    });

    test('pesa la E como 2', () {
      // 4*2 + 3*8 + 2*1 + 7*3 + 6*5 + 5*4 + 4*6 + 3*2 + 2*2 = 139,
      // 139 mod 11 = 7 y el digito es 11 - 7 = 4.
      expect(personRifOf('E-81354622'), 'E-81354622-4');
    });

    test('11 menos el resto; si da 10 u 11, el digito es 0', () {
      // V-10000006: 4*1 + 3*1 + 2*6 = 19, resto 8: 11 - 8 = 3.
      expect(personRifOf('V-10000006'), 'V-10000006-3');
      // V-00000003: 4*1 + 2*3 = 10, resto 10: 11 - 10 = 1.
      expect(personRifOf('V-3'), 'V-00000003-1');
      // V-00000004: 4*1 + 2*4 = 12, resto 1: 11 - 1 = 10 pasa a 0.
      expect(personRifOf('V-4'), 'V-00000004-0');
    });

    test('es null si no es una cedula V o E', () {
      expect(personRifOf('J-31337166'), isNull);
      expect(personRifOf('V-'), isNull);
      expect(personRifOf('V-123456789'), isNull);
      expect(personRifOf('13854622'), isNull);
    });
  });

  test('sentenceCase deja la primera mayuscula', () {
    expect(sentenceCase('REPRESENTANTE LEGAL'), 'Representante legal');
    expect(sentenceCase('AUTORIZADO USO INTERNET'), 'Autorizado uso internet');
    expect(sentenceCase(''), '');
  });
}
