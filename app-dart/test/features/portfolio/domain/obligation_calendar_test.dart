import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/domain/obligation_calendar.dart';

TaxObligation _obligation(
  String id, {
  CalendarDay? due,
  bool paid = false,
}) => TaxObligation(
  id: id,
  kind: ObligationKind.filing,
  title: id,
  description: id,
  priority: ObligationPriority.medium,
  status: paid ? ObligationStatus.completed : ObligationStatus.pending,
  dueDate: due,
);

void main() {
  final calendar = ObligationCalendar([
    _obligation('retencion', due: const CalendarDay(2026, 8, 15)),
    _obligation('iva', due: const CalendarDay(2026, 8, 5)),
    _obligation('pago-iva', due: const CalendarDay(2026, 8, 5)),
    _obligation('vencida', due: const CalendarDay(2026, 7, 20)),
    _obligation('sin-fecha-1'),
    _obligation('sin-fecha-2'),
  ]);

  test('on devuelve todas las del dia, en el orden de entrada', () {
    expect(
      calendar.on(const CalendarDay(2026, 8, 5)).map((o) => o.id),
      ['iva', 'pago-iva'],
    );
    expect(calendar.on(const CalendarDay(2026, 8, 6)), isEmpty);
  });

  test('countOn cuenta los compromisos del dia', () {
    expect(calendar.countOn(const CalendarDay(2026, 8, 5)), 2);
    expect(calendar.countOn(const CalendarDay(2026, 8, 15)), 1);
    expect(calendar.countOn(const CalendarDay(2026, 8, 16)), 0);
  });

  test('firstDayWithObligationsIn devuelve el primero del mes', () {
    expect(
      calendar.firstDayWithObligationsIn(2026, 8),
      const CalendarDay(2026, 8, 5),
    );
    expect(
      calendar.firstDayWithObligationsIn(2026, 7),
      const CalendarDay(2026, 7, 20),
    );
    expect(calendar.firstDayWithObligationsIn(2026, 9), isNull);
  });

  test('upcoming: desde hoy inclusive, por fecha, estable en empates', () {
    expect(
      calendar.upcoming(from: const CalendarDay(2026, 8, 5)).map((o) => o.id),
      ['iva', 'pago-iva', 'retencion'],
    );
    expect(
      calendar.upcoming(from: const CalendarDay(2026, 8, 16)),
      isEmpty,
    );
  });

  test('firstPendingDay salta vencidas y pagadas', () {
    final withPaid = ObligationCalendar([
      _obligation('pagada', due: const CalendarDay(2026, 8, 4), paid: true),
      _obligation('vencida', due: const CalendarDay(2026, 8, 1)),
      _obligation('pendiente', due: const CalendarDay(2026, 8, 9)),
      _obligation('sin-fecha'),
    ]);
    expect(
      withPaid.firstPendingDay(from: const CalendarDay(2026, 8, 3)),
      const CalendarDay(2026, 8, 9),
    );
    expect(
      withPaid.firstPendingDay(from: const CalendarDay(2026, 8, 10)),
      isNull,
    );
    expect(
      calendar.firstPendingDay(from: const CalendarDay(2026, 8, 5)),
      const CalendarDay(2026, 8, 5),
    );
  });

  test('undated conserva el orden de entrada', () {
    expect(calendar.undated.map((o) => o.id), ['sin-fecha-1', 'sin-fecha-2']);
  });
}
