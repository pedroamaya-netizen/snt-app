import 'package:seniat/features/invoicing/domain/entities/book.dart';

/// Un monto del facturador (`13687.52`) en centimos.
///
/// Los montos llegan como numeros con hasta dos decimales; multiplicar por
/// 100 en coma flotante deja basura (`1368752.0000000002`), por eso se
/// redondea.
int centsOf(Object? value) => ((value! as num) * 100).round();

DateTime? _dateOrNull(Object? value) =>
    value is String ? DateTime.parse(value) : null;

/// Mapeo de los DTO de los libros del prototipo (`/api/v1/libros/...`, el
/// mock local) a entities. El core aun no sirve ese contrato; el libro de
/// ventas real lo mapea `SalesBookDto`.
///
/// Si falta un campo requerido o viene de otro tipo, salta `TypeError`; el
/// repositorio lo traduce a un fallo.
abstract final class BookDto {
  /// Los montos de un asiento o los totales: `{total, exento, ...}`.
  static BookAmounts amounts(Map<String, dynamic> json) => BookAmounts(
    total: centsOf(json['total']),
    exempt: centsOf(json['exento']),
    exonerated: centsOf(json['exonerado']),
    notSubject: centsOf(json['noSujeto']),
    base16: centsOf(json['base16']),
    vat16: centsOf(json['iva16']),
    base8: centsOf(json['base8']),
    vat8: centsOf(json['iva8']),
    withheld: centsOf(json['retenido']),
  );

  static BookEntryType? _type(String code) => switch (code) {
    'FACTURA' => BookEntryType.invoice,
    'NOTA_CREDITO' => BookEntryType.creditNote,
    'NOTA_DEBITO' => BookEntryType.debitNote,
    'COMPROBANTE_RETENCION' => BookEntryType.withholdingVoucher,
    _ => null,
  };

  /// Un asiento, o `null` si su tipo no se conoce.
  static BookEntry? entry(Map<String, dynamic> json) {
    final type = _type(json['tipo']! as String);
    if (type == null) return null;
    final party = json['contraparte']! as Map<String, dynamic>;
    final affects = json['afecta'];
    return BookEntry(
      position: (json['n']! as num).toInt(),
      id: json['id']! as String,
      entryClass: json['clase'] == 'COMPROBANTE_RETENCION'
          ? BookEntryClass.withholdingVoucher
          : BookEntryClass.document,
      type: type,
      number: json['numero']! as String,
      controlNumber: json['numeroControl'] as String?,
      date: DateTime.parse(json['fecha']! as String),
      counterpartyTaxId: party['rif']! as String,
      counterpartyName: party['nombre']! as String,
      affectsId: affects is Map<String, dynamic>
          ? affects['id'] as String?
          : null,
      affectsNumber: affects is Map<String, dynamic>
          ? affects['numero'] as String?
          : null,
      annulled: json['anulada'] == true,
      isAnnulmentNote: json['notaDeAnulacion'] == true,
      afterClosing: json['posteriorAlCierre'] == true,
      amounts: amounts(json['montos']! as Map<String, dynamic>),
    );
  }

  /// Un libro completo. Los asientos de tipo desconocido se descartan.
  static Book book(Map<String, dynamic> json) {
    final kind = BookKind.fromCode(json['libro']! as String);
    if (kind == null) throw const FormatException('Libro desconocido');
    return Book(
      taxId: json['rif']! as String,
      kind: kind,
      period: json['periodo']! as String,
      state: PeriodState.fromCode(json['estado']! as String),
      closedAt: _dateOrNull(json['cerradoEl']),
      count: (json['cantidad']! as num).toInt(),
      totals: amounts(json['totales']! as Map<String, dynamic>),
      entries: [
        for (final item in json['asientos']! as List<dynamic>)
          ?entry(item as Map<String, dynamic>),
      ],
    );
  }

  /// El resumen de lo que se declara (`resumen` o `declarado`).
  static PeriodSummary summary(Map<String, dynamic> json) {
    final counts = json['asientos']! as Map<String, dynamic>;
    return PeriodSummary(
      fiscalDebit: centsOf(json['debitoFiscal']),
      fiscalCredit: centsOf(json['creditoFiscal']),
      previousCredit: centsOf(json['creditoMesAnterior']),
      quota: centsOf(json['cuota']),
      excessCredit: centsOf(json['excedenteCredito']),
      monthWithholdings: centsOf(json['retencionesMes']),
      previousWithholdings: centsOf(json['retencionesAnteriores']),
      deductedWithholdings: centsOf(json['retencionesDescontadas']),
      excessWithholdings: centsOf(json['excedenteRetenciones']),
      balanceToPay: centsOf(json['saldoAPagar']),
      salesCount: (counts['ventas']! as num).toInt(),
      purchasesCount: (counts['compras']! as num).toInt(),
    );
  }

  /// Un periodo con lo que declara.
  static BookPeriod period(Map<String, dynamic> json) {
    final declared = json['declarado'];
    return BookPeriod(
      period: json['periodo']! as String,
      state: PeriodState.fromCode(json['estado']! as String),
      ended: json['terminado'] == true,
      closedAt: _dateOrNull(json['cerradoEl']),
      entriesAfterClosing: (json['posterioresAlCierre']! as num).toInt(),
      needsSubstitute: json['requiereSustitutiva'] == true,
      summary: summary(json['resumen']! as Map<String, dynamic>),
      declared: declared is Map<String, dynamic> ? summary(declared) : null,
    );
  }

  /// Una opcion del selector de mes.
  static BookPeriodOption option(Map<String, dynamic> json) => BookPeriodOption(
    period: json['periodo']! as String,
    state: PeriodState.fromCode(json['estado']! as String),
    ended: json['terminado'] == true,
    closedAt: _dateOrNull(json['cerradoEl']),
  );
}
