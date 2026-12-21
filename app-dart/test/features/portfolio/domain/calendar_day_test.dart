import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';

void main() {
  test('of ignora la hora', () {
    expect(
      CalendarDay.of(DateTime(2026, 8, 5, 23, 59)),
      const CalendarDay(2026, 8, 5),
    );
  });

  test('igualdad y hash por valor', () {
    expect(const CalendarDay(2026, 8, 5), CalendarDay.of(DateTime(2026, 8, 5)));
    expect(
      const CalendarDay(2026, 8, 5).hashCode,
      const CalendarDay(2026, 8, 5).hashCode,
    );
    expect(
      const CalendarDay(2026, 8, 5),
      isNot(const CalendarDay(2026, 8, 6)),
    );
  });

  test('compareTo ordena por año, mes y dia', () {
    final days = [
      const CalendarDay(2026, 9, 1),
      const CalendarDay(2025, 12, 31),
      const CalendarDay(2026, 8, 15),
      const CalendarDay(2026, 8, 5),
    ]..sort();

    expect(days, const [
      CalendarDay(2025, 12, 31),
      CalendarDay(2026, 8, 5),
      CalendarDay(2026, 8, 15),
      CalendarDay(2026, 9, 1),
    ]);
  });

  test('weekday: el 3 de agosto de 2026 es lunes', () {
    expect(const CalendarDay(2026, 8, 3).weekday, DateTime.monday);
    expect(const CalendarDay(2026, 8, 1).weekday, DateTime.saturday);
  });

  test('monthStart lleva al dia 1 y cruza años', () {
    const day = CalendarDay(2026, 12, 15);
    expect(day.monthStart(), const CalendarDay(2026, 12, 1));
    expect(day.monthStart(offset: 1), const CalendarDay(2027, 1, 1));
    expect(day.monthStart(offset: -12), const CalendarDay(2025, 12, 1));
  });

  test('daysInMonth contempla bisiestos', () {
    expect(CalendarDay.daysInMonth(2026, 8), 31);
    expect(CalendarDay.daysInMonth(2026, 2), 28);
    expect(CalendarDay.daysInMonth(2028, 2), 29);
    expect(CalendarDay.daysInMonth(2026, 9), 30);
  });
}
