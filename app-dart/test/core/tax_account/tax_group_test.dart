import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/tax_group.dart';

void main() {
  test('cada codigo del catalogo publicado cae en su grupo', () {
    // Los 31 codigos de GET /api/catalogos/impuestos (export 2026-09-23).
    const expected = {
      '30': TaxGroup.vat,
      '15': TaxGroup.vat,
      '30G': TaxGroup.vat,
      '34': TaxGroup.vat,
      '57': TaxGroup.vat,
      '25': TaxGroup.incomeTax,
      '26': TaxGroup.incomeTax,
      '28': TaxGroup.incomeTax,
      '29': TaxGroup.incomeTax,
      '44': TaxGroup.incomeTax,
      '11': TaxGroup.withholding,
      '12': TaxGroup.withholding,
      '13': TaxGroup.withholding,
      '14': TaxGroup.withholding,
      '18': TaxGroup.withholding,
      '35': TaxGroup.withholding,
      '36': TaxGroup.withholding,
      '62': TaxGroup.withholding,
      '74': TaxGroup.withholding,
      '75': TaxGroup.withholding,
      '76': TaxGroup.withholding,
      '20': TaxGroup.igtf,
      '20B': TaxGroup.igtf,
      '21': TaxGroup.igtf,
      '19': TaxGroup.other,
      '22': TaxGroup.other,
      '24': TaxGroup.other,
      '32': TaxGroup.other,
      '65': TaxGroup.other,
      '500': TaxGroup.other,
      '00000': TaxGroup.other,
    };

    for (final MapEntry(:key, :value) in expected.entries) {
      expect(TaxGroup.of(key), value, reason: 'codigo $key');
    }
  });

  test('la retencion de IVA no es IVA', () {
    expect(TaxGroup.of('35'), TaxGroup.withholding);
  });

  test('un codigo desconocido, vacio o nulo cae en otros', () {
    expect(TaxGroup.of('999'), TaxGroup.other);
    expect(TaxGroup.of(''), TaxGroup.other);
    expect(TaxGroup.of(null), TaxGroup.other);
  });

  test('ignora espacios alrededor del codigo', () {
    expect(TaxGroup.of(' 30 '), TaxGroup.vat);
  });

  test('los chips son IVA, ISLR, IGTF y Retenciones; otros no tiene', () {
    expect(TaxGroup.filterable, [
      TaxGroup.vat,
      TaxGroup.incomeTax,
      TaxGroup.igtf,
      TaxGroup.withholding,
    ]);
    expect(
      TaxGroup.filterable.map((group) => group.label),
      ['IVA', 'ISLR', 'IGTF', 'Retenciones'],
    );
  });
}
