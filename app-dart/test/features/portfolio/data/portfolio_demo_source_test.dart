import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/portfolio/data/portfolio_demo_source.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

void main() {
  // Dos pantallas contiguas no pueden dar dos cuentas de los mismos documentos.
  test('cada obligacion demo lleva dueDate igual a su deadline', () {
    for (final obligation in <TaxObligation>[
      ...PortfolioDemoSource.personalObligations,
      ...PortfolioDemoSource.companyObligations,
    ]) {
      final due = obligation.dueDate;
      expect(due, isNotNull, reason: '${obligation.id} sin dueDate');
      final day = due!.day.toString().padLeft(2, '0');
      final month = due.month.toString().padLeft(2, '0');
      expect(
        obligation.deadline,
        '$day/$month/${due.year}',
        reason: '${obligation.id}: el calendario y la Cartelera discrepan',
      );
    }
  });
}
