import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/features/portfolio/data/calendar_obligation_mapper.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

void main() {
  test('el ejemplo publicado llega al calendario con cobertura', () {
    final schedule = ObligationCalendarDto.fromJson(
      FakeTaxAccountSource.obligationCalendarExample,
    ).toSchedule();

    expect(schedule.coveredUntil, const CalendarDay(2027, 1, 15));
    expect(schedule.obligations, hasLength(3));
    expect(schedule.obligations.first.id, 'calendario-30-202610-1-2026-11-16');
    expect(schedule.obligations.first.kind, ObligationKind.vat);
    expect(schedule.obligations.first.title, 'IVA — Período octubre 2026');
    expect(
      schedule.obligations.first.description,
      'Declaración y pago del IVA de octubre 2026.',
    );
    expect(schedule.obligations.first.dueDate, const CalendarDay(2026, 11, 16));
    expect(schedule.obligations.first.priority, ObligationPriority.medium);
    expect(schedule.obligations.first.status, ObligationStatus.pending);
  });

  test('descarta fechas ilegibles y mapea prioridad, pago y monto', () {
    const dto = ObligationCalendarDto(
      coveredUntil: 'ilegible',
      obligations: [
        CalendarObligationDto(fechaVencimiento: 'ilegible'),
        CalendarObligationDto(
          impuesto: '28',
          periodo: '202610',
          porcion: 2,
          fechaVencimiento: '2026-11-08',
          prioridad: 'ALTA',
          montoEstimado: 1234.5,
        ),
        CalendarObligationDto(
          impuesto: '99',
          fechaVencimiento: '2026-11-09',
          prioridad: 'BAJA',
        ),
        CalendarObligationDto(
          impuesto: '35',
          fechaVencimiento: '2026-11-10',
          prioridad: 'ALTA',
          pagado: true,
        ),
      ],
    );

    final schedule = dto.toSchedule();

    expect(schedule.coveredUntil, isNull);
    expect(schedule.obligations, hasLength(3));
    expect(schedule.obligations.first.kind, ObligationKind.incomeTax);
    expect(schedule.obligations.first.priority, ObligationPriority.high);
    expect(
      schedule.obligations.first.description,
      'Declaración y pago del ISLR estimada de octubre 2026. Porción 2.',
    );
    expect(schedule.obligations.first.amount, 'Bs. 1.234,50');
    expect(schedule.obligations.first.isAmountEstimate, isFalse);
    expect(schedule.obligations[1].kind, ObligationKind.otherTax);
    expect(schedule.obligations[1].priority, ObligationPriority.low);
    expect(schedule.obligations.last.kind, ObligationKind.withholding);
    expect(schedule.obligations.last.status, ObligationStatus.completed);
    expect(schedule.obligations.last.priority, ObligationPriority.low);
  });

  test('una vencida es overdue con prioridad alta', () {
    const dto = ObligationCalendarDto(
      obligations: [
        CalendarObligationDto(
          impuesto: '30',
          periodo: '202609',
          porcion: 1,
          fechaVencimiento: '2026-10-15',
          diasRestantes: -41,
          prioridad: 'ALTA',
          montoEstimado: 1250,
          vencida: true,
        ),
      ],
    );

    final obligation = dto.toSchedule().obligations.single;

    expect(obligation.status, ObligationStatus.overdue);
    expect(obligation.priority, ObligationPriority.high);
    expect(obligation.daysLeft, -41);
  });

  test('coveredFrom pasa tal cual al calendario', () {
    const dto = ObligationCalendarDto(obligations: []);

    expect(dto.toSchedule().coveredFrom, isNull);
    expect(
      dto.toSchedule(coveredFrom: const CalendarDay(2025, 11, 1)).coveredFrom,
      const CalendarDay(2025, 11, 1),
    );
  });
}
