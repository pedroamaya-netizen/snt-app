import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';

void main() {
  group('TaxAccountPageDto', () {
    test('lee la pagina y sus elementos', () {
      final page = TaxAccountPageDto.fromJson(
        const {
          'contenido': FakeTaxAccountSource.commitmentsExample,
          'pagina': 0,
          'tamano': 20,
          'totalItems': 6,
          'totalPaginas': 1,
        },
        PaymentCommitmentDto.fromJson,
      );

      expect(page.content, hasLength(6));
      expect(page.page, 0);
      expect(page.size, 20);
      expect(page.totalItems, 6);
      expect(page.totalPages, 1);
      expect(page.hasNext, isFalse);
    });

    test('la pagina vacia del backend no es un error', () {
      // Es la respuesta publicada de no conciliados.
      final page = TaxAccountPageDto.fromJson(
        const {
          'contenido': <dynamic>[],
          'pagina': 0,
          'tamano': 20,
          'totalItems': 0,
          'totalPaginas': 0,
        },
        UnreconciledPaymentDto.fromJson,
      );

      expect(page.content, isEmpty);
      expect(page.hasNext, isFalse);
    });

    test('hasNext mientras quede una pagina', () {
      final page = TaxAccountPageDto.fromJson(
        const {'contenido': <dynamic>[], 'pagina': 0, 'totalPaginas': 2},
        UnreconciledPaymentDto.fromJson,
      );

      expect(page.hasNext, isTrue);
    });
  });

  test('PaymentCommitmentDto refleja el ejemplo publicado', () {
    final dto = PaymentCommitmentDto.fromJson(
      FakeTaxAccountSource.commitmentsExample[1],
    );

    expect(dto.impuesto, '30');
    expect(dto.renta, 'IVA');
    expect(dto.periodo, '01/2025');
    expect(dto.tipoDocumento, 'Pago Declaracion');
    expect(dto.nroDocumento, '2600000083');
    expect(dto.concepto, 'TOTAL A PAGAR IVA');
    expect(dto.fechaVencimiento, isNull);
    expect(dto.monto, 126341.76);
    expect(
      dto.situacion,
      'Porcion:  1/1 Pendiente De Cancelacion - Vencido',
    );
    expect(dto.idCompromiso, 339737613);
  });

  test('AccountTransactionDto refleja el ejemplo publicado', () {
    final dto = AccountTransactionDto.fromJson(
      FakeTaxAccountSource.transactionsExample[1],
    );

    expect(dto.impuesto, '28');
    expect(dto.renta, 'ISLR');
    expect(dto.codSituacion, '20');
    expect(dto.naturaleza, 'DB');
    expect(dto.monto, 0);
    expect(dto.fechaOperacion, isNull);
    expect(dto.mostrarNumeroCertificado, isTrue);
  });

  test('UnreconciledPaymentDto lee los campos de PartidaNoConciliadaDto', () {
    // No hay ejemplo publicado con datos: los nombres salen del record Java.
    final dto = UnreconciledPaymentDto.fromJson(const {
      'impuesto': '30',
      'renta': 'IVA',
      'nroDocumento': '123',
      'periodo': '01/2016',
      'fechaRecaudacion': '2026-02-10',
      'fechaOperacion': null,
      'monto': 1500.5,
      'descripcion': 'PAGO',
    });

    expect(dto.periodo, '01/2016');
    expect(dto.fechaRecaudacion, '2026-02-10');
    expect(dto.monto, 1500.5);
  });
}
