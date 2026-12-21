import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/vat_suggestion_logic.dart';

void main() {
  group('suggestVat', () {
    test('a watch over 100 UT (Bs. 4.300) is 16 % + 15 %', () {
      final s = suggestVat('Reloj de pulsera', 430001)!;

      expect(s.rate, VatRate.additional);
      expect(s.category, 'Relojes');
      expect(s.thresholdCents, 430000);
      expect(
        s.reason,
        'Relojes: precio unitario mayor a 100 UT (Bs. 4.300,00).',
      );
    });

    test('exactly at the threshold or below it is the general 16 %', () {
      final at = suggestVat('Reloj', 430000)!;
      final below = suggestVat('Reloj', 5000)!;

      expect(at.rate, VatRate.general);
      expect(at.reason, contains('igual o menor a 100 UT'));
      expect(below.rate, VatRate.general);
    });

    test('without a price it explains the threshold', () {
      final s = suggestVat('Joyas de oro', 0)!;

      expect(s.rate, VatRate.general);
      expect(
        s.reason,
        'Joyas: lleva la alícuota adicional si el precio unitario supera '
        '100 UT (Bs. 4.300,00).',
      );
    });

    test('vehicles 3.000 UT and motorcycles 1.000 UT', () {
      // 3.000 UT = Bs. 129.000; 1.000 UT = Bs. 43.000.
      expect(suggestVat('Camioneta', 12900001)!.rate, VatRate.additional);
      expect(suggestVat('Camioneta', 12900000)!.rate, VatRate.general);
      expect(suggestVat('Moto 150cc', 4300001)!.rate, VatRate.additional);
      expect(suggestVat('Motocicleta', 4300000)!.rate, VatRate.general);
      expect(suggestVat('Vehículo', 1)!.reason, contains('3.000 UT'));
    });

    test('boats, aircraft and weapons are always 16 % + 15 %', () {
      for (final text in ['Yate', 'Lancha rápida', 'Avioneta', 'Rifle']) {
        final s = suggestVat(text, 100)!;
        expect(s.rate, VatRate.additional, reason: text);
        expect(s.thresholdCents, isNull);
        expect(s.reason, '${s.category}.');
      }
    });

    test('food, medicine and books are exempt', () {
      expect(suggestVat('Harina de maíz', 1000)!.rate, VatRate.exempt);
      expect(suggestVat('Arroz', 1000)!.rate, VatRate.exempt);
      expect(suggestVat('Medicamentos varios', 1000)!.rate, VatRate.exempt);
      expect(suggestVat('Libro de cuentos', 1000)!.rate, VatRate.exempt);
      expect(suggestVat('Libros', 1000)!.category, 'Libros y publicaciones');
    });

    test('accents and case do not matter', () {
      expect(suggestVat('AUTOMÓVIL', 1)!.category, 'Vehículos');
      expect(suggestVat('automovil', 1)!.category, 'Vehículos');
      expect(suggestVat('Azúcar refinada', 1)!.rate, VatRate.exempt);
    });

    test('an unknown good, or fewer than 3 letters, gives nothing', () {
      expect(suggestVat('Consultoría', 1000), isNull);
      expect(suggestVat('Re', 1000), isNull);
      expect(suggestVat('  ', 1000), isNull);
      // «relojería» no es la palabra reloj.
      expect(suggestVat('Relojería', 1000), isNull);
    });
  });

  group('searchVatCategories', () {
    test('finds by the start of a word, and ignores 1 letter', () {
      expect(searchVatCategories('r'), isEmpty);
      final r = searchVatCategories('rel');
      expect(r.first.category, 'Relojes');
      expect(searchVatCategories('veh').single.category, 'Vehículos');
    });

    test('the exact match goes first and the list is capped', () {
      final found = searchVatCategories('ar', max: 2);
      expect(found.length, lessThanOrEqualTo(2));
      expect(searchVatCategories('arma').first.category, 'Armas');
    });

    test('without accents it still finds', () {
      expect(searchVatCategories('automo').single.category, 'Vehículos');
      expect(
        searchVatCategories('helico').single.category,
        'Embarcaciones y aeronaves',
      );
    });

    test('suggestionForRule gives the rate of a chosen category', () {
      final watch = vatRules.firstWhere((r) => r.category == 'Relojes');
      expect(suggestionForRule(watch, 1).rate, VatRate.general);
      expect(suggestionForRule(watch, 999999).rate, VatRate.additional);
    });
  });
}
