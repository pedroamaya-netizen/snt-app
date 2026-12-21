import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_declaration_rules.dart';

/// Respuesta de `GET /api/estado-cuenta/transacciones` en dev
/// (2025-10-24 a 2026-10-24), tal cual llego, en el orden del backend.
///
/// Es el caso que obligo a agrupar: 8 filas que son 6 declaraciones, con
/// creditos en "Pendiente Conciliacion" que no son pagos pendientes.
const _devResponse = <Map<String, dynamic>>[
  {
    'impuesto': '30',
    'renta': 'IVA',
    'periodo': '05/2026',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600001120',
    'concepto': 'Total A Pagar Iva',
    'monto': 98.56,
    'situacion': 'Pendiente Conciliacion',
    'codSituacion': '00',
    'idDocumentoOrigen': 348336178,
    'naturaleza': 'DB',
  },
  {
    'impuesto': '30',
    'renta': 'IVA',
    'periodo': '07/2026',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600001118',
    'concepto': 'Excedente  De Credito Del Ejercicio',
    'monto': 43.84,
    'situacion': 'Pendiente Conciliacion',
    'codSituacion': '00',
    'idDocumentoOrigen': 348336171,
    'naturaleza': 'CR',
  },
  {
    'impuesto': '26',
    'renta': 'ISLR',
    'periodo': '12/2023',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600000061',
    'concepto': 'Impuesto Declarado',
    'monto': 0,
    'situacion': 'Conciliado',
    'codSituacion': '20',
    'idDocumentoOrigen': 348336173,
    'naturaleza': 'DB',
  },
  {
    'impuesto': '30',
    'renta': 'IVA',
    'periodo': '08/2026',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600001119',
    'concepto': 'Total A Pagar Iva',
    'monto': 38.72,
    'situacion': 'Pendiente Conciliacion',
    'codSituacion': '00',
    'idDocumentoOrigen': 348336175,
    'naturaleza': 'DB',
  },
  {
    'impuesto': '26',
    'renta': 'ISLR',
    'periodo': '12/2025',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600000060',
    'concepto': 'Impuesto Declarado',
    'monto': 0,
    'situacion': 'Conciliado',
    'codSituacion': '20',
    'idDocumentoOrigen': 348336172,
    'naturaleza': 'DB',
  },
  {
    'impuesto': '28',
    'renta': 'ISLR',
    'periodo': '12/2022',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600000021',
    'concepto': 'Declaracion Estimada Islr Personas Juridicas',
    'monto': 0,
    'situacion': 'Conciliado',
    'codSituacion': '20',
    'idDocumentoOrigen': 348336176,
    'naturaleza': 'DB',
  },
  {
    'impuesto': '26',
    'renta': 'ISLR',
    'periodo': '12/2023',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600000061',
    'concepto': 'Crédito Declarado',
    'monto': -5920,
    'situacion': 'Pendiente Conciliacion',
    'codSituacion': '00',
    'idDocumentoOrigen': 348336173,
    'naturaleza': 'CR',
  },
  {
    'impuesto': '30',
    'renta': 'IVA',
    'periodo': '07/2026',
    'tipoDocumento': 'Declaracion',
    'codTipoDocumento': '00',
    'nroDocumento': '2600001118',
    'concepto': 'Total A Pagar Iva',
    'monto': 0,
    'situacion': 'Conciliado',
    'codSituacion': '20',
    'idDocumentoOrigen': 348336171,
    'naturaleza': 'DB',
  },
];

/// Una fila de declaracion con lo minimo para armar cada caso.
AccountTransactionDto _row({
  String number = '100',
  String period = '01/2026',
  num amount = 0,
  String situation = '20',
  String nature = 'DB',
  String? taxCode = '30',
  String? docCode = '00',
  String? docType = 'Declaracion',
  int? originId,
}) => AccountTransactionDto(
  impuesto: taxCode,
  renta: 'IVA',
  periodo: period,
  tipoDocumento: docType,
  codTipoDocumento: docCode,
  nroDocumento: number,
  monto: amount,
  codSituacion: situation,
  naturaleza: nature,
  idDocumentoOrigen: originId,
);

void main() {
  final devRows = [
    for (final json in _devResponse) AccountTransactionDto.fromJson(json),
  ];

  group('declarationsFrom con la respuesta de dev', () {
    late final List<FiledDeclaration> declarations;
    setUpAll(() => declarations = declarationsFrom(devRows));

    test('8 filas son 6 declaraciones, una por documento', () {
      expect(declarations, hasLength(6));
    });

    test(
      'del periodo mas reciente al mas antiguo, con titulo por impuesto',
      () {
        expect(declarations.map((d) => d.title), [
          'IVA — Período agosto 2026',
          'IVA — Período julio 2026',
          'IVA — Período mayo 2026',
          'ISLR — Ejercicio 2025',
          'ISLR — Ejercicio 2023',
          'ISLR estimada — Ejercicio 2022',
        ]);
      },
    );

    test('con monto por pagar sin conciliar queda pendiente', () {
      expect(
        declarations[0],
        const FiledDeclaration(
          id: 'declaracion-30-2600001119',
          title: 'IVA — Período agosto 2026',
          paymentState: DeclarationPaymentState.pending,
          amountDue: 38.72,
          amountPaid: 0,
          credit: 0,
          documentNumber: '2600001119',
          taxCode: '30',
        ),
      );
      expect(declarations[2].paymentState, DeclarationPaymentState.pending);
      expect(declarations[2].amountDue, 98.56);
    });

    test('un credito sin conciliar no es un pago pendiente', () {
      // IVA 07/2026: "Total A Pagar" en 0 conciliado + excedente de credito.
      expect(
        declarations[1],
        const FiledDeclaration(
          id: 'declaracion-30-2600001118',
          title: 'IVA — Período julio 2026',
          paymentState: DeclarationPaymentState.nothingDue,
          amountDue: 0,
          amountPaid: 0,
          credit: 43.84,
          documentNumber: '2600001118',
          taxCode: '30',
        ),
      );
    });

    test('el credito se toma en valor absoluto aunque llegue negativo', () {
      // ISLR 2023: el "Crédito Declarado" llega en -5920.
      expect(declarations[4].credit, 5920);
      expect(declarations[4].paymentState, DeclarationPaymentState.nothingDue);
    });

    test('en cero y conciliada no habia nada que pagar', () {
      expect(declarations[3].paymentState, DeclarationPaymentState.nothingDue);
      expect(declarations[5].paymentState, DeclarationPaymentState.nothingDue);
      expect(declarations[5].credit, 0);
    });
  });

  group('declarationsFrom', () {
    test('con monto conciliado y nada pendiente esta pagada', () {
      final [declaration] = declarationsFrom([_row(amount: 1500)]);

      expect(declaration.paymentState, DeclarationPaymentState.paid);
      expect(declaration.amountPaid, 1500);
      expect(declaration.amountDue, 0);
    });

    test('una porcion sin conciliar la deja pendiente aunque otra se pago', () {
      final [declaration] = declarationsFrom([
        _row(amount: 1000),
        _row(amount: 250, situation: '00'),
      ]);

      expect(declaration.paymentState, DeclarationPaymentState.pending);
      expect(declaration.amountDue, 250);
      expect(declaration.amountPaid, 1000);
    });

    test('una situacion desconocida con monto cuenta como pendiente', () {
      final [declaration] = declarationsFrom([
        _row(amount: 80, situation: '10'),
      ]);

      expect(declaration.paymentState, DeclarationPaymentState.pending);
    });

    test('deja afuera lo que no es una declaracion', () {
      final declarations = declarationsFrom([
        _row(number: '1'),
        _row(number: '2', docCode: '05', docType: 'Planilla De Liquidacion'),
      ]);

      expect(declarations.map((d) => d.id), ['declaracion-30-1']);
    });

    test('sin codigo de tipo de documento decide por el texto', () {
      final declarations = declarationsFrom([
        _row(number: '1', docCode: null, docType: ' DECLARACIÓN '),
        _row(number: '2', docCode: null, docType: 'Resolucion'),
      ]);

      expect(declarations.map((d) => d.id), ['declaracion-30-1']);
    });

    test('el mismo numero en dos impuestos son dos declaraciones', () {
      final declarations = declarationsFrom([
        _row(number: '7'),
        _row(number: '7', taxCode: '26'),
      ]);

      expect(declarations, hasLength(2));
    });

    test('sin numero agrupa por documento de origen', () {
      final declarations = declarationsFrom([
        const AccountTransactionDto(
          codTipoDocumento: '00',
          idDocumentoOrigen: 99,
          monto: 10,
          codSituacion: '00',
          naturaleza: 'DB',
        ),
        const AccountTransactionDto(
          codTipoDocumento: '00',
          idDocumentoOrigen: 99,
          monto: 5,
          codSituacion: '00',
          naturaleza: 'CR',
        ),
      ]);

      expect(declarations.map((d) => d.id), ['declaracion-origen-99']);
      expect(declarations.single.amountDue, 10);
      expect(declarations.single.credit, 5);
    });

    test('sin ningun identificador cada fila es su propia declaracion', () {
      final declarations = declarationsFrom([
        const AccountTransactionDto(codTipoDocumento: '00'),
        const AccountTransactionDto(codTipoDocumento: '00'),
      ]);

      expect(declarations.map((d) => d.id), [
        'declaracion-sin-id-0',
        'declaracion-sin-id-1',
      ]);
    });

    test('a igual periodo va primero el documento de origen mas nuevo', () {
      final declarations = declarationsFrom([
        _row(number: 'viejo', originId: 10),
        _row(number: 'nuevo', originId: 20),
        _row(number: 'sin-origen'),
      ]);

      expect(declarations.map((d) => d.id), [
        'declaracion-30-nuevo',
        'declaracion-30-viejo',
        'declaracion-30-sin-origen',
      ]);
    });

    test('un periodo ilegible va al final, con el impuesto como titulo', () {
      final declarations = declarationsFrom([
        _row(number: '1', period: '2026'),
        _row(number: '2', period: '03/2026'),
      ]);

      expect(declarations.map((d) => d.title), [
        'IVA — Período marzo 2026',
        'IVA — Período 2026',
      ]);
    });

    test('sin impuesto ni periodo el titulo no queda vacio', () {
      final [declaration] = declarationsFrom([
        const AccountTransactionDto(codTipoDocumento: '00'),
      ]);

      expect(declaration.title, 'Declaración');
    });

    test('numero e impuesto sin los blancos del cursor', () {
      final [declaration] = declarationsFrom([
        const AccountTransactionDto(
          codTipoDocumento: '00',
          impuesto: ' 26 ',
          nroDocumento: ' 2600000061 ',
        ),
      ]);

      expect(declaration.documentNumber, '2600000061');
      expect(declaration.taxCode, '26');
    });

    test('sin numero ni impuesto quedan en null', () {
      final [declaration] = declarationsFrom([
        const AccountTransactionDto(codTipoDocumento: '00'),
      ]);

      expect(declaration.documentNumber, isNull);
      expect(declaration.taxCode, isNull);
    });

    test('lista vacia da lista vacia', () {
      expect(declarationsFrom(const []), isEmpty);
    });
  });

  group('lastYearWindow', () {
    test('de hoy hace un año hasta hoy, sin la hora', () {
      final window = lastYearWindow(DateTime(2026, 10, 24, 15, 30));

      expect(window.from, DateTime(2025, 10, 24));
      expect(window.to, DateTime(2026, 10, 24));
    });
  });
}
