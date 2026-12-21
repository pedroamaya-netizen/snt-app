/// Como se leen las obligaciones de `GET /api/obligaciones/calendario`, en un
/// solo lugar.
///
/// Las muestran la pestaña Calendario y el aviso del Inicio, y viven en `core`
/// (regla 6 de CLAUDE.md) para que no puedan discrepar: con dos copias, el
/// Inicio podria anunciar como proxima una obligacion que el Calendario da
/// por pagada. Cada feature convierte el resultado a su entity en su `data/`.
library;

import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/obligation_naming.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';

/// Etiqueta de una obligacion del calendario (decision de Ezequiel,
/// 2026-11-06, sobre los estados del diseno; «Vencido» desde el contrato
/// del 2026-11-25).
enum CalendarObligationState {
  /// `vencida`: sin pagar y con la fecha ya pasada. Gana sobre la
  /// prioridad, que en una vencida llega `ALTA`.
  overdue,

  /// Prioridad `ALTA`: vence en 7 dias o menos.
  soon,

  /// Prioridad `MEDIA` o `BAJA`.
  pending,

  /// Ya pagada.
  paid,
}

/// La proxima obligacion sin pagar de [obligations], o `null`.
///
/// Por fecha de vencimiento; los empates conservan el orden del backend. Las
/// que no traen fecha no cuentan: no se puede decir cuando vencen. Las
/// vencidas tampoco: ya no son la proxima.
CalendarObligationDto? nextUnpaidObligation(
  List<CalendarObligationDto> obligations,
) {
  CalendarObligationDto? next;
  DateTime? nextDue;
  for (final obligation in obligations) {
    final due = obligation.dueDate;
    if (obligation.pagado || obligation.vencida || due == null) continue;
    if (nextDue == null || due.isBefore(nextDue)) {
      next = obligation;
      nextDue = due;
    }
  }
  return next;
}

/// Reglas de lectura de una obligacion del calendario.
extension CalendarObligationRules on CalendarObligationDto {
  /// Id estable en la app: impuesto, periodo, porcion y vencimiento. El
  /// backend no manda uno, y esos cuatro no se repiten en el calendario.
  String get routeId => [
    'calendario',
    impuesto ?? 'x',
    periodo ?? 'x',
    porcion ?? 'x',
    fechaVencimiento ?? 'x',
  ].join('-');

  /// Fecha tope de pago, o `null` si no se lee.
  DateTime? get dueDate => parseIsoDate(fechaVencimiento);

  /// Impuesto corto (`IVA`, `ISLR estimada`…): ver [taxLabelFor].
  String get taxLabel => taxLabelFor(impuesto: impuesto, nombre: nombre);

  /// Periodo legible: `202610` → `octubre 2026`, o `null`.
  String? get periodLabel => fiscalPeriodLabel(periodo);

  /// "IVA — Período octubre 2026", como en la Cartelera.
  String get displayTitle => obligationDisplayTitle(
    impuesto: impuesto,
    nombre: nombre,
    periodo: periodo,
  );

  /// "IVA de octubre 2026", para una frase ("… vence el 16/11/2026").
  String get shortTitle => obligationShortTitle(
    impuesto: impuesto,
    nombre: nombre,
    periodo: periodo,
  );

  /// Etiqueta del diseno segun `pagado`, `vencida` y `prioridad`. La de
  /// vencida sale del backend y no de comparar fechas en el telefono, que
  /// puede tener otra hora.
  CalendarObligationState get state => switch ((pagado, vencida, prioridad)) {
    (true, _, _) => CalendarObligationState.paid,
    (false, true, _) => CalendarObligationState.overdue,
    (false, false, 'ALTA') => CalendarObligationState.soon,
    _ => CalendarObligationState.pending,
  };

  /// Monto ya formateado, o `null` si el backend no lo informa.
  String? get amountLabel => switch (montoEstimado) {
    final amount? => formatBolivaresAmount(amount),
    null => null,
  };
}
