import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';

void main() {
  group('formatBolivaresAmount', () {
    test('separa miles y conserva los centimos', () {
      expect(formatBolivaresAmount(126341.76), 'Bs. 126.341,76');
      expect(formatBolivaresAmount(140037.6), 'Bs. 140.037,60');
      expect(formatBolivaresAmount(62000), 'Bs. 62.000,00');
      expect(formatBolivaresAmount(1234567.89), 'Bs. 1.234.567,89');
    });

    test('montos chicos, cero y negativos', () {
      expect(formatBolivaresAmount(0), 'Bs. 0,00');
      expect(formatBolivaresAmount(5), 'Bs. 5,00');
      expect(formatBolivaresAmount(999.99), 'Bs. 999,99');
      expect(formatBolivaresAmount(-1500.5), 'Bs. -1.500,50');
    });

    test('redondea a centimos el error de coma flotante', () {
      expect(formatBolivaresAmount(0.1 + 0.2), 'Bs. 0,30');
      expect(formatBolivaresAmount(337957.23), 'Bs. 337.957,23');
    });
  });

  group('collapseSpaces', () {
    test('colapsa los espacios repetidos del cursor de Oracle', () {
      expect(
        collapseSpaces(' Porcion:  1/1   Vencido '),
        'Porcion: 1/1 Vencido',
      );
    });

    test('nulo, vacio o solo espacios es nulo', () {
      expect(collapseSpaces(null), isNull);
      expect(collapseSpaces(''), isNull);
      expect(collapseSpaces('   '), isNull);
    });
  });

  group('formatFiscalPeriod', () {
    test('MM/YYYY con el nombre del mes', () {
      expect(formatFiscalPeriod('02/2026'), 'febrero 2026');
      expect(formatFiscalPeriod('12/2025'), 'diciembre 2025');
      expect(formatFiscalPeriod('01/2025'), 'enero 2025');
    });

    test('lo que no tiene forma de periodo se devuelve tal cual', () {
      expect(formatFiscalPeriod('2025'), '2025');
      expect(formatFiscalPeriod('13/2025'), '13/2025');
      expect(formatFiscalPeriod('12016'), '12016');
    });

    test('nulo o vacio es nulo', () {
      expect(formatFiscalPeriod(null), isNull);
      expect(formatFiscalPeriod('  '), isNull);
    });
  });

  group('formatBankName', () {
    test('palabras con inicial, conectores en minuscula y siglas', () {
      expect(
        formatBankName('BANCO NACIONAL DE CREDITO C.A. (TEQUENDAMA, S.A)'),
        'Banco Nacional de Credito C.A. (Tequendama, S.A)',
      );
      expect(
        formatBankName('BANCO  DIGITAL DE LOS TRABAJADORES'),
        'Banco Digital de los Trabajadores',
      );
      expect(
        formatBankName('DEL SUR BANCO UNIVERSAL'),
        'Del Sur Banco Universal',
      );
    });

    test('nulo o en blanco es nulo', () {
      expect(formatBankName(null), isNull);
      expect(formatBankName('   '), isNull);
    });
  });

  group('fechas ISO', () {
    test('formatIsoDate da dd/MM/yyyy', () {
      expect(formatIsoDate('2025-07-22'), '22/07/2025');
    });

    test('formatIsoDate de algo ilegible o nulo es nulo', () {
      expect(formatIsoDate(null), isNull);
      expect(formatIsoDate(''), isNull);
      expect(formatIsoDate('22/07/2025'), isNull);
    });

    test('toIsoDate rellena con ceros', () {
      expect(toIsoDate(DateTime(2026, 3, 9)), '2026-03-09');
      expect(toIsoDate(DateTime(2025, 12, 31)), '2025-12-31');
    });
  });
}
