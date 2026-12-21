import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

import '../contingency_test_support.dart';

ContingencyItem _item(int qty, int price, [VatRate vat = VatRate.general]) =>
    ContingencyItem(
      description: 'x',
      quantity: qty.toDouble(),
      priceCents: price,
      vat: vat,
    );

FinalPaperData _same() => const FinalPaperData(
  number: '000451',
  control: '00-000451',
  date: '2026-10-26',
  receiverTaxId: 'J401234567',
  items: [
    ContingencyItem(
      description: 'Honorarios por diseño',
      quantity: 1,
      priceCents: 8500000,
      vat: VatRate.general,
    ),
    ContingencyItem(
      description: 'Asesoría de usabilidad',
      quantity: 2,
      priceCents: 1250000,
      vat: VatRate.general,
    ),
  ],
  totalCents: 12760000,
);

void main() {
  group('normalizeNumber', () {
    test('rellena a seis digitos', () {
      expect(normalizeNumber('451'), '000451');
      expect(normalizeNumber(' Nº 12 '), '000012');
    });

    test('corta a ocho digitos y sin digitos queda vacio', () {
      expect(normalizeNumber('1234567890'), '12345678');
      expect(normalizeNumber('abc'), '');
    });
  });

  group('normalizeControl', () {
    test('451 y 00-451 pasan a 00-000451', () {
      expect(normalizeControl('451'), '00-000451');
      expect(normalizeControl('00-451'), '00-000451');
      expect(normalizeControl('00-000451'), '00-000451');
    });

    test('conserva el prefijo del talonario y quita espacios', () {
      expect(normalizeControl(' 01 - 451 '), '01-000451');
      expect(normalizeControl('12'), '00-000012');
    });

    test('sin digitos queda vacio', () {
      expect(normalizeControl('  '), '');
      expect(normalizeControl('xx'), '');
    });
  });

  test('isValidControl pide dos digitos, guion y seis a ocho', () {
    expect(isValidControl('00-000451'), isTrue);
    expect(isValidControl('00-00000451'), isTrue);
    expect(isValidControl('00-451'), isFalse);
    expect(isValidControl('000451'), isFalse);
    expect(isValidControl(''), isFalse);
  });

  test('isValidTaxId acepta el RIF con guiones y minusculas', () {
    expect(isValidTaxId('j-40123456-7'), isTrue);
    expect(isValidTaxId('J401234567'), isTrue);
    expect(isValidTaxId('X401234567'), isFalse);
    expect(isValidTaxId('J4012'), isFalse);
    expect(normalizeTaxId(' j-40123456-7 '), 'J401234567');
  });

  group('isDoubtful', () {
    test('por debajo del umbral se duda y justo en el umbral no', () {
      expect(isDoubtful(0.84), isTrue);
      expect(isDoubtful(0.85), isFalse);
      expect(isDoubtful(0.97), isFalse);
      expect(confidenceThreshold, 0.85);
    });

    test('una lectura ilegible no marca nada', () {
      expect(isDoubtful(0, legible: false), isFalse);
    });

    test('respeta un umbral propio', () {
      expect(isDoubtful(0.9, threshold: 0.95), isTrue);
    });
  });

  group('computeTotals', () {
    test('suma bases, IVA por alicuota y total', () {
      final totals = computeTotals([
        _item(1, 8500000),
        _item(2, 1250000),
        _item(1, 10000, VatRate.reduced),
        _item(1, 5000, VatRate.exempt),
      ]);
      // Base: 110.000 + 100 + 50 = 110.150,00; IVA 17.600 + 8 = 17.608,00.
      expect(totals.baseCents, 11015000);
      expect(totals.vatCents, 1760800);
      expect(totals.totalCents, 12775800);
    });

    test('el total cuadra solo si coincide al centimo', () {
      final totals = computeTotals([_item(1, 8500000), _item(2, 1250000)]);
      expect(totals.totalCents, 12760000);
      expect(totalMatches(totals, 12760000), isTrue);
      expect(totalMatches(totals, 12760001), isFalse);
    });

    test('redondea el IVA de la base de cada alicuota', () {
      // 0,05 * 16 % = 0,008 -> 0,01
      expect(computeTotals([_item(1, 5)]).vatCents, 1);
      expect(computeTotals([_item(1, 3)]).vatCents, 0);
    });
  });

  group('countCorrected', () {
    test('sin cambios no cuenta nada', () {
      expect(countCorrected(cleanReading(), _same()), 0);
    });

    test('cuenta cada dato leido que cambio', () {
      final final_ = FinalPaperData(
        number: '000452',
        control: '00-000460',
        date: '2026-10-27',
        receiverTaxId: 'J309876541',
        items: _same().items,
        totalCents: 12760001,
      );
      expect(countCorrected(cleanReading(), final_), 5);
    });

    test('los items cambiados cuentan como uno solo', () {
      final changed = FinalPaperData(
        number: '000451',
        control: '00-000451',
        date: '2026-10-26',
        receiverTaxId: 'J401234567',
        items: [_item(1, 1), _item(1, 2), _item(1, 3)],
        totalCents: 12760000,
      );
      expect(countCorrected(cleanReading(), changed), 1);
    });

    test('el RIF se compara sin guiones ni mayusculas', () {
      final data = FinalPaperData(
        number: '000451',
        control: '00-000451',
        date: '2026-10-26',
        receiverTaxId: 'j401234567',
        items: _same().items,
        totalCents: 12760000,
      );
      expect(countCorrected(cleanReading(), data), 0);
    });

    test('una lectura ilegible no tiene nada que corregir', () {
      expect(
        countCorrected(const PaperReading.illegible(), _same()),
        0,
      );
    });
  });

  test('formatLockedUntil da la hora de Caracas', () {
    expect(
      formatLockedUntil(DateTime.parse('2026-11-16T15:45:00-04:00')),
      '3:45 p. m.',
    );
    expect(
      formatLockedUntil(DateTime.parse('2026-11-16T00:05:00-04:00')),
      '12:05 a. m.',
    );
  });
}
