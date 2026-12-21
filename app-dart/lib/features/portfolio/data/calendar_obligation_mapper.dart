import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/obligation_calendar_rules.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/obligation_schedule.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

/// `GET /api/obligaciones/calendario` como el calendario de la pestaña.
///
/// El id, el titulo y la etiqueta salen de
/// `core/tax_account/obligation_calendar_rules.dart`, que comparte con el
/// aviso del Inicio. Una obligacion sin fecha legible se descarta: el
/// calendario solo sirve para ubicar fechas, y el backend siempre la manda.
extension ObligationCalendarMapping on ObligationCalendarDto {
  /// Calendario de dominio. [coveredFrom] es el `desde` con que se pidio.
  ObligationSchedule toSchedule({CalendarDay? coveredFrom}) =>
      ObligationSchedule(
        coveredFrom: coveredFrom,
        coveredUntil: switch (parseIsoDate(coveredUntil)) {
          final date? => CalendarDay.of(date),
          null => null,
        },
        obligations: [
          for (final obligation in obligations) ?obligation.toObligation(),
        ],
      );
}

/// Mapeo de una obligacion del calendario.
extension CalendarObligationMapping on CalendarObligationDto {
  /// Obligacion que representa, o `null` sin fecha de vencimiento.
  ///
  /// La etiqueta del diseno sale de [CalendarObligationRules.state]: pagada es
  /// [ObligationStatus.completed]; vencida, [ObligationStatus.overdue]
  /// ("Vencido"); prioridad `ALTA`, [ObligationPriority.high] ("Próximo"); el
  /// resto, pendiente.
  TaxObligation? toObligation() {
    final due = dueDate;
    if (due == null) return null;
    final state = this.state;
    return TaxObligation(
      id: routeId,
      kind: _kindOf(TaxGroup.of(impuesto)),
      title: displayTitle,
      description: _description(),
      priority: switch (state) {
        CalendarObligationState.soon ||
        CalendarObligationState.overdue => ObligationPriority.high,
        CalendarObligationState.pending when prioridad == 'MEDIA' =>
          ObligationPriority.medium,
        _ => ObligationPriority.low,
      },
      status: switch (state) {
        CalendarObligationState.paid => ObligationStatus.completed,
        CalendarObligationState.overdue => ObligationStatus.overdue,
        CalendarObligationState.soon ||
        CalendarObligationState.pending => ObligationStatus.pending,
      },
      deadline: formatIsoDate(fechaVencimiento),
      dueDate: CalendarDay.of(due),
      daysLeft: diasRestantes,
      amount: amountLabel,
      isAmountEstimate: false,
    );
  }

  /// "Declaración y pago del IVA de octubre 2026." La porcion se nombra
  /// solo si no es la primera: la renta estimada tiene varias por periodo.
  String _description() {
    final portion = porcion;
    final base = 'Declaración y pago del $shortTitle.';
    return portion != null && portion > 1 ? '$base Porción $portion.' : base;
  }
}

ObligationKind _kindOf(TaxGroup group) => switch (group) {
  TaxGroup.vat => ObligationKind.vat,
  TaxGroup.incomeTax => ObligationKind.incomeTax,
  TaxGroup.withholding => ObligationKind.withholding,
  TaxGroup.igtf || TaxGroup.other => ObligationKind.otherTax,
};
