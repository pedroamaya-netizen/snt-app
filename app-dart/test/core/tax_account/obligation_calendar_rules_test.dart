import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/obligation_calendar_rules.dart';

void main() {
  test('elige la primera impaga por fecha y conserva empates', () {
    const later = CalendarObligationDto(fechaVencimiento: '2026-12-15');
    const first = CalendarObligationDto(fechaVencimiento: '2026-11-16');
    const tied = CalendarObligationDto(fechaVencimiento: '2026-11-16');
    const paid = CalendarObligationDto(
      fechaVencimiento: '2026-11-01',
      pagado: true,
    );
    const undated = CalendarObligationDto();

    expect(
      nextUnpaidObligation([later, paid, undated, first, tied]),
      same(first),
    );
    expect(nextUnpaidObligation([paid, undated]), isNull);
  });

  test('una vencida no es la proxima', () {
    const overdue = CalendarObligationDto(
      fechaVencimiento: '2026-10-15',
      vencida: true,
    );
    const next = CalendarObligationDto(fechaVencimiento: '2026-12-15');

    expect(nextUnpaidObligation([overdue, next]), same(next));
    expect(nextUnpaidObligation([overdue]), isNull);
  });

  test('vencida gana sobre la prioridad; pagado gana sobre vencida', () {
    // El ejemplo del contrato: una vencida llega con prioridad ALTA.
    expect(
      const CalendarObligationDto(vencida: true, prioridad: 'ALTA').state,
      CalendarObligationState.overdue,
    );
    expect(
      const CalendarObligationDto(
        pagado: true,
        vencida: true,
        prioridad: 'ALTA',
      ).state,
      CalendarObligationState.paid,
    );
  });

  test('compone id, fecha, titulos y periodo', () {
    const iva = CalendarObligationDto(
      impuesto: '30',
      periodo: '202610',
      porcion: 1,
      fechaVencimiento: '2026-11-16',
    );

    expect(iva.routeId, 'calendario-30-202610-1-2026-11-16');
    expect(iva.dueDate, DateTime(2026, 11, 16));
    expect(iva.taxLabel, 'IVA');
    expect(iva.periodLabel, 'octubre 2026');
    expect(iva.displayTitle, 'IVA — Período octubre 2026');
    expect(iva.shortTitle, 'IVA de octubre 2026');
    expect(const CalendarObligationDto().routeId, 'calendario-x-x-x-x');
    expect(const CalendarObligationDto().dueDate, isNull);
  });

  test('rotula ISLR estimada y otros impuestos', () {
    expect(
      const CalendarObligationDto(impuesto: '28').taxLabel,
      'ISLR estimada',
    );
    expect(
      const CalendarObligationDto(impuesto: '29').taxLabel,
      'ISLR estimada',
    );
    expect(const CalendarObligationDto(impuesto: '25').taxLabel, 'ISLR');
    expect(
      const CalendarObligationDto(
        impuesto: '99',
        nombre: '99-OTRO   TRIBUTO',
      ).taxLabel,
      'Otro tributo',
    );
    expect(const CalendarObligationDto().taxLabel, 'Obligación tributaria');
    expect(
      const CalendarObligationDto(periodo: 'sin dato').periodLabel,
      'sin dato',
    );
    expect(const CalendarObligationDto().periodLabel, isNull);
    expect(const CalendarObligationDto().displayTitle, 'Obligación tributaria');
    expect(const CalendarObligationDto().shortTitle, 'Obligación tributaria');
  });

  test('pagado manda sobre prioridad y el monto incluye cero', () {
    expect(
      const CalendarObligationDto(pagado: true, prioridad: 'ALTA').state,
      CalendarObligationState.paid,
    );
    expect(
      const CalendarObligationDto(prioridad: 'ALTA').state,
      CalendarObligationState.soon,
    );
    expect(
      const CalendarObligationDto(prioridad: 'MEDIA').state,
      CalendarObligationState.pending,
    );
    expect(
      const CalendarObligationDto().state,
      CalendarObligationState.pending,
    );
    expect(const CalendarObligationDto().amountLabel, isNull);
    expect(
      const CalendarObligationDto(montoEstimado: 0).amountLabel,
      'Bs. 0,00',
    );
    expect(
      const CalendarObligationDto(montoEstimado: 1234.5).amountLabel,
      'Bs. 1.234,50',
    );
  });
}
