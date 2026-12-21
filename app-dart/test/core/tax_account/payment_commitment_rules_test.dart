import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/payment_commitment_rules.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';

void main() {
  final examples = [
    for (final json in FakeTaxAccountSource.commitmentsExample)
      PaymentCommitmentDto.fromJson(json),
  ];

  group('routeId', () {
    test('sale de idCompromiso', () {
      expect(examples[1].routeId(0), 'compromiso-339737613');
    });

    test('sin idCompromiso usa el documento de origen y el numero', () {
      const dto = PaymentCommitmentDto(
        idDocumentoOrigen: 348325961,
        nroDocumento: '2600000101',
      );

      expect(dto.routeId(0), 'compromiso-348325961-2600000101');
    });

    test('sin ningun id del backend usa el indice y no queda vacio', () {
      expect(const PaymentCommitmentDto().routeId(3), 'compromiso-sin-id-3');
    });
  });

  group('displayTitle', () {
    test('impuesto y periodo como en el diseño', () {
      expect(examples[1].displayTitle, 'IVA — Período enero 2025');
    });

    test('sin periodo queda solo el impuesto, sin espacios sobrantes', () {
      expect(
        const PaymentCommitmentDto(renta: '  ISLR  ').displayTitle,
        'ISLR',
      );
    });

    test('sin impuesto ni periodo no queda vacio', () {
      expect(
        const PaymentCommitmentDto().displayTitle,
        'Compromiso de pago',
      );
    });
  });

  group('isOverdue', () {
    test('la situacion del ejemplo publicado esta vencida', () {
      expect(examples[0].isOverdue, isTrue);
    });

    test('no distingue mayusculas ni genero', () {
      expect(
        const PaymentCommitmentDto(situacion: 'PORCION 1/3 VENCIDA').isOverdue,
        isTrue,
      );
    });

    test('una situacion sin "vencido" no esta vencida', () {
      const dto = PaymentCommitmentDto(
        situacion: 'Porcion:  1/1 Pendiente De Cancelacion',
      );

      expect(dto.isOverdue, isFalse);
    });

    test('sin situacion no esta vencida', () {
      expect(const PaymentCommitmentDto().isOverdue, isFalse);
    });
  });

  group('mapCommitmentsInPeriodOrder', () {
    test('del periodo mas antiguo al mas reciente; empates en el orden '
        'del backend', () {
      final ordered = mapCommitmentsInPeriodOrder(
        examples,
        (dto, _) => dto.routeId(0),
      );

      expect(ordered, [
        'compromiso-339737613', // 01/2025, primero en el backend
        'compromiso-339737614', // 01/2025, segundo en el backend
        'compromiso-339737624', // 02/2026
        'compromiso-339737618', // 03/2026
        'compromiso-339737617', // 04/2026
        'compromiso-339737611', // 06/2026
      ]);
    });

    test('un periodo ilegible o ausente va al final', () {
      final ordered = mapCommitmentsInPeriodOrder(
        const [
          PaymentCommitmentDto(idCompromiso: 1, periodo: 'raro'),
          PaymentCommitmentDto(idCompromiso: 2),
          PaymentCommitmentDto(idCompromiso: 3, periodo: '05/2026'),
        ],
        (dto, _) => dto.idCompromiso,
      );

      expect(ordered, [3, 1, 2]);
    });

    test('pasa la posicion original, no la ordenada', () {
      // El indice es el respaldo del id de la ruta de detalle: si dependiera
      // del orden, el Inicio y la Cartelera podrian armar ids distintos para
      // el mismo compromiso.
      final indexes = mapCommitmentsInPeriodOrder(
        const [
          PaymentCommitmentDto(periodo: '06/2026'),
          PaymentCommitmentDto(periodo: '01/2025'),
        ],
        (_, index) => index,
      );

      expect(indexes, [1, 0]);
    });
  });
}
