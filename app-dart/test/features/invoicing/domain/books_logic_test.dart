import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';

import '../book_test_support.dart';

BookEntry _entry({
  String name = 'CLIENTE C.A.',
  String number = '000001',
  BookAmounts amounts = const BookAmounts(total: 11600),
}) => BookEntry(
  position: 1,
  id: 'a',
  entryClass: BookEntryClass.document,
  type: BookEntryType.invoice,
  number: number,
  date: DateTime.parse('2026-10-06T10:40:00-04:00'),
  counterpartyTaxId: 'J-30456789-1',
  counterpartyName: name,
  amounts: amounts,
);

Book _book(List<BookEntry> entries) => Book(
  taxId: bookTaxId,
  kind: BookKind.sales,
  period: '202610',
  state: PeriodState.open,
  count: entries.length,
  totals: const BookAmounts(total: 11600),
  entries: entries,
);

void main() {
  group('periodos', () {
    test('el mes en curso es el de Caracas, no el de UTC', () {
      expect(caracasPeriod(DateTime.utc(2026, 12, 1, 3, 59)), '202611');
      expect(caracasPeriod(DateTime.utc(2026, 12, 1, 4)), '202612');
    });

    test('los meses del selector cruzan el año hacia atras', () {
      final options = recentPeriods(DateTime.utc(2027, 2, 10), count: 4);

      expect(options.map((o) => o.period), [
        '202702',
        '202701',
        '202612',
        '202611',
      ]);
      expect(options.map((o) => o.ended), [false, true, true, true]);
      expect(options.every((o) => o.state == PeriodState.open), isTrue);
    });

    test('rotulan el mes y el año', () {
      expect(periodName('202611'), 'Noviembre 2026');
      expect(periodName('202601'), 'Enero 2026');
      expect(periodMonthName('202610'), 'octubre');
      expect(periodSlash('202610'), '10/2026');
      expect(periodStamp('202610'), '2026-10');
    });

    test('el siguiente de diciembre es enero del año que viene', () {
      expect(nextPeriod('202610'), '202611');
      expect(nextPeriod('202612'), '202701');
    });

    test('el mas reciente no depende del orden de llegada', () {
      const open = PeriodState.open;
      final options = [
        const BookPeriodOption(period: '202609', state: open, ended: true),
        const BookPeriodOption(period: '202611', state: open, ended: false),
        const BookPeriodOption(period: '202610', state: open, ended: true),
      ];

      expect(latestPeriod(options), '202611');
      expect(latestPeriod(const []), isNull);
    });

    test('los asientos se cuentan en letras hasta diez', () {
      expect(entriesLabel(1), 'un asiento');
      expect(entriesLabel(3), 'tres asientos');
      expect(entriesLabel(24), '24 asientos');
      expect(entriesLabelCapitalized(5), 'Cinco asientos');
    });

    test('el archivo lleva el mes con guion', () {
      expect(
        bookFileName(BookKind.sales, '202610', 'csv'),
        'libro-de-ventas-2026-10.csv',
      );
      expect(
        bookFileName(BookKind.purchases, '202610', 'pdf'),
        'libro-de-compras-2026-10.pdf',
      );
    });
  });

  group('marcas y cierre', () {
    test('las marcas salen en el orden del prototipo', () {
      final marked = BookEntry(
        position: 2,
        id: 'b',
        entryClass: BookEntryClass.document,
        type: BookEntryType.creditNote,
        number: '2',
        date: DateTime.utc(2026, 10),
        counterpartyTaxId: 'J-1',
        counterpartyName: 'X',
        amounts: const BookAmounts(),
        annulled: true,
        isAnnulmentNote: true,
        afterClosing: true,
        affectsNumber: '000001',
      );

      expect(bookEntryMarks(marked), [
        'Anulada',
        'Anulación',
        'Después del cierre',
      ]);
      expect(bookEntryReference(marked), 'Afecta la factura Nº 000001');
      expect(bookEntryMarks(_entry()), isEmpty);
    });

    test('un mes cerrado con algo posterior ya no coincide', () {
      final open = periodOctober();
      final closed = BookPeriod(
        period: '202610',
        state: PeriodState.closed,
        ended: true,
        closedAt: DateTime.utc(2026, 11, 10),
        entriesAfterClosing: 1,
        needsSubstitute: true,
        summary: open.summary,
        declared: open.summary,
      );

      expect(booksDifferFromDeclared(closed), isTrue);
      expect(booksDifferFromDeclared(open), isFalse);
    });
  });

  group('bookXlsx', () {
    String part(List<int> bytes, String name) {
      final file = ZipDecoder().decodeBytes(bytes).findFile(name);
      expect(file, isNotNull, reason: name);
      return utf8.decode(file!.content);
    }

    test('es un .zip con las partes minimas de un libro de Excel', () {
      final bytes = bookXlsx(salesOctober(), 'EMPRESA, C.A.');
      final names = [for (final f in ZipDecoder().decodeBytes(bytes)) f.name];

      expect(
        names,
        containsAll([
          '[Content_Types].xml',
          '_rels/.rels',
          'xl/workbook.xml',
          'xl/_rels/workbook.xml.rels',
          'xl/styles.xml',
          'xl/worksheets/sheet1.xml',
        ]),
      );
      expect(
        part(bytes, 'xl/workbook.xml'),
        contains('name="Libro de Ventas"'),
      );
    });

    test('titulo, encabezado, un asiento por fila y totales', () {
      final sheet = part(
        bookXlsx(salesOctober(), 'EMPRESA, C.A.'),
        'xl/worksheets/sheet1.xml',
      );

      expect(sheet, contains('Libro de Ventas · 10/2026'));
      expect(sheet, contains('EMPRESA, C.A.'));
      expect(sheet, contains('V000000010'));
      expect(sheet, contains('Comprobante de retención'));
      expect(sheet, contains('IVA 16 % (BASE ADIC.)'));
      // titulo, linea en blanco, encabezado, 5 asientos y totales.
      expect(RegExp('<row r="').allMatches(sheet), hasLength(9));
      expect(sheet, contains('Totales del período · 5 asientos'));
      expect(sheet, contains('<pane ySplit="3"'));
    });

    test('los montos son numeros con punto decimal, no texto', () {
      final book = salesOctober();
      final sheet = part(
        bookXlsx(book, 'T'),
        'xl/worksheets/sheet1.xml',
      );
      final total = book.totals.of(BookAmountColumn.total);
      final cents = (total.abs() % 100).toString().padLeft(2, '0');
      final text = '${total.abs() ~/ 100}.$cents';

      expect(sheet, contains('<v>${total < 0 ? '-' : ''}$text</v>'));
      expect(
        sheet,
        isNot(contains('t="inlineStr"><is><t xml:space="preserve">$text')),
      );
    });

    test('la nota de credito sale en negativo', () {
      final sheet = part(
        bookXlsx(salesOctober(), 'T'),
        'xl/worksheets/sheet1.xml',
      );

      expect(RegExp(r'<v>-\d+\.\d{2}</v>').hasMatch(sheet), isTrue);
    });

    test('un texto con formula o con marcas XML no se rompe ni se ejecuta', () {
      final sheet = part(
        bookXlsx(
          _book([_entry(name: '=1+1 <b> & "x"')]),
          'T',
        ),
        'xl/worksheets/sheet1.xml',
      );

      expect(sheet, contains('=1+1 &lt;b&gt; &amp; &quot;x&quot;'));
      expect(sheet, isNot(contains('<f>')));
    });
  });

  group('bookCsv', () {
    test('lleva BOM, titulo, encabezado, un asiento por fila y totales', () {
      final csv = bookCsv(salesOctober(), 'EMPRESA, C.A.');
      final lines = csv.split('\r\n');

      expect(csv.startsWith('﻿'), isTrue);
      expect(lines.first, contains('Libro de Ventas · 10/2026'));
      expect(lines.first, contains('V000000010'));
      expect(lines[1], '');
      expect(lines[2].split(';'), hasLength(24));
      expect(lines[2], startsWith('Nº;Fecha;Tipo;Número'));
      expect(
        lines[2],
        contains('Cliente;Comprobante de retención;Fecha de retención;'),
      );
      expect(
        lines[2],
        contains(
          [
            'BASE 16 % + 15 % ADIC.',
            'IVA 16 % (BASE ADIC.)',
            'IVA 15 % ADIC.',
            'IVA RETENIDO',
            'Observación',
          ].join(';'),
        ),
      );
      // titulo, linea en blanco, encabezado, 5 asientos, totales, cierre.
      expect(lines, hasLength(10));
      expect(lines.last, '');
      expect(lines[8], startsWith('Totales del período · 5 asientos'));
    });

    test('los decimales van con coma y la nota de credito en negativo', () {
      final purchases = bookCsv(purchasesOctober(), 'EMPRESA, C.A.');
      final sales = bookCsv(salesOctober(), 'EMPRESA, C.A.');

      expect(purchases, contains('55502,52'));
      expect(purchases, contains('13687,52'));
      expect(purchases, isNot(contains('55502.52')));
      final note = sales.split('\r\n')[5].split(';');
      expect(note[2], 'Nota de crédito');
      expect(note[10], '-9860,00');
      expect(note[5], '000001');
    });

    test('un nombre que empieza como formula lleva una comilla delante', () {
      final csv = bookCsv(
        _book([
          _entry(name: '=HYPERLINK("http://x")'),
          _entry(name: '+cmd', number: '2'),
          _entry(name: '@SUM(A1)', number: '3'),
          _entry(name: 'NORMAL', number: '4'),
        ]),
        'Titular',
      );

      expect(csv, contains("'=HYPERLINK"));
      expect(csv, contains(";'+cmd;"));
      expect(csv, contains(";'@SUM(A1);"));
      expect(csv, contains(';NORMAL;'));
      expect(csv, isNot(contains(';=HYPERLINK')));
    });

    test(
      'los montos negativos no se tocan y el punto y coma se entrecomilla',
      () {
        expect(neutralizeFormula('-12,50'), '-12,50');
        expect(neutralizeFormula('-abc'), "'-abc");
        expect(neutralizeFormula('hola'), 'hola');
        final csv = bookCsv(_book([_entry(name: 'A;B "C"')]), 'T');
        expect(csv, contains('"A;B ""C"""'));
      },
    );

    test('lleva el comprobante de retencion y su fecha', () {
      final csv = bookCsv(purchasesCoreDecember(), 'AGENTE');
      final row = csv.split('\r\n')[3].split(';');

      expect(row[8], '20261200000001');
      expect(row[9], '08/12/2026');
    });
  });

  group('saldo del mes contra el core', () {
    Book sales({int debit = 100000, int? withheld = 20000}) => Book(
      taxId: bookTaxId,
      kind: BookKind.sales,
      period: '202611',
      state: PeriodState.open,
      count: 3,
      totals: const BookAmounts(),
      entries: const [],
      fiscalDebit: debit,
      withheldByBuyers: withheld,
    );
    Book purchases(int? credit) => Book(
      taxId: bookTaxId,
      kind: BookKind.purchases,
      period: '202611',
      state: PeriodState.open,
      count: 2,
      totals: const BookAmounts(),
      entries: const [],
      deductibleCredit: credit,
    );

    test('debito menos creditos menos retenciones', () {
      final summary = coreMonthSummary(sales(), purchases(30000))!;

      expect(summary.quota, 70000);
      expect(summary.deductedWithholdings, 20000);
      expect(summary.balanceToPay, 50000);
      expect(summary.excessCredit, 0);
      expect(summary.excessWithholdings, 0);
      expect(summary.previousCredit, 0);
      expect(summary.salesCount, 3);
      expect(summary.purchasesCount, 2);
    });

    test('las retenciones no bajan el saldo de cero: sobran', () {
      final summary = coreMonthSummary(
        sales(debit: 50000, withheld: 40000),
        purchases(30000),
      )!;

      expect(summary.balanceToPay, 0);
      expect(summary.deductedWithholdings, 20000);
      expect(summary.excessWithholdings, 20000);
    });

    test('con mas creditos que debito queda credito a favor', () {
      final summary = coreMonthSummary(sales(), purchases(130000))!;

      expect(summary.quota, 0);
      expect(summary.excessCredit, 30000);
      expect(summary.deductedWithholdings, 0);
      expect(summary.excessWithholdings, 20000);
      expect(summary.balanceToPay, 0);
    });

    test('sin libro de compras o sin sus creditos no hay saldo', () {
      expect(coreMonthSummary(sales(), null), isNull);
      expect(coreMonthSummary(sales(), purchases(null)), isNull);
      expect(coreMonthSummary(salesOctober(), purchases(0)), isNull);
    });

    test('el mes armado esta abierto y sin lo declarado', () {
      final period = coreBookPeriod(
        '202611',
        sales(),
        purchases(0),
        ended: true,
      )!;

      expect(period.period, '202611');
      expect(period.state, PeriodState.open);
      expect(period.ended, isTrue);
      expect(period.declared, isNull);
      expect(period.summary.balanceToPay, 80000);
    });
  });

  group('Forma 30 y renglones', () {
    test('solo las alicuotas con montos, la general siempre', () {
      final forma30 = salesCoreNovember().forma30!;

      expect(forma30VisibleRates(forma30.total), [
        Forma30Rate.general,
        Forma30Rate.additional,
      ]);
      expect(forma30VisibleRates(forma30.nonContributors), [
        Forma30Rate.general,
      ]);
    });

    test('el IVA de la adicional va partido; el exento no lleva', () {
      const line = Forma30Line(
        base: 100000,
        vat: 31000,
        vatGeneralPart: 16000,
        vatAdditionalPart: 15000,
      );

      expect(
        forma30VatText(line, Forma30Rate.additional),
        'IVA 16 % 160,00 + 15 % 150,00',
      );
      expect(forma30VatText(line, Forma30Rate.general), 'IVA 310,00');
      expect(forma30VatText(line, Forma30Rate.exempt), isNull);
    });

    test('el asiento rotula la adicional y la retencion con su fecha', () {
      final entry = purchasesCoreDecember().entries.single;

      expect(
        bookAdditionalRateText(entry),
        '16 % + 15 % adic.: base 1.000,00, IVA 16 % 160,00 + 15 % 150,00',
      );
      expect(
        bookWithholdingText(entry),
        'Retención: comprobante Nº 20261200000001 del 08/12/2026, IVA '
        'retenido 232,50',
      );
      expect(bookAdditionalRateText(_entry()), isNull);
      expect(bookWithholdingText(_entry()), isNull);
    });
  });
}
