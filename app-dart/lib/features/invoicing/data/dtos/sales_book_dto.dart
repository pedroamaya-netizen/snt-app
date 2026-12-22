import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/forma30_dto.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Un monto que puede venir en `null` (las columnas que el core todavia no
/// conoce: exportaciones, IVA retenido) en centimos; `null` es 0.
int _centsOrZero(Object? value) => value == null ? 0 : centsOf(value);

/// [_centsOrZero] para los otros mapeos de libros.
int bookCentsOrZero(Object? value) => _centsOrZero(value);

int? _centsOrNull(Object? value) => value == null ? null : centsOf(value);

/// La parte del 16 % del IVA de la alicuota adicional cuando el core no la
/// manda (libros anteriores al 11/12): `round2(base x 16 %)`, como el core.
int additionalGeneralPartOf(int baseCents) => (baseCents * 0.16).round();

/// Las dos partes del IVA de la alicuota adicional de [split]
/// (`{ivaGeneralSobreAdicional, ivaAdicional15}`); sin el desglose se
/// derivan de [base] y [vat] como lo hace el core.
(int, int) additionalSplit(Map<String, dynamic>? split, int base, int vat) {
  final general = _centsOrNull(split?['ivaGeneralSobreAdicional']);
  final additional = _centsOrNull(split?['ivaAdicional15']);
  if (general != null && additional != null) return (general, additional);
  final derived = additionalGeneralPartOf(base);
  return (derived, vat - derived);
}

/// Mapeo de `GET /api/invoicing/books/sales` (core-facturador
/// `GET /api/v1/me/libros/ventas`) al [Book] de ventas.
///
/// El core manda un renglon por alicuota de cada documento: el total con
/// IVA y el exento solo vienen en el primero. Aca se juntan los renglones
/// de un mismo documento en un solo asiento, con la base y el IVA en la
/// columna de su alicuota. Las notas de credito ya vienen en negativo.
abstract final class SalesBookDto {
  /// El libro de ventas del mes.
  static Book book(Map<String, dynamic> json) {
    final periodo = json['periodo']! as Map<String, dynamic>;
    final example = json['ejemplo'] == true;
    final entries = _entries(json['renglones']! as List<dynamic>);
    return Book(
      isExample: example,
      taxId: json['rif']! as String,
      kind: BookKind.sales,
      period: periodo['codigo']! as String,
      state: PeriodState.open,
      count: (json['documentos']! as num).toInt(),
      // El ejemplo trae los montos por renglon: los totales salen de ellos.
      totals: example
          ? sumBookAmounts(entries)
          : _totals(
              json['totales']! as Map<String, dynamic>,
              json['resumen']! as Map<String, dynamic>,
            ),
      entries: entries,
      fiscalDebit: _centsOrNull(
        (json['resumen']! as Map<String, dynamic>)['debitoFiscalTotal'],
      ),
      withheldByBuyers: _withheldByBuyers(json),
      forma30: Forma30Dto.forma30(json['forma30']),
    );
  }

  /// `forma30.total.ivaRetenido` y `resumen.ivaRetenido` son la misma suma
  /// (guia del core §6.1 y §6.3); el primero que venga.
  static int? _withheldByBuyers(Map<String, dynamic> json) {
    final forma30 = json['forma30'] as Map<String, dynamic>?;
    final total = forma30?['total'] as Map<String, dynamic>?;
    final resumen = json['resumen']! as Map<String, dynamic>;
    return _centsOrNull(total?['ivaRetenido'] ?? resumen['ivaRetenido']);
  }

  static List<BookEntry> _entries(List<dynamic> rows) =>
      bookEntriesFromRows(rows, _salesColumns);

  static const _salesColumns = BookRowColumns(
    total: 'totalVentasConIva',
    exonerated: ['exoneradasNoSujetas'],
    withholdingDate: 'fechaComprobanteRetencion',
  );

  /// Los totales del libro: el exento y lo exonerado suman los bloques
  /// contribuyente y no contribuyente; la base y el debito por alicuota
  /// salen del resumen del core.
  static BookAmounts _totals(
    Map<String, dynamic> totales,
    Map<String, dynamic> resumen,
  ) {
    int both(String column) =>
        [totales['contribuyente'], totales['noContribuyente']]
            .whereType<Map<String, dynamic>>()
            .fold(0, (sum, block) => sum + _centsOrZero(block[column]));
    int baseOf(String rate) => _centsOrZero(
      (resumen[rate] as Map<String, dynamic>?)?['baseImponible'],
    );
    int debitOf(String rate) =>
        _centsOrZero((resumen[rate] as Map<String, dynamic>?)?['debitoFiscal']);
    final base31 = baseOf('alicuotaGeneralAdicional');
    final vat31 = debitOf('alicuotaGeneralAdicional');
    final (general31, additional31) = additionalSplit(
      resumen['alicuotaGeneralAdicionalDesglose'] as Map<String, dynamic>?,
      base31,
      vat31,
    );
    return BookAmounts(
      total: _centsOrZero(totales['totalVentasConIva']),
      exempt: both('exentas'),
      exonerated: both('exoneradasNoSujetas'),
      base16: baseOf('alicuotaGeneral'),
      vat16: debitOf('alicuotaGeneral'),
      base8: baseOf('alicuotaReducida'),
      vat8: debitOf('alicuotaReducida'),
      base31: base31,
      vat31: vat31,
      vat31General: general31,
      vat31Additional: additional31,
      withheld: _centsOrZero(totales['ivaRetenido']),
    );
  }
}

/// Los nombres de las columnas de un renglon que cambian entre el libro de
/// ventas y el de compras del core.
class BookRowColumns {
  /// Crea las columnas.
  const BookRowColumns({
    required this.total,
    required this.exonerated,
    required this.withholdingDate,
    this.notSubject = const [],
  });

  /// El total con IVA (`totalVentasConIva`, `totalComprasConIva`).
  final String total;

  /// Las que suman a exonerado.
  final List<String> exonerated;

  /// Las que suman a no sujeto.
  final List<String> notSubject;

  /// La fecha del comprobante de retencion.
  final String withholdingDate;
}

/// Los asientos de los [rows] de un libro del core: el core manda un
/// renglon por alicuota de cada documento (el total y el exento solo en el
/// primero) y aca se juntan en un asiento por documento, en el orden del
/// primero de cada uno.
List<BookEntry> bookEntriesFromRows(
  List<dynamic> rows,
  BookRowColumns columns,
) {
  final byDocument = <String, List<Map<String, dynamic>>>{};
  for (final row in rows) {
    final map = row as Map<String, dynamic>;
    byDocument.putIfAbsent(map['documentoId']! as String, () => []).add(map);
  }
  return [for (final group in byDocument.values) _entry(group, columns)];
}

BookEntry _entry(List<Map<String, dynamic>> rows, BookRowColumns columns) {
  final first = rows.first;
  final creditNote = first['numeroNotaCredito'] as String?;
  final debitNote = first['numeroNotaDebito'] as String?;
  final zReport = first['numeroReporteZ'] as String?;
  final importForm = first['numeroPlanillaImportacion'] as String?;
  final type = zReport != null
      ? BookEntryType.zReport
      : importForm != null
      ? BookEntryType.importForm
      : creditNote != null
      ? BookEntryType.creditNote
      : debitNote != null
      ? BookEntryType.debitNote
      : BookEntryType.invoice;
  final transaction = first['tipoTransaccion'] as Map<String, dynamic>?;
  final withholdingDate = first[columns.withholdingDate] as String?;
  final withholding = first['numeroComprobanteRetencion'] as String?;
  final taxId = first['rif']! as String;
  final flagged = first['anulada'] == true;
  final amounts = flagged
      ? const BookAmounts()
      : _amounts(rows, columns, negative: type == BookEntryType.creditNote);
  return BookEntry(
    position: (first['numeroOperacion']! as num).toInt(),
    id: first['documentoId']! as String,
    entryClass: BookEntryClass.document,
    type: type,
    number:
        zReport ??
        importForm ??
        creditNote ??
        debitNote ??
        first['numeroFactura']! as String,
    controlNumber: first['numeroControl'] as String?,
    date: parseCaracasDay(first['fecha']! as String),
    counterpartyTaxId: taxId,
    counterpartyName: first['nombre']! as String,
    affectsNumber: first['numeroDocumentoAfectado'] as String?,
    // Tipo 03 del formato: la nota anula la operacion.
    isAnnulmentNote: transaction?['codigo'] == '03',
    // El core manda la factura anulada con todos sus montos en cero.
    annulled:
        flagged ||
        (type == BookEntryType.invoice &&
            amounts.total == 0 &&
            amounts.taxableBase == 0 &&
            amounts.untaxed == 0),
    amounts: amounts,
    withholdingNumber: withholding,
    withholdingDate: withholdingDate == null
        ? null
        : parseCaracasDay(withholdingDate),
    additionalRateLabel: _additionalLabel(rows),
    // Sin el dato del core: RIF juridico o con retencion, como la web.
    taxpayer: switch (first['contribuyente']) {
      final bool value => value,
      _ => RegExp('^[JGC]').hasMatch(taxId) || withholding != null,
    },
    invoiceRange: zReport == null
        ? null
        : 'Facturas ${first['facturaDesde']} a ${first['facturaHasta']}',
  );
}

/// El rotulo del renglon de la alicuota adicional, si el documento la usa.
String? _additionalLabel(List<Map<String, dynamic>> rows) {
  for (final row in rows) {
    final rate = row['alicuota'];
    if (rate is num && rate.round() == 31) {
      return row['alicuotaEtiqueta'] as String? ?? '16 % + 15 % adic.';
    }
  }
  return null;
}

BookAmounts _amounts(
  List<Map<String, dynamic>> rows,
  BookRowColumns columns, {
  required bool negative,
}) {
  var total = 0;
  var exempt = 0;
  var exonerated = 0;
  var notSubject = 0;
  var withheld = 0;
  var exported = 0;
  final base = <int, int>{};
  final vat = <int, int>{};
  var general31 = 0;
  // Una nota de credito resta, venga el monto con o sin signo.
  int signed(Object? value) {
    final cents = _centsOrZero(value);
    return negative ? -cents.abs() : cents;
  }

  var additional31 = 0;
  for (final row in rows) {
    exported += signed(row['exportacion']);
    notSubject += signed(row['sinDerechoCredito']);
    total += signed(row[columns.total]);
    exempt += signed(row['exentas']);
    for (final key in columns.exonerated) {
      exonerated += signed(row[key]);
    }
    for (final key in columns.notSubject) {
      notSubject += signed(row[key]);
    }
    withheld += _centsOrZero(row['ivaRetenido']);
    final rate = row['alicuota'];
    if (rate == null) continue;
    final key = (rate as num).round();
    final rowBase = signed(row['baseImponible']);
    final rowVat = signed(row['impuesto']);
    base[key] = (base[key] ?? 0) + rowBase;
    vat[key] = (vat[key] ?? 0) + rowVat;
    if (key == 31) {
      // Cada renglon redondea su parte del 16 %: se suman ya partidas.
      final (general, additional) = additionalSplit(row, rowBase, rowVat);
      general31 += general;
      additional31 += additional;
    }
  }
  return BookAmounts(
    total: total,
    exported: exported,
    exempt: exempt,
    exonerated: exonerated,
    notSubject: notSubject,
    base16: base[16] ?? 0,
    vat16: vat[16] ?? 0,
    base8: base[8] ?? 0,
    vat8: vat[8] ?? 0,
    base31: base[31] ?? 0,
    vat31: vat[31] ?? 0,
    vat31General: general31,
    vat31Additional: additional31,
    withheld: withheld,
  );
}
