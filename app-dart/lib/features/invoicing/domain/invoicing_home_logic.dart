import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';

/// Nombres de los meses, de enero a diciembre.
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

/// Una alicuota del Reporte X (18/12): la base y el IVA del periodo, con el
/// signo de cada documento (la nota de credito resta).
class RateReportRow {
  /// Crea la fila.
  const RateReportRow({
    required this.rate,
    required this.baseCents,
    required this.vatCents,
    this.generalVatCents = 0,
    this.extraVatCents = 0,
  });

  /// La alicuota.
  final VatRate rate;

  /// La base imponible; en exento, el monto exento.
  final int baseCents;

  /// El IVA de la alicuota; cero en exento.
  final int vatCents;

  /// Solo en la adicional: la parte del 16 % ([additionalVatSplit]).
  final int generalVatCents;

  /// Solo en la adicional: la parte del 15 % adicional.
  final int extraVatCents;

  /// El rotulo: «Exento», «8 %», «16 %», «16 % + 15 % adicional».
  String get label => switch (rate) {
    VatRate.exempt => 'Exento',
    VatRate.additional => '16 % + 15 % adicional',
    _ => rate.label,
  };
}

/// Resumen de un mes de facturacion.
class MonthSummary {
  /// Crea el resumen.
  const MonthSummary({
    required this.year,
    required this.month,
    required this.documentCount,
    required this.billedCents,
    required this.vatCents,
    required this.isFallback,
    this.rateRows = const [],
    this.invoiceCount = 0,
    this.creditNoteCount = 0,
    this.debitNoteCount = 0,
    this.igtfCents = 0,
  });

  /// Año del periodo (hora de Caracas).
  final int year;

  /// Mes del periodo, de 1 a 12 (hora de Caracas).
  final int month;

  /// Documentos fiscales emitidos en el periodo.
  final int documentCount;

  /// Total facturado en centimos: la nota de credito resta.
  final int billedCents;

  /// IVA cobrado en centimos, con el mismo signo que el total.
  final int vatCents;

  /// El Reporte X (18/12): la base y el IVA por alicuota, de la exenta a la
  /// adicional, solo las que tuvieron movimiento. El IVA va separado por
  /// alicuota, no en un solo numero.
  final List<RateReportRow> rateRows;

  /// Facturas del periodo.
  final int invoiceCount;

  /// Notas de credito del periodo.
  final int creditNoteCount;

  /// Notas de debito del periodo.
  final int debitNoteCount;

  /// IGTF percibido en el periodo, con el signo del documento.
  final int igtfCents;

  /// Si el periodo no es el mes en curso: el mes en curso aun no tiene
  /// facturas y se muestra el ultimo que si.
  final bool isFallback;

  /// El periodo para mostrar: `Octubre 2026`.
  String get label => '${_monthNames[month - 1]} $year';
}

/// El total de [d] con su signo: la nota de credito resta, el resto suma.
int signedTotalCents(FiscalDocument d) =>
    d.type == FiscalDocumentType.creditNote ? -d.totals.total : d.totals.total;

int _sign(FiscalDocument d) => d.type == FiscalDocumentType.creditNote ? -1 : 1;

/// El Reporte X de [docs] (documentos fiscales del periodo): la base y el
/// IVA por alicuota, con el signo de cada documento (la nota de credito
/// resta, la de debito suma). La adicional lleva su IVA partido en 16 % y
/// 15 %, repartido por documento como lo muestra su resumen. Solo salen las
/// alicuotas con movimiento.
List<RateReportRow> rateReportOf(List<FiscalDocument> docs) {
  var exempt = 0;
  var reducedBase = 0;
  var reducedVat = 0;
  var generalBase = 0;
  var generalVat = 0;
  var additionalBase = 0;
  var additionalVat = 0;
  var additionalGeneral = 0;
  var additionalExtra = 0;
  for (final d in docs) {
    final s = _sign(d);
    final t = d.totals;
    exempt += s * t.exempt;
    reducedBase += s * t.reducedBase;
    reducedVat += s * t.reducedVat;
    generalBase += s * t.generalBase;
    generalVat += s * t.generalVat;
    additionalBase += s * t.additionalBase;
    additionalVat += s * t.additionalVat;
    final (general, extra) = additionalVatSplit(
      t.additionalBase,
      t.additionalVat,
    );
    additionalGeneral += s * general;
    additionalExtra += s * extra;
  }
  return [
    if (exempt != 0)
      RateReportRow(rate: VatRate.exempt, baseCents: exempt, vatCents: 0),
    if (reducedBase != 0 || reducedVat != 0)
      RateReportRow(
        rate: VatRate.reduced,
        baseCents: reducedBase,
        vatCents: reducedVat,
      ),
    if (generalBase != 0 || generalVat != 0)
      RateReportRow(
        rate: VatRate.general,
        baseCents: generalBase,
        vatCents: generalVat,
      ),
    if (additionalBase != 0 || additionalVat != 0)
      RateReportRow(
        rate: VatRate.additional,
        baseCents: additionalBase,
        vatCents: additionalVat,
        generalVatCents: additionalGeneral,
        extraVatCents: additionalExtra,
      ),
  ];
}

int _signedVatCents(FiscalDocument d) => d.type == FiscalDocumentType.creditNote
    ? -d.totals.totalVat
    : d.totals.totalVat;

/// Resume los documentos fiscales [issued] del mes en curso (hora de
/// Caracas) a la fecha [now].
///
/// Si el mes en curso no tiene documentos se resume el mes del ultimo
/// emitido y [MonthSummary.isFallback] queda en `true`. Sin documentos, el
/// mes en curso en ceros. Las proformas no cuentan: no son fiscales. Una
/// factura anulada sigue contando: la nota de credito de la anulacion la
/// compensa.
MonthSummary summarizeMonth(List<FiscalDocument> issued, DateTime now) {
  final fiscal = [
    for (final d in issued)
      if (d.type != FiscalDocumentType.proforma) d,
  ];
  final current = caracasDate(now);
  bool inMonth(FiscalDocument d, DateTime ref) {
    final date = caracasDate(d.issuedAt);
    return date.year == ref.year && date.month == ref.month;
  }

  var period = current;
  var fallback = false;
  if (fiscal.isNotEmpty && !fiscal.any((d) => inMonth(d, current))) {
    final latest = fiscal.reduce(
      (a, b) => b.issuedAt.isAfter(a.issuedAt) ? b : a,
    );
    period = caracasDate(latest.issuedAt);
    fallback = true;
  }
  final ofMonth = fiscal.where((d) => inMonth(d, period)).toList();
  final report = rateReportOf(ofMonth);
  return MonthSummary(
    rateRows: report,
    invoiceCount: ofMonth
        .where((d) => d.type == FiscalDocumentType.invoice)
        .length,
    creditNoteCount: ofMonth
        .where((d) => d.type == FiscalDocumentType.creditNote)
        .length,
    debitNoteCount: ofMonth
        .where((d) => d.type == FiscalDocumentType.debitNote)
        .length,
    igtfCents: ofMonth.fold(0, (sum, d) => sum + _sign(d) * d.totals.igtf),
    year: period.year,
    month: period.month,
    documentCount: ofMonth.length,
    billedCents: ofMonth.fold(0, (sum, d) => sum + signedTotalCents(d)),
    vatCents: ofMonth.fold(0, (sum, d) => sum + _signedVatCents(d)),
    isFallback: fallback,
  );
}

/// Los indicadores de la pestaña «Emitidas» (11/12), con la regla de la web
/// (`documentKpis`).
class IssuedIndicators {
  /// Crea los indicadores.
  const IssuedIndicators({required this.netCents, required this.count});

  /// «Total facturado (neto) sin IGTF»: facturas menos notas de credito mas
  /// notas de debito, en centimos.
  final int netCents;

  /// «Documentos»: facturas, proformas y notas, sin las proformas ya
  /// convertidas (la factura las representa).
  final int count;
}

/// Los indicadores de lo emitido: [issued] (facturas y notas) y
/// [proformas], filtrados por [query] como la lista.
///
/// El neto suma `totales.total` (con IVA, sin IGTF). No cuentan las
/// proformas, las facturas anuladas ni la nota que anula una factura: se
/// compensan entre si. La anulada se busca en todo [issued], aunque la
/// busqueda la deje fuera, para no restar la nota sola.
IssuedIndicators issuedIndicators(
  List<FiscalDocument> issued,
  List<FiscalDocument> proformas, {
  String query = '',
}) {
  final voided = {
    for (final d in issued)
      if (d.status == FiscalDocumentStatus.annulled) d.id,
  };
  final shown = filterDocuments(
    [...issued, ...proformas],
    query,
    received: false,
  );
  var net = 0;
  var count = 0;
  for (final d in shown) {
    if (d.status != FiscalDocumentStatus.proformaConverted) count++;
    if (d.type == FiscalDocumentType.proforma) continue;
    if (d.status == FiscalDocumentStatus.annulled) continue;
    if (d.reference case final ref? when voided.contains(ref.id)) continue;
    net += signedTotalCents(d);
  }
  return IssuedIndicators(netCents: net, count: count);
}

/// `Un documento`, `Tres documentos`, `86 documentos`: hasta diez en letras.
String countLabel(int n) {
  final number = n <= 10 ? _countWords[n] : '$n';
  final text = '$number ${n == 1 ? 'documento' : 'documentos'}';
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

const _accents = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
};

/// Minusculas y sin acentos, para buscar sin importar como se escribio.
String foldText(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}

/// Cuando entro [d] al sistema: una contingencia se registra dias despues
/// del papel y tiene que salir arriba.
DateTime entryTimeOf(FiscalDocument d) =>
    d.contingency?.registeredAt ?? d.issuedAt;

/// Ordena [docs] por entrada, el mas reciente primero, y los filtra por
/// [query] (sin acentos ni mayusculas) contra el numero, el numero de
/// control y el nombre y el RIF de la otra parte: el emisor si [received],
/// el receptor si no. El RIF se busca con y sin guiones.
List<FiscalDocument> filterDocuments(
  List<FiscalDocument> docs,
  String query, {
  required bool received,
}) {
  final indexed = [for (var i = 0; i < docs.length; i++) (i, docs[i])]
    ..sort((a, b) {
      final byEntry = entryTimeOf(b.$2).compareTo(entryTimeOf(a.$2));
      return byEntry != 0 ? byEntry : a.$1.compareTo(b.$1);
    });
  final sorted = [for (final (_, d) in indexed) d];
  final needle = foldText(query.trim());
  if (needle.isEmpty) return sorted;
  return [
    for (final d in sorted)
      if (foldText(_haystack(d, received: received)).contains(needle)) d,
  ];
}

String _haystack(FiscalDocument d, {required bool received}) {
  final party = received ? d.issuer : d.receiver;
  final plainTaxId = party.taxId.replaceAll('-', '');
  return '${d.number} ${d.controlNumber ?? ''} ${party.name} '
      '${party.taxId} $plainTaxId';
}

/// La etiqueta de retencion de [d]: solo las facturas y notas recibidas que
/// no estan anuladas la llevan, y solo si estan pendientes o ya emitidas.
/// Sin dato, `notApplicable` o `awaitingInvoice`, `null`.
WithholdingStatus? withholdingTagFor(
  FiscalDocument d,
  Map<String, WithholdingStatus> withholding, {
  required bool received,
}) {
  if (!received ||
      d.type == FiscalDocumentType.proforma ||
      d.status == FiscalDocumentStatus.annulled) {
    return null;
  }
  final status = withholding[d.id];
  return status == WithholdingStatus.pending ||
          status == WithholdingStatus.issued
      ? status
      : null;
}

/// Cuantos documentos recibidos esperan que el agente emita su comprobante
/// (`pending`; las notas que esperan su factura no cuentan).
int pendingWithholdingCount(Map<String, WithholdingStatus> withholding) =>
    withholding.values.where((s) => s == WithholdingStatus.pending).length;
