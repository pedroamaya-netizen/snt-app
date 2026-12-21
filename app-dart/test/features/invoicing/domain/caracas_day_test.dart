import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

void main() {
  group('parseCaracasDay', () {
    test('un dia sin hora es su medianoche en Caracas, en cualquier zona', () {
      final day = parseCaracasDay('2026-12-08');

      expect(day, DateTime.utc(2026, 12, 8, 4));
      expect(formatShortDate(day), '08/12/2026');
    });

    test('el primero de enero no cae en el año anterior', () {
      expect(formatShortDate(parseCaracasDay('2027-01-01')), '01/01/2027');
    });

    test('un valor con hora y zona se lee tal cual', () {
      final instant = parseCaracasDay('2026-12-08T23:30:00-04:00');

      expect(instant, DateTime.utc(2026, 12, 9, 3, 30));
      expect(formatShortDate(instant), '08/12/2026');
    });
  });
}
