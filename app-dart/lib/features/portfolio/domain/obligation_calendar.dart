import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

/// Las obligaciones del perfil vistas como calendario.
///
/// Es Dart puro y recibe la misma lista que la Cartelera: las dos pantallas
/// leen una sola fuente y no pueden discrepar. Aca viven todas las cuentas
/// sobre fechas de obligaciones; la vista solo pregunta.
///
/// Las obligaciones sin [TaxObligation.dueDate] no se ubican en ningun dia:
/// hoy son todos los compromisos de pago reales, porque el backend manda
/// `fechaVencimiento` en `null`. Van a [undated].
class ObligationCalendar {
  /// Crea el calendario sobre [obligations], en el orden de la Cartelera.
  ObligationCalendar(List<TaxObligation> obligations)
    : _all = List.unmodifiable(obligations);

  final List<TaxObligation> _all;

  /// Obligaciones que vencen [day], en el orden de entrada.
  List<TaxObligation> on(CalendarDay day) => [
    for (final obligation in _all)
      if (obligation.dueDate == day) obligation,
  ];

  /// Cuantas obligaciones vencen [day]. Cero significa dia sin punto.
  int countOn(CalendarDay day) =>
      _all.where((obligation) => obligation.dueDate == day).length;

  /// Primer dia de [month] de [year] con algun vencimiento, o `null`.
  CalendarDay? firstDayWithObligationsIn(int year, int month) {
    CalendarDay? first;
    for (final obligation in _all) {
      final due = obligation.dueDate;
      if (due == null || due.year != year || due.month != month) continue;
      if (first == null || due.compareTo(first) < 0) first = due;
    }
    return first;
  }

  /// Obligaciones con fecha desde [from] inclusive, de la mas proxima a la
  /// mas lejana.
  ///
  /// El orden es estable: dos que vencen el mismo dia conservan el orden de
  /// la Cartelera. `List.sort` no garantiza estabilidad, por eso se ordena
  /// con el indice como desempate.
  List<TaxObligation> upcoming({required CalendarDay from}) {
    final dated =
        [
          for (var i = 0; i < _all.length; i++)
            if (_all[i].dueDate case final due? when due.compareTo(from) >= 0)
              (i, due, _all[i]),
        ]..sort((a, b) {
          final byDate = a.$2.compareTo(b.$2);
          return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
        });
    return [for (final (_, _, obligation) in dated) obligation];
  }

  /// Dia del primer compromiso no vencido desde [from] inclusive: el dia en
  /// que abre el Calendario (INI-20). Los pagados no cuentan, ya no son un
  /// compromiso. `null` si no queda ninguno con fecha.
  CalendarDay? firstPendingDay({required CalendarDay from}) {
    for (final obligation in upcoming(from: from)) {
      if (obligation.status != ObligationStatus.completed) {
        return obligation.dueDate;
      }
    }
    return null;
  }

  /// Obligaciones sin fecha limite conocida, en el orden de entrada.
  List<TaxObligation> get undated => [
    for (final obligation in _all)
      if (obligation.dueDate == null) obligation,
  ];
}
