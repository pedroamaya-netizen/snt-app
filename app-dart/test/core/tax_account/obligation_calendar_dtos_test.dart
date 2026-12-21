import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';

void main() {
  test('lee el ejemplo publicado del calendario', () {
    final calendar = ObligationCalendarDto.fromJson(
      FakeTaxAccountSource.obligationCalendarExample,
    );

    expect(calendar.coveredUntil, '2027-01-15');
    expect(calendar.obligations, hasLength(3));
    expect(calendar.obligations.first.impuesto, '30');
    expect(calendar.obligations.first.periodo, '202610');
    expect(calendar.obligations.first.fechaVencimiento, '2026-11-16');
    expect(calendar.obligations.first.diasRestantes, 13);
    expect(calendar.obligations.first.prioridad, 'MEDIA');
    expect(calendar.obligations.first.pagado, isFalse);
  });

  test('tolera campos opcionales, numeros decimales y filas no objeto', () {
    final calendar = ObligationCalendarDto.fromJson(const {
      'cubiertoHasta': null,
      'obligaciones': [
        null,
        4,
        {
          'porcion': 2.8,
          'diasRestantes': 1.5,
          'montoEstimado': 1234.5,
          'pagado': true,
        },
        {'pagado': 'true'},
      ],
    });

    expect(calendar.coveredUntil, isNull);
    expect(calendar.obligations, hasLength(2));
    expect(calendar.obligations.first.porcion, 2);
    expect(calendar.obligations.first.diasRestantes, 1);
    expect(calendar.obligations.first.montoEstimado, 1234.5);
    expect(calendar.obligations.first.pagado, isTrue);
    expect(calendar.obligations.last.pagado, isFalse);
    expect(ObligationCalendarDto.fromJson(const {}).obligations, isEmpty);
  });

  test('lee vencida; ausente o no booleana es false', () {
    final calendar = ObligationCalendarDto.fromJson(const {
      'obligaciones': [
        {'vencida': true},
        {'vencida': 'true'},
        <String, dynamic>{},
      ],
    });

    expect(calendar.obligations.map((o) => o.vencida), [true, false, false]);
  });
}
