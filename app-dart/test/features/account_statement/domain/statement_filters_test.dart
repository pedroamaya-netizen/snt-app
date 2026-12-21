import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/features/account_statement/domain/statement_filters.dart';

void main() {
  final today = DateTime(2026, 11, 2, 15, 30);
  final initial = StatementFilters.initial(today);

  group('periodo', () {
    test('de entrada son 12 meses y no cuenta como filtro', () {
      expect(initial.period, StatementPeriod.months12);
      expect(initial.activeCount, 0);
      expect(initial.window(today), (
        from: DateTime(2025, 11, 2),
        to: DateTime(2026, 11, 2),
      ));
    });

    test('3 y 6 meses van hacia atras desde hoy', () {
      expect(
        initial.copyWith(period: StatementPeriod.months3).window(today).from,
        DateTime(2026, 8, 2),
      );
      expect(
        initial.copyWith(period: StatementPeriod.months6).window(today).from,
        DateTime(2026, 5, 2),
      );
    });

    test('las fechas de entrada son de hace tres meses a hoy', () {
      expect(initial.customFrom, DateTime(2026, 8, 2));
      expect(initial.customTo, DateTime(2026, 11, 2));
    });

    test('con fechas validas se usan tal cual', () {
      final custom = initial.copyWith(
        period: StatementPeriod.custom,
        customFrom: () => DateTime(2026, 1, 10),
        customTo: () => DateTime(2026, 3, 5),
      );

      expect(custom.dateError, isNull);
      expect(custom.usesCustomDates, isTrue);
      expect(custom.window(today), (
        from: DateTime(2026, 1, 10),
        to: DateTime(2026, 3, 5),
      ));
    });
  });

  group('avisos de las fechas', () {
    StatementFilters dates(DateTime? from, DateTime? to) => initial.copyWith(
      period: StatementPeriod.custom,
      customFrom: () => from,
      customTo: () => to,
    );

    test('falta una', () {
      expect(dates(null, DateTime(2026)).dateError, 'Escribe las dos fechas.');
    });

    test('la final antes de la inicial', () {
      expect(
        dates(DateTime(2026, 5), DateTime(2026, 4)).dateError,
        'La fecha final va después de la inicial.',
      );
    });

    test('mas de un año', () {
      expect(
        dates(DateTime(2025, 1, 10), DateTime(2026, 1, 11)).dateError,
        'El intervalo máximo es de un año.',
      );
      expect(
        dates(DateTime(2025, 1, 10), DateTime(2026, 1, 10)).dateError,
        isNull,
      );
    });

    test('con un aviso vuelve a los 12 meses', () {
      final invalid = dates(DateTime(2026, 5), DateTime(2026, 4));

      expect(invalid.usesCustomDates, isFalse);
      expect(invalid.window(today).from, DateTime(2025, 11, 2));
    });

    test('sin Fechas no hay aviso', () {
      expect(initial.copyWith(customFrom: () => null).dateError, isNull);
    });
  });

  group('impuesto', () {
    test('los chips se suman y cada uno cuenta como filtro', () {
      final two = initial.toggle(TaxGroup.vat).toggle(TaxGroup.igtf);

      expect(two.groups, {TaxGroup.vat, TaxGroup.igtf});
      expect(two.activeCount, 2);
      expect(two.matchesTax(TaxGroup.igtf, '20'), isTrue);
      expect(two.matchesTax(TaxGroup.incomeTax, '26'), isFalse);
      expect(two.toggle(TaxGroup.vat).groups, {TaxGroup.igtf});
    });

    test('la lista del portal filtra por codigo', () {
      final code = initial.copyWith(taxCode: () => '35');

      expect(code.activeCount, 1);
      expect(code.matchesTax(TaxGroup.withholding, ' 35 '), isTrue);
      expect(code.matchesTax(TaxGroup.withholding, '36'), isFalse);
    });

    test('limpiar deja 12 meses y sin impuesto', () {
      final busy = initial
          .toggle(TaxGroup.vat)
          .copyWith(taxCode: () => '30', period: StatementPeriod.months3);

      final cleared = busy.cleared();
      expect(cleared.activeCount, 0);
      expect(cleared.period, StatementPeriod.months12);
      expect(cleared.customFrom, busy.customFrom);
    });
  });

  test('la busqueda no distingue mayusculas ni acentos', () {
    expect(matchesStatementQuery('RETENCION', ['Retención de IVA']), isTrue);
    expect(matchesStatementQuery('  ', ['algo']), isTrue);
    expect(matchesStatementQuery('islr', ['IVA', null]), isFalse);
  });
}
