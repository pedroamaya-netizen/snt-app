import 'package:freezed_annotation/freezed_annotation.dart';

/// Un dia del calendario, sin hora ni zona horaria.
///
/// Una fecha limite fiscal es un dia, no un instante: con `DateTime` el mismo
/// vencimiento podria caer en dias distintos segun donde se construya. Ademas
/// `DateTime` no tiene constructor `const`, y las obligaciones de la demo son
/// listas `static const`.
///
/// Sirve para comparar y agrupar; no formatea. El formato es cosa de quien
/// lo pinta.
@immutable
class CalendarDay implements Comparable<CalendarDay> {
  /// Crea el dia. [month] va de 1 a 12 y [day] de 1 a 31.
  const CalendarDay(this.year, this.month, this.day)
    : assert(month >= 1 && month <= 12, 'mes fuera de rango'),
      assert(day >= 1 && day <= 31, 'dia fuera de rango');

  /// El dia local de [date]; la hora se descarta.
  factory CalendarDay.of(DateTime date) =>
      CalendarDay(date.year, date.month, date.day);

  /// Año.
  final int year;

  /// Mes, de 1 a 12.
  final int month;

  /// Dia del mes, de 1 a 31.
  final int day;

  /// Dia de la semana: 1 es lunes y 7 domingo, como [DateTime.weekday].
  int get weekday => DateTime(year, month, day).weekday;

  /// Primer dia de este mes, o de [offset] meses antes o despues.
  ///
  /// `DateTime` normaliza el desborde: el mes 13 es enero del año siguiente.
  CalendarDay monthStart({int offset = 0}) =>
      CalendarDay.of(DateTime(year, month + offset));

  /// Cuantos dias tiene [month] de [year].
  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  @override
  int compareTo(CalendarDay other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => 'CalendarDay($year-$month-$day)';
}
