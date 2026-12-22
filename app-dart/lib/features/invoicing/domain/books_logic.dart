import 'dart:typed_data';

import 'package:seniat/core/files/xlsx_writer.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

const _monthNames = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

const _countWords = [
  'cero',
  'un',
  'dos',
  'tres',
  'cuatro',
  'cinco',
  'seis',
  'siete',
  'ocho',
  'nueve',
  'diez',
];

/// Aviso legal al pie de la pantalla.
const booksLegalNote =
    'Libro llevado por medios electrónicos (Reglamento de la Ley del IVA, '
    'art. 73). El Excel lleva todas las columnas; el PDF lo arma el SENIAT '
    'con las que conoce la factura electrónica. Las notas de crédito restan. '
    'Las proformas no son documentos fiscales y no entran.';

/// El mes de [period] (`AAAAMM`), de 1 a 12.
int periodMonth(String period) => int.parse(period.substring(4));

/// El año de [period] (`AAAAMM`).
int periodYear(String period) => int.parse(period.substring(0, 4));

/// `202611` -> `Noviembre 2026`.
String periodName(String period) =>
    '${_monthNames[periodMonth(period) - 1]} ${periodYear(period)}';

/// `202611` -> `noviembre`, para ir dentro de una frase.
String periodMonthName(String period) =>
    _monthNames[periodMonth(period) - 1].toLowerCase();

/// `202611` -> `11/2026`.
String periodSlash(String period) =>
    '${period.substring(4)}/${period.substring(0, 4)}';

/// `202610` -> `2026-10`, para el nombre de un archivo.
String periodStamp(String period) =>
    '${period.substring(0, 4)}-${period.substring(4)}';

/// El periodo que sigue a [period]: `202612` -> `202701`.
String nextPeriod(String period) {
  final month = periodMonth(period);
  final year = periodYear(period);
  final nextMonth = month == 12 ? 1 : month + 1;
  final nextYear = month == 12 ? year + 1 : year;
  return '$nextYear${nextMonth.toString().padLeft(2, '0')}';
}

/// El periodo mas reciente de [options], o `null` si no hay ninguno.
///
/// No se fia del orden en que llegan: elige el mayor `AAAAMM`.
String? latestPeriod(List<BookPeriodOption> options) {
  String? latest;
  for (final option in options) {
    if (latest == null || option.period.compareTo(latest) > 0) {
      latest = option.period;
    }
  }
  return latest;
}

/// El mes (`AAAAMM`) de [moment] en hora de Caracas (UTC-4, sin horario de
/// verano): el 01/12 a las 02:00 UTC todavia es noviembre.
String caracasPeriod(DateTime moment) {
  final caracas = moment.toUtc().subtract(const Duration(hours: 4));
  return '${caracas.year}${caracas.month.toString().padLeft(2, '0')}';
}

/// Los [count] meses del selector que terminan en el de [now] (en hora de
/// Caracas), del mas reciente al mas antiguo. El mes en curso no esta
/// terminado; ninguno esta cerrado porque el core aun no cierra meses.
List<BookPeriodOption> recentPeriods(DateTime now, {int count = 12}) {
  final current = caracasPeriod(now);
  var year = periodYear(current);
  var month = periodMonth(current);
  return [
    for (var i = 0; i < count; i++)
      () {
        final option = BookPeriodOption(
          period: '$year${month.toString().padLeft(2, '0')}',
          state: PeriodState.open,
          ended: i > 0,
        );
        month = month == 1 ? 12 : month - 1;
        if (month == 12) year--;
        return option;
      }(),
  ];
}

/// `un asiento`, `tres asientos`, `24 asientos`: hasta diez en letras.
String entriesLabel(int n) {
  final number = n <= 10 ? _countWords[n] : '$n';
  return '$number ${n == 1 ? 'asiento' : 'asientos'}';
}

/// Como [entriesLabel], con mayuscula inicial.
String entriesLabelCapitalized(int n) {
  final text = entriesLabel(n);
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

/// Titulo del libro: `Libro de Ventas` o `Libro de Compras`.
String bookTitle(BookKind kind) => switch (kind) {
  BookKind.sales => 'Libro de Ventas',
  BookKind.purchases => 'Libro de Compras',
};

/// Encabezado de la columna de la otra parte.
String bookPartyLabel(BookKind kind) => switch (kind) {
  BookKind.sales => 'Cliente',
  BookKind.purchases => 'Proveedor',
};

/// Frase que explica cada libro.
String bookDescription(BookKind kind) => switch (kind) {
  BookKind.sales =>
    'Lo que emitiste, por fecha de emisión, y las retenciones que te '
        'hicieron.',
  BookKind.purchases =>
    'Lo que recibiste, por fecha de recepción, y las retenciones que '
        'hiciste.',
};

/// Nombre del archivo: `libro-de-ventas-2026-10.csv`.
String bookFileName(BookKind kind, String period, String extension) {
  final base = switch (kind) {
    BookKind.sales => 'libro-de-ventas',
    BookKind.purchases => 'libro-de-compras',
  };
  return '$base-${periodStamp(period)}.$extension';
}

/// Nombre del tipo de asiento.
String bookEntryTypeLabel(BookEntryType type) => switch (type) {
  BookEntryType.invoice => 'Factura',
  BookEntryType.creditNote => 'Nota de crédito',
  BookEntryType.debitNote => 'Nota de débito',
  BookEntryType.withholdingVoucher => 'Comprobante de retención',
  BookEntryType.zReport => 'Reporte Z',
  BookEntryType.importForm => 'Planilla de importación',
};

/// `Afecta la factura Nº 000052` para una nota; `Factura Nº 000049` para
/// un comprobante; `null` si no afecta a nada.
String? bookEntryReference(BookEntry entry) {
  final number = entry.affectsNumber;
  if (number == null) return null;
  return entry.entryClass == BookEntryClass.withholdingVoucher
      ? 'Factura Nº $number'
      : 'Afecta la factura Nº $number';
}

/// Las marcas de un asiento: `Anulada`, `Anulación` y `Después del cierre`.
List<String> bookEntryMarks(BookEntry entry) => [
  if (entry.annulled) 'Anulada',
  if (entry.isAnnulmentNote) 'Anulación',
  if (entry.afterClosing) 'Después del cierre',
];

/// Lo que pasa al mes siguiente: el credito a favor y las retenciones que
/// superaron la cuota.
bool hasCarryOver(PeriodSummary summary) =>
    summary.excessCredit > 0 || summary.excessWithholdings > 0;

/// El monto de [cents] para una celda del CSV: `-12,50`, sin separador de
/// miles.
String csvAmount(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  final decimals = (abs % 100).toString().padLeft(2, '0');
  return '$sign${abs ~/ 100},$decimals';
}

final _formulaStart = RegExp(r'^[=+\-@\t\r]');
final _plainNumber = RegExp(r'^-?\d+(,\d+)?$');

/// Un texto que empieza con `=`, `+`, `-`, `@`, tabulador o retorno es una
/// formula para Excel: se le pone un `'` delante para que se lea como texto.
/// Los montos (`-12,50`) se dejan igual.
String neutralizeFormula(String value) =>
    _formulaStart.hasMatch(value) && !_plainNumber.hasMatch(value)
    ? "'$value"
    : value;

String _csvField(String raw) {
  final value = neutralizeFormula(raw);
  final needsQuotes = value.contains(RegExp(r'[;"\n\r]'));
  return needsQuotes ? '"${value.replaceAll('"', '""')}"' : value;
}

String _csvRow(List<String> fields) => fields.map(_csvField).join(';');

/// «Excel» sin paquetes nuevos: un CSV con BOM (para que Excel lea los
/// acentos), `;` como separador y coma decimal, que es lo que Excel en
/// español abre directo. Lleva todas las columnas (la alicuota adicional
/// con su IVA en dos partes y el comprobante de retencion de cada asiento),
/// todos los asientos y los totales del periodo.
String bookCsv(Book book, String holder) {
  final header = [
    'Nº',
    'Fecha',
    'Tipo',
    'Número',
    'Nº de control',
    'Afecta',
    'RIF',
    bookPartyLabel(book.kind),
    'Comprobante de retención',
    'Fecha de retención',
    for (final column in BookAmountColumn.values) column.label,
    'Observación',
  ];
  final rows = [
    for (final entry in book.entries)
      _csvRow([
        '${entry.position}',
        formatShortDate(entry.date),
        bookEntryTypeLabel(entry.type),
        entry.number,
        entry.controlNumber ?? '',
        entry.affectsNumber ?? '',
        entry.counterpartyTaxId,
        entry.counterpartyName,
        entry.withholdingNumber ?? '',
        switch (entry.withholdingDate) {
          final date? => formatShortDate(date),
          null => '',
        },
        for (final column in BookAmountColumn.values)
          csvAmount(entry.amounts.of(column)),
        bookEntryMarks(entry).join(', '),
      ]),
  ];
  final totals = _csvRow([
    'Totales del período · ${book.count} asientos',
    for (var i = 0; i < 9; i++) '',
    for (final column in BookAmountColumn.values)
      csvAmount(book.totals.of(column)),
    '',
  ]);
  final title = _csvRow([
    '${bookTitle(book.kind)} · ${periodSlash(book.period)}',
    holder,
    book.taxId,
  ]);
  return '﻿${[title, '', _csvRow(header), ...rows, totals].join('\r\n')}'
      '\r\n';
}

/// El libro como un .xlsx de verdad (no un CSV): las mismas columnas y filas
/// que [bookCsv], pero con los montos como numeros con dos decimales (se
/// pueden sumar y ordenar), encabezado en negrita y fijo al desplazarse, y
/// los totales del periodo al final. Los textos nunca se leen como formulas.
Uint8List bookXlsx(Book book, String holder) {
  final header = [
    'Nº',
    'Fecha',
    'Tipo',
    'Número',
    'Nº de control',
    'Afecta',
    'RIF',
    bookPartyLabel(book.kind),
    'Comprobante de retención',
    'Fecha de retención',
    for (final column in BookAmountColumn.values) column.label,
    'Observación',
  ];
  XlsxCell text(String value) => XlsxCell.text(value);
  return buildXlsx(
    sheetName: bookTitle(book.kind),
    frozenRows: 3,
    columnWidths: [
      6,
      12,
      18,
      16,
      16,
      16,
      14,
      32,
      22,
      16,
      for (final _ in BookAmountColumn.values) 16,
      30,
    ],
    rows: [
      [
        XlsxCell.text(
          '${bookTitle(book.kind)} · ${periodSlash(book.period)}',
          bold: true,
        ),
        for (final value in ['', '', '', '', '', '', holder, book.taxId])
          text(value),
      ],
      const [],
      [for (final label in header) XlsxCell.text(label, bold: true)],
      for (final entry in book.entries)
        [
          XlsxCell.integer(entry.position),
          text(formatShortDate(entry.date)),
          text(bookEntryTypeLabel(entry.type)),
          text(entry.number),
          text(entry.controlNumber ?? ''),
          text(entry.affectsNumber ?? ''),
          text(entry.counterpartyTaxId),
          text(entry.counterpartyName),
          text(entry.withholdingNumber ?? ''),
          text(switch (entry.withholdingDate) {
            final date? => formatShortDate(date),
            null => '',
          }),
          for (final column in BookAmountColumn.values)
            XlsxCell.amount(entry.amounts.of(column)),
          text(bookEntryMarks(entry).join(', ')),
        ],
      [
        XlsxCell.text(
          'Totales del período · ${book.count} asientos',
          bold: true,
        ),
        for (var i = 0; i < 9; i++) text(''),
        for (final column in BookAmountColumn.values)
          XlsxCell.amount(book.totals.of(column), bold: true),
      ],
    ],
  );
}

/// Si el mes cerrado ya no coincide con lo declarado: entro algo despues del
/// cierre o lo que dicen hoy los libros difiere de lo guardado.
bool booksDifferFromDeclared(BookPeriod detail) {
  final declared = detail.declared;
  if (detail.state != PeriodState.closed) return false;
  if (detail.needsSubstitute || detail.entriesAfterClosing > 0) return true;
  if (declared == null) return false;
  final now = detail.summary;
  return declared.fiscalDebit != now.fiscalDebit ||
      declared.fiscalCredit != now.fiscalCredit ||
      declared.monthWithholdings != now.monthWithholdings ||
      declared.balanceToPay != now.balanceToPay;
}

/// El saldo del mes contra el core (guia del core §6.3): el debito fiscal
/// del libro de ventas menos los creditos deducibles del de compras y menos
/// las retenciones que hicieron los compradores. El core aun no guarda lo
/// que quedo a favor de meses anteriores, asi que eso va en cero.
///
/// Si los creditos superan al debito, la cuota negativa queda como credito
/// a favor y las retenciones no se descuentan (pasan al mes siguiente): el
/// saldo a pagar nunca baja de cero. Es la misma regla de la web.
///
/// `null` si falta alguno de los dos libros o el core no manda el debito o
/// los creditos: sin los dos no hay saldo que mostrar.
PeriodSummary? coreMonthSummary(Book sales, Book? purchases) {
  final debit = sales.fiscalDebit;
  final credit = purchases?.deductibleCredit;
  if (debit == null || purchases == null || credit == null) return null;
  final withheld = sales.withheldByBuyers ?? 0;
  final quota = debit - credit;
  final payable = quota > 0 ? quota : 0;
  final deducted = withheld < payable ? withheld : payable;
  return PeriodSummary(
    fiscalDebit: debit,
    fiscalCredit: credit,
    previousCredit: 0,
    quota: payable,
    excessCredit: quota < 0 ? -quota : 0,
    monthWithholdings: withheld,
    previousWithholdings: 0,
    deductedWithholdings: deducted,
    excessWithholdings: withheld - deducted,
    balanceToPay: payable - deducted,
    salesCount: sales.count,
    purchasesCount: purchases.count,
  );
}

/// El mes [period] contra el core para «Lo que declaras»: siempre abierto
/// (el core no cierra meses) y sin lo declarado. `null` si no hay saldo
/// ([coreMonthSummary]).
BookPeriod? coreBookPeriod(
  String period,
  Book sales,
  Book? purchases, {
  required bool ended,
}) {
  final summary = coreMonthSummary(sales, purchases);
  if (summary == null) return null;
  return BookPeriod(
    period: period,
    state: PeriodState.open,
    ended: ended,
    entriesAfterClosing: 0,
    needsSubstitute: false,
    summary: summary,
  );
}

/// Tipo de comprador del resumen de la Forma 30.
enum Forma30Buyer {
  /// Todos.
  total('Total'),

  /// Contribuyentes.
  contributors('Contribuyentes'),

  /// No contribuyentes.
  nonContributors('No contribuyentes');

  const Forma30Buyer(this.label);

  /// Texto del selector.
  final String label;

  /// El bloque de [forma30] para este comprador.
  Forma30Block of(Forma30 forma30) => switch (this) {
    Forma30Buyer.total => forma30.total,
    Forma30Buyer.contributors => forma30.contributors,
    Forma30Buyer.nonContributors => forma30.nonContributors,
  };
}

/// Alicuota del resumen de la Forma 30.
enum Forma30Rate {
  /// 16 %.
  general('Alícuota general 16 %'),

  /// 8 %.
  reduced('Alícuota reducida 8 %'),

  /// 16 % + 15 %.
  additional('General + adicional 16 % + 15 %'),

  /// Sin IVA.
  exempt('Exentas');

  const Forma30Rate(this.label);

  /// Titulo de la alicuota.
  final String label;

  /// Los movimientos de [block] en esta alicuota.
  Forma30Movements of(Forma30Block block) => switch (this) {
    Forma30Rate.general => block.general,
    Forma30Rate.reduced => block.reduced,
    Forma30Rate.additional => block.additional,
    Forma30Rate.exempt => block.exempt,
  };
}

/// Las alicuotas con algun monto en [block]: un mes sin reducida ni
/// adicional no las muestra. La general siempre va.
List<Forma30Rate> forma30VisibleRates(Forma30Block block) => [
  for (final rate in Forma30Rate.values)
    if (rate == Forma30Rate.general || !rate.of(block).isZero) rate,
];

/// Las filas de una alicuota: rotulo y linea, en el orden de la Forma 30.
List<(String, Forma30Line)> forma30Rows(Forma30Movements movements) => [
  ('Facturas', movements.invoices),
  ('Notas de débito', movements.debitNotes),
  ('Notas de crédito', movements.creditNotes),
  ('Neto', movements.net),
];

/// El IVA de una celda del resumen: `IVA 310,00`; en la adicional,
/// `IVA 16 % 160,00 + 15 % 150,00`; en la exenta, `null`.
String? forma30VatText(Forma30Line line, Forma30Rate rate) {
  if (rate == Forma30Rate.exempt) return null;
  final general = line.vatGeneralPart;
  final additional = line.vatAdditionalPart;
  if (rate == Forma30Rate.additional && general != null && additional != null) {
    return 'IVA 16 % ${formatCentsDigits(general)} + 15 % '
        '${formatCentsDigits(additional)}';
  }
  return 'IVA ${formatCentsDigits(line.vat)}';
}

/// La alicuota adicional de un asiento, como en el documento: la base una
/// vez y el IVA en dos partes. `null` si el asiento no la usa.
String? bookAdditionalRateText(BookEntry entry) {
  final amounts = entry.amounts;
  if (amounts.base31 == 0 && amounts.vat31 == 0) return null;
  final label = entry.additionalRateLabel ?? '16 % + 15 % adic.';
  return '$label: base ${formatCentsDigits(amounts.base31)}, IVA 16 % '
      '${formatCentsDigits(amounts.vat31General)} + 15 % '
      '${formatCentsDigits(amounts.vat31Additional)}';
}

/// La retencion de un asiento: numero y fecha del comprobante y el IVA
/// retenido. `null` sin comprobante.
String? bookWithholdingText(BookEntry entry) {
  final number = entry.withholdingNumber;
  if (number == null) return null;
  final date = entry.withholdingDate;
  final when = date == null ? '' : ' del ${formatShortDate(date)}';
  return 'Retención: comprobante Nº $number$when, IVA retenido '
      '${formatCentsDigits(entry.amounts.withheld)}';
}

/// El filtro por tipo de los libros, como en la web.
enum BookTypeFilter {
  /// Sin filtrar.
  all('Todos'),

  /// Solo facturas.
  invoices('Facturas'),

  /// Solo notas de credito.
  creditNotes('Notas de crédito'),

  /// Solo notas de debito.
  debitNotes('Notas de débito'),

  /// Solo anuladas.
  annulled('Anuladas'),

  /// Solo con comprobante de retencion.
  withholding('Con retención');

  const BookTypeFilter(this.label);

  /// Texto del chip.
  final String label;
}

/// [value] sin acentos ni mayusculas, para buscar.
String plainSearch(String value) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  return value.toLowerCase().split('').map((c) {
    final i = from.indexOf(c);
    return i < 0 ? c : to[i];
  }).join();
}

/// El RIF como `J-40123456-7`; `—` para el consumidor final sin RIF.
String formatBookTaxId(String value) {
  final raw = value.trim().toUpperCase();
  if (raw.isEmpty || raw == '-1') return '—';
  final match = RegExp(r'^([VEJGPC])(\d{8})(\d)$')
      .firstMatch(raw.replaceAll('-', ''));
  return match == null ? raw : '${match[1]}-${match[2]}-${match[3]}';
}

/// Lo que se busca en el libro que se ve. Solo cambia la vista: el resumen
/// y el Libro Oficial llevan siempre todo el periodo.
class BookFilter {
  /// Crea el filtro.
  const BookFilter({this.query = '', this.type = BookTypeFilter.all});

  /// Numero, control, RIF, nombre, documento afectado o comprobante.
  final String query;

  /// Tipo elegido.
  final BookTypeFilter type;

  /// Si hay algo que recorte la lista.
  bool get isActive => query.trim().isNotEmpty || type != BookTypeFilter.all;

  /// Si [entry] cumple el filtro.
  bool matches(BookEntry entry) {
    final fits = switch (type) {
      BookTypeFilter.all => true,
      BookTypeFilter.invoices => entry.type == BookEntryType.invoice,
      BookTypeFilter.creditNotes => entry.type == BookEntryType.creditNote,
      BookTypeFilter.debitNotes => entry.type == BookEntryType.debitNote,
      BookTypeFilter.annulled => entry.annulled,
      BookTypeFilter.withholding => entry.withholdingNumber != null,
    };
    final wanted = plainSearch(query).trim();
    if (!fits || wanted.isEmpty) return fits;
    return plainSearch(
      [
        entry.number,
        entry.controlNumber ?? '',
        entry.counterpartyTaxId,
        formatBookTaxId(entry.counterpartyTaxId),
        entry.counterpartyName,
        entry.affectsNumber ?? '',
        entry.withholdingNumber ?? '',
        bookEntryTypeLabel(entry.type),
      ].join(' '),
    ).contains(wanted);
  }
}

/// La suma de los montos de [entries].
BookAmounts sumBookAmounts(Iterable<BookEntry> entries) {
  int sum(int Function(BookAmounts a) of) =>
      entries.fold(0, (total, e) => total + of(e.amounts));
  return BookAmounts(
    total: sum((a) => a.total),
    exempt: sum((a) => a.exempt),
    exonerated: sum((a) => a.exonerated),
    notSubject: sum((a) => a.notSubject),
    exported: sum((a) => a.exported),
    base16: sum((a) => a.base16),
    vat16: sum((a) => a.vat16),
    base8: sum((a) => a.base8),
    vat8: sum((a) => a.vat8),
    base31: sum((a) => a.base31),
    vat31: sum((a) => a.vat31),
    vat31General: sum((a) => a.vat31General),
    vat31Additional: sum((a) => a.vat31Additional),
    withheld: sum((a) => a.withheld),
  );
}

/// [book] con solo los asientos que pasan [filter], para el archivo de la
/// vista filtrada.
Book filteredBook(Book book, BookFilter filter) {
  final entries = book.entries.where(filter.matches).toList();
  return Book(
    taxId: book.taxId,
    kind: book.kind,
    period: book.period,
    state: book.state,
    count: entries.length,
    totals: sumBookAmounts(entries),
    entries: entries,
    isExample: book.isExample,
  );
}
