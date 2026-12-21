import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

/// Lo que muestra la pestaña Calendario: las obligaciones con fecha y hasta
/// donde llega el calendario oficial.
///
/// Escrito a mano y no con freezed: tiene una lista (CLAUDE.md, seccion 7).
@immutable
class ObligationSchedule {
  /// Crea el calendario.
  const ObligationSchedule({
    required this.obligations,
    this.coveredFrom,
    this.coveredUntil,
  });

  /// Obligaciones desde [coveredFrom] hasta dentro de 12 meses, en el orden
  /// del backend.
  final List<TaxObligation> obligations;

  /// Primer dia pedido al calendario, o `null` si no hay limite que mostrar
  /// (la demo). Antes de ese dia no hay datos: la pantalla no deja ir a un
  /// mes anterior. Lo pasado solo trae IVA e ISLR.
  final CalendarDay? coveredFrom;

  /// Ultimo dia cargado en el calendario oficial, o `null` si no se informa
  /// (la demo, o un calendario vacio). Mas alla, que no haya fechas no
  /// significa que no haya obligaciones.
  final CalendarDay? coveredUntil;
}
