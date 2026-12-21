import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/tax_account/billboard_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/features/portfolio/data/billboard_mapper.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

void main() {
  final billboard = TaxBillboardDto.fromJson(
    FakeTaxAccountSource.billboardExample,
  ).toBillboard();

  group('toBillboard', () {
    test('lee la cobertura del calendario oficial', () {
      expect(billboard.coveredUntil, const CalendarDay(2027, 1, 15));
      expect(billboard.coveredUntilLabel, '15/01/2027');
    });

    test('conserva el orden del backend: la vencida primero', () {
      expect(billboard.due.map((o) => o.title), [
        'ISLR estimada — Período octubre 2026',
        'IVA — Período octubre 2026',
      ]);
      expect(billboard.paid.map((p) => p.date), [
        '30/10/2026',
        '15/10/2026',
        '14/10/2026',
      ]);
    });

    test('una VENCIDA es overdue, en rojo y con el monto que falta', () {
      final overdue = billboard.due.first;

      expect(overdue.id, 'OBLIGACION-29-202610-1');
      expect(overdue.kind, ObligationKind.incomeTax);
      expect(overdue.status, ObligationStatus.overdue);
      expect(overdue.priority, ObligationPriority.high);
      expect(overdue.deadline, '15/10/2026');
      expect(overdue.daysLeft, -19);
      expect(overdue.amount, 'Bs. 1.250,00');
      expect(overdue.isAmountEstimate, isFalse);
      expect(
        overdue.description,
        'Pago del ISLR estimada de octubre 2026, ya declarado.',
      );
    });

    test('una PROXIMA toma su prioridad y, sin declarar, no lleva monto', () {
      final upcoming = billboard.due.last;

      expect(upcoming.status, ObligationStatus.pending);
      expect(upcoming.priority, ObligationPriority.high);
      expect(upcoming.amount, isNull);
      expect(
        upcoming.description,
        'Declaración y pago del IVA de octubre 2026.',
      );
    });

    test('MEDIA y BAJA son media y baja', () {
      ObligationPriority priorityOf(String prioridad) => BillboardDueDto(
        impuesto: '30',
        fechaVencimiento: '2026-11-20',
        diasRestantes: 17,
        estado: 'PROXIMA',
        prioridad: prioridad,
      ).toObligation()!.priority;

      expect(priorityOf('MEDIA'), ObligationPriority.medium);
      expect(priorityOf('BAJA'), ObligationPriority.low);
    });

    test('una porcion que no es la primera se nombra', () {
      const dto = BillboardDueDto(
        impuesto: '28',
        periodo: '202612',
        porcion: 2,
        fechaVencimiento: '2026-11-30',
        diasRestantes: 27,
        estado: 'PROXIMA',
        prioridad: 'BAJA',
      );

      expect(
        dto.toObligation()!.description,
        'Declaración y pago del ISLR estimada de diciembre 2026. Porción 2.',
      );
    });

    test('sin id del servicio arma uno con impuesto, periodo y fecha', () {
      const dto = BillboardDueDto(
        impuesto: '30',
        periodo: '202610',
        fechaVencimiento: '2026-11-10',
        estado: 'PROXIMA',
      );

      expect(dto.toObligation()!.id, 'cartelera-30-202610-x-2026-11-10');
    });

    test('sin fecha de vencimiento se descarta', () {
      const dto = BillboardDueDto(impuesto: '30', estado: 'PROXIMA');

      expect(dto.toObligation(), isNull);
    });

    test('un PAGO lleva su monto; una DECLARACION nunca', () {
      expect(
        billboard.paid.first,
        const PaidObligation(
          title: 'ISLR estimada — Período noviembre 2026',
          date: '30/10/2026',
          isDeclaration: false,
          amount: 'Bs. 840,75',
        ),
      );
      final declaration = billboard.paid.last;
      expect(declaration.isDeclaration, isTrue);
      expect(declaration.amount, isNull);
      expect(declaration.title, 'Retenciones de IVA — Período septiembre 2026');
      expect(declaration.summary, 'Declarada y pagada el 14/10/2026');

      // Aunque el backend mandara un monto en una declaracion, no se muestra.
      const withAmount = BillboardPaidDto(
        origen: 'DECLARACION',
        impuesto: '30',
        fecha: '2026-10-14',
        monto: 99,
      );
      expect(withAmount.toPaid()!.amount, isNull);
    });

    test('un pago sin fecha se descarta', () {
      const dto = BillboardPaidDto(origen: 'PAGO', impuesto: '30', monto: 1);

      expect(dto.toPaid(), isNull);
    });
  });

  group('isIncompleteFrom', () {
    const today = CalendarDay(2026, 11, 3);

    test('sin cobertura puede faltar algo', () {
      expect(
        const TaxBillboard(due: [], paid: []).isIncompleteFrom(today),
        isTrue,
      );
    });

    test('una cobertura que no llega a 30 dias esta incompleta', () {
      const short = TaxBillboard(
        due: [],
        paid: [],
        coveredUntil: CalendarDay(2026, 12, 2),
      );
      const enough = TaxBillboard(
        due: [],
        paid: [],
        coveredUntil: CalendarDay(2026, 12, 3),
      );

      expect(short.isIncompleteFrom(today), isTrue);
      expect(enough.isIncompleteFrom(today), isFalse);
    });
  });

  group('billboardFailure', () {
    test('el 403 del servicio conserva su texto', () {
      const message =
          'Su tipo de cuenta no puede consultar la cartelera de obligaciones.';
      final failure = billboardFailure(
        const UnauthorizedFailure(
          message: message,
          code: 'BOARD_NOT_AUTHORIZED',
        ),
      );

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, message);
    });

    test('el 403 del gateway, sin code, dice que falta el permiso', () {
      final failure = billboardFailure(const UnauthorizedFailure());

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, forbiddenBillboardMessage);
    });

    test('un 500 del servicio muestra su texto', () {
      const message =
          'Ocurrió un error inesperado. Por favor, intente nuevamente más '
          'tarde.';
      final failure = billboardFailure(
        const ServerFailure(
          statusCode: 500,
          serverMessage: message,
          code: 'INTERNAL_ERROR',
        ),
      );

      expect(failure, isA<ServerFailure>());
      expect(failure.message, message);
      expect(failure.code, 'INTERNAL_ERROR');
    });

    test('el 504 del gateway dice que tardo demasiado', () {
      final failure = billboardFailure(const ServerFailure(statusCode: 504));

      expect(failure, isA<ServerFailure>());
      expect(failure.message, billboardTimeoutMessage);
    });

    test('el resto pasa tal cual', () {
      const network = NetworkFailure();
      const server = ServerFailure(statusCode: 500);
      const missing = ValidationFailure(
        message: 'No es posible armar su cartelera…',
        code: 'BOARD_REGISTRY_INCOMPLETE',
      );
      const notFound = NotFoundFailure(
        message: 'No encontramos al contribuyente en el padrón.',
      );

      expect(billboardFailure(network), same(network));
      expect(billboardFailure(server), same(server));
      expect(billboardFailure(missing), same(missing));
      expect(billboardFailure(notFound), same(notFound));
    });
  });
}
