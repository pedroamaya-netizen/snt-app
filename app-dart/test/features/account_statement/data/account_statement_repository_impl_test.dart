import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/features/account_statement/data/account_statement_repository_impl.dart';
import 'package:seniat/features/account_statement/data/tax_catalog_labels.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';

class _MockTaxAccount extends Mock implements TaxAccountSource {}

void main() {
  late _MockTaxAccount source;
  late AccountStatementRepositoryImpl repository;
  final from = DateTime(2025, 11, 2);
  final to = DateTime(2026, 11, 2);

  setUp(() {
    source = _MockTaxAccount();
    repository = AccountStatementRepositoryImpl(taxAccount: source);
  });

  group('transacciones', () {
    void answer(List<Map<String, dynamic>> rows) =>
        when(
          () => source.transactions(from: from, to: to),
        ).thenAnswer(
          (_) async => Success([
            for (final row in rows) AccountTransactionDto.fromJson(row),
          ]),
        );

    test(
      'muestra todas: pendientes, en cero y negativas, como el portal',
      () async {
        answer([
          {
            'impuesto': '30',
            'renta': 'IVA',
            'periodo': '03/2025',
            'codSituacion': '00',
            'monto': 337957.23,
            'fechaOperacion': '2026-04-15',
          },
          {
            'impuesto': '28',
            'renta': 'ISLR',
            'periodo': '12/2025',
            'codSituacion': '20',
            'monto': 0,
            'fechaOperacion': '2026-03-31',
          },
          {
            'impuesto': '26',
            'periodo': '12/2025',
            'monto': -5400000,
            'naturaleza': 'CR',
            'fechaOperacion': '2026-05-02',
          },
        ]);

        final result = await repository.transactions(from: from, to: to);
        final rows = (result as Success<List<AccountTransaction>>).value;

        expect(rows, hasLength(3));
        expect(rows.map((row) => row.amount), [-5400000, 337957.23, 0]);
      },
    );

    test(
      'el titulo es el impuesto y el periodo, no el texto del cursor',
      () async {
        answer([
          {
            'impuesto': '30',
            'renta': 'IVA',
            'periodo': '03/2025',
            'descripcionTransaccion':
                'TOTAL A PAGAR IVAOriginal   Periodo: 03/2025',
          },
          {'impuesto': '28', 'renta': 'ISLR', 'periodo': '12/2025'},
          {'impuesto': '20', 'renta': 'IGTF'},
        ]);

        final result = await repository.transactions(from: from, to: to);
        final rows = (result as Success<List<AccountTransaction>>).value;

        expect(rows.map((row) => row.title), [
          'IVA de marzo 2025',
          'ISLR estimada de diciembre 2025',
          'IGTF',
        ]);
        expect(rows.map((row) => row.group), [
          TaxGroup.vat,
          TaxGroup.incomeTax,
          TaxGroup.igtf,
        ]);
      },
    );

    test('lleva las columnas del portal, con acentos en el tipo', () async {
      answer([
        {
          'impuesto': '30',
          'renta': 'IVA',
          'periodo': '03/2025',
          'tipoDocumento': 'Declaracion',
          'nroDocumento': '2500544970',
          'concepto': 'Total A Pagar Iva',
          'fechaOperacion': '2026-04-15',
          'origen': 'Internet',
          'monto': 10,
        },
      ]);

      final result = await repository.transactions(from: from, to: to);
      final row = (result as Success<List<AccountTransaction>>).value.single;

      expect(row.documentType, 'Declaración');
      expect(row.documentNumber, '2500544970');
      expect(row.concept, 'Total A Pagar Iva');
      expect(row.period, '03/2025');
      expect(row.date, DateTime(2026, 4, 15));
      expect(row.origin, 'Internet');
      expect(row.taxCode, '30');
    });

    test('de la mas reciente a la mas antigua; sin fecha, al final', () async {
      answer([
        {'impuesto': '30', 'periodo': '01/2026'},
        {
          'impuesto': '30',
          'periodo': '02/2026',
          'fechaOperacion': '2026-02-15',
        },
        {
          'impuesto': '30',
          'periodo': '03/2026',
          'fechaOperacion': '2026-03-15',
        },
      ]);

      final result = await repository.transactions(from: from, to: to);
      final rows = (result as Success<List<AccountTransaction>>).value;

      expect(rows.map((row) => row.period), ['03/2026', '02/2026', '01/2026']);
    });

    test('un error del servicio llega como Error', () async {
      when(() => source.transactions(from: from, to: to)).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      expect(
        await repository.transactions(from: from, to: to),
        isA<Error<List<AccountTransaction>>>(),
      );
    });
  });

  test(
    'compromisos: del vencimiento mas cercano, sin fecha al final',
    () async {
      when(source.commitments).thenAnswer(
        (_) async => Success([
          PaymentCommitmentDto.fromJson(const {
            'impuesto': '30',
            'renta': 'IVA',
            'periodo': '10/2026',
            'idCompromiso': 1,
          }),
          PaymentCommitmentDto.fromJson(const {
            'impuesto': '30',
            'renta': 'IVA',
            'periodo': '11/2026',
            'fechaVencimiento': '2026-12-15',
            'idCompromiso': 2,
            'nroDocumento': 'CP-2',
          }),
          PaymentCommitmentDto.fromJson(const {
            'impuesto': '44',
            'renta': 'ISLR',
            'periodo': '12/2026',
            'fechaVencimiento': '2026-10-31',
            'idCompromiso': 3,
          }),
        ]),
      );

      final result = await repository.commitments();
      final rows = (result as Success<List<PaymentCommitment>>).value;

      expect(rows.map((row) => row.title), [
        'ISLR de diciembre 2026',
        'IVA de noviembre 2026',
        'IVA de octubre 2026',
      ]);
      expect(rows[1].originDocument, 'CP-2');
      expect(rows.first.dueDate, DateTime(2026, 10, 31));
      expect(rows.map((row) => row.commitmentId), [3, 2, 1]);
    },
  );

  test('no conciliados: la fecha de pago es la de recaudacion', () async {
    when(() => source.unreconciled(from: from, to: to)).thenAnswer(
      (_) async => Success([
        UnreconciledPaymentDto.fromJson(const {
          'impuesto': '35',
          'renta': 'RET IVA',
          'periodo': '06/2026',
          'fechaRecaudacion': '2026-07-15',
          'fechaOperacion': '2026-07-20',
          'nroDocumento': 'PAG-0412',
          'monto': 8100,
          'codigoBanco': 191,
          'nombreBanco': 'BANCO NACIONAL DE CREDITO C.A. (TEQUENDAMA, S.A)',
        }),
        UnreconciledPaymentDto.fromJson(const {
          'impuesto': '35',
          'periodo': '06/2026',
          'codigoBanco': null,
          'nombreBanco': null,
        }),
      ]),
    );

    final result = await repository.unreconciled(from: from, to: to);
    final rows = (result as Success<List<UnreconciledPayment>>).value;
    final row = rows.first;

    expect(row.title, 'Retenciones de IVA de junio 2026');
    expect(row.paymentDate, DateTime(2026, 7, 15));
    expect(row.documentNumber, 'PAG-0412');
    expect(row.group, TaxGroup.withholding);
    expect(row.bank, 'Banco Nacional de Credito C.A. (Tequendama, S.A)');
    // Un pago sin banco (los dos en null, segun el contrato).
    expect(rows.last.bank, isNull);
  });

  group('planilla para pagar por internet', () {
    test('trae la planilla y los bancos con pagina https', () async {
      when(() => source.electronicPayment(339757845)).thenAnswer(
        (_) async => Success(
          ElectronicPaymentDto.fromJson(const {
            'idCompromiso': 339757845,
            'forma': '99030',
            'planilla': ' 2600001165 ',
            'monto': 10000,
            'fechaVencimiento': '2024-05-15',
            'bancos': [
              {'nombre': 'Bancamiga', 'url': 'https://www.bancamiga.com/'},
              // Lo que no se puede abrir no se ofrece.
              {'nombre': 'Banco HTTP', 'url': 'http://inseguro.example/'},
              {'nombre': 'Sin pagina'},
              {'url': 'https://sin-nombre.example/'},
              {'nombre': 'Rota', 'url': 'https://'},
              {'nombre': ' Banplus ', 'url': ' https://www.banplus.com/ '},
            ],
          }),
        ),
      );

      final result = await repository.paymentSlip(339757845);
      final slip = (result as Success<PaymentSlip>).value;

      expect(slip.slipNumber, '2600001165');
      expect(slip.amount, 10000);
      expect(slip.dueDate, DateTime(2024, 5, 15));
      expect(slip.banks.map((bank) => bank.name), ['Bancamiga', 'Banplus']);
      expect(slip.banks.last.site, Uri.parse('https://www.banplus.com/'));
    });

    test('un 404 llega como Error', () async {
      when(() => source.electronicPayment(1)).thenAnswer(
        (_) async => const Error(
          NotFoundFailure(message: 'No existe el compromiso de pago indicado.'),
        ),
      );

      final result = await repository.paymentSlip(1);

      expect(result, isA<Error<PaymentSlip>>());
    });
  });

  group('lista de impuestos', () {
    test('usa los textos del diseño por codigo', () async {
      when(source.taxCatalog).thenAnswer(
        (_) async => Success([
          for (final (code, description)
              in FakeTaxAccountSource.taxCatalogExample)
            TaxCatalogEntryDto(codigo: code, descripcion: description),
        ]),
      );

      final result = await repository.taxCatalog();
      final entries = (result as Success<List<TaxCatalogEntry>>).value;

      expect(entries, hasLength(31));
      expect(
        entries.first.label,
        '19-Declaración especial para la protección '
        'de las pensiones',
      );
      expect(
        entries.firstWhere((entry) => entry.code == '18').label,
        'Régimen de retención de lotería',
      );
      // Los 31 del portal tienen texto del diseño.
      for (final entry in entries) {
        expect(
          taxCatalogLabels.containsKey(entry.code),
          isTrue,
          reason: entry.code,
        );
      }
    });

    test('un codigo nuevo se muestra con mayuscula inicial y las siglas', () {
      expect(
        taxCatalogLabel('99', 'NUEVO IMPUESTO  DEL IVA '),
        'Nuevo impuesto del IVA',
      );
    });
  });
}
