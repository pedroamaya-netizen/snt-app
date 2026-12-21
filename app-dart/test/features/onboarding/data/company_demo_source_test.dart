import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';

/// Digito verificador como lo calcula el padron (`RifCheckDigit` del
/// backend): pesos 4,3,2,7,6,5,4,3,2 sobre la letra (J = 3) y los ocho
/// digitos; resto 0 o 1 da 0, si no 11 menos el resto.
int _checkDigit(String letter, String body) {
  const weights = [4, 3, 2, 7, 6, 5, 4, 3, 2];
  final values = [
    'VEJPG'.indexOf(letter) + 1,
    ...body.split('').map(int.parse),
  ];
  var sum = 0;
  for (var i = 0; i < weights.length; i++) {
    sum += weights[i] * values[i];
  }
  final remainder = sum % 11;
  return remainder > 1 ? 11 - remainder : 0;
}

void main() {
  test('el RIF de la demo tiene el digito que acepta el padron', () {
    expect(
      CompanyDemoSource.knownRifCheckDigit,
      '${_checkDigit('J', CompanyDemoSource.knownRifBody)}',
    );
  });

  test('la empresa que devuelve SAREN lleva el RIF conocido', () {
    expect(
      CompanyDemoSource.sarenCompany.rif.replaceAll('-', ''),
      'J${CompanyDemoSource.knownRifBody}'
      '${CompanyDemoSource.knownRifCheckDigit}',
    );
  });
}
