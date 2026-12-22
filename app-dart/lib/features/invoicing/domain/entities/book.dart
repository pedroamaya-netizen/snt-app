import 'dart:typed_data';

/// Libro del IVA que se consulta.
enum BookKind {
  /// Libro de ventas: lo emitido y las retenciones recibidas.
  sales('VENTAS', 'ventas'),

  /// Libro de compras: lo recibido y las retenciones practicadas.
  purchases('COMPRAS', 'compras');

  const BookKind(this.code, this.path);

  /// Codigo del facturador (`libro`).
  final String code;

  /// Segmento de la ruta del facturador.
  final String path;

  /// El libro de [code], o `null` si no se conoce.
  static BookKind? fromCode(String code) {
    for (final kind in values) {
      if (kind.code == code) return kind;
    }
    return null;
  }
}

/// Estado de un periodo (mes) del libro.
enum PeriodState {
  /// Se puede seguir registrando; aun no se guarda lo declarado.
  open,

  /// Se guardo lo declarado; lo que entre despues se marca.
  closed;

  /// El estado de [code] (`ABIERTO` o `CERRADO`).
  static PeriodState fromCode(String code) => code == 'CERRADO' ? closed : open;
}

/// Clase de un asiento del libro.
enum BookEntryClass {
  /// Una factura o una nota.
  document,

  /// Un comprobante de retencion del IVA.
  withholdingVoucher,
}

/// Tipo de un asiento del libro.
enum BookEntryType {
  /// Factura.
  invoice,

  /// Nota de credito: sus montos vienen en negativo.
  creditNote,

  /// Nota de debito.
  debitNote,

  /// Comprobante de retencion del IVA.
  withholdingVoucher,

  /// Reporte Z de una maquina fiscal: el resumen de ventas del dia.
  zReport,

  /// Planilla de importacion (compras).
  importForm,
}

/// Una columna de montos de los libros (Reglamento de la Ley del IVA,
/// art. 73). El Excel y el PDF llevan todas.
enum BookAmountColumn {
  /// Total con IVA.
  total('TOTAL CON IVA'),

  /// Exento.
  exempt('EXENTO'),

  /// Exonerado.
  exonerated('EXONERADO'),

  /// No sujeto.
  notSubject('NO SUJETO'),

  /// Ventas de exportacion.
  exported('EXPORTACIÓN'),

  /// Base imponible al 16 %.
  base16('BASE 16 %'),

  /// IVA al 16 %.
  vat16('IVA 16 %'),

  /// Base imponible al 8 %.
  base8('BASE 8 %'),

  /// IVA al 8 %.
  vat8('IVA 8 %'),

  /// Base imponible de la alicuota general mas la adicional (suntuario):
  /// va una sola vez, como en el documento.
  base31('BASE 16 % + 15 % ADIC.'),

  /// La parte del 16 % del IVA de la alicuota adicional.
  vat31General('IVA 16 % (BASE ADIC.)'),

  /// La parte del 15 % adicional del IVA de la alicuota adicional.
  vat31Additional('IVA 15 % ADIC.'),

  /// IVA retenido.
  withheld('IVA RETENIDO');

  const BookAmountColumn(this.label);

  /// Encabezado de la columna.
  final String label;
}

/// Los montos de un asiento o los totales del periodo, en centimos.
class BookAmounts {
  /// Crea los montos.
  const BookAmounts({
    this.total = 0,
    this.exempt = 0,
    this.exonerated = 0,
    this.notSubject = 0,
    this.base16 = 0,
    this.vat16 = 0,
    this.base8 = 0,
    this.vat8 = 0,
    this.base31 = 0,
    this.vat31 = 0,
    this.vat31General = 0,
    this.vat31Additional = 0,
    this.withheld = 0,
    this.exported = 0,
  });

  /// Ventas de exportacion.
  final int exported;

  /// Total con IVA, sin IGTF.
  final int total;

  /// Exento.
  final int exempt;

  /// Exonerado.
  final int exonerated;

  /// No sujeto.
  final int notSubject;

  /// Base al 16 %.
  final int base16;

  /// IVA al 16 %.
  final int vat16;

  /// Base al 8 %.
  final int base8;

  /// IVA al 8 %.
  final int vat8;

  /// Base a la alicuota general mas la adicional (31 %).
  final int base31;

  /// IVA a la alicuota general mas la adicional (31 %), completo.
  final int vat31;

  /// La parte del 16 % de [vat31] (`ivaGeneralSobreAdicional`).
  final int vat31General;

  /// La parte del 15 % adicional de [vat31] (`ivaAdicional15`): con
  /// [vat31General] suma exactamente [vat31].
  final int vat31Additional;

  /// IVA retenido.
  final int withheld;

  /// El monto de [column].
  int of(BookAmountColumn column) => switch (column) {
    BookAmountColumn.total => total,
    BookAmountColumn.exported => exported,
    BookAmountColumn.exempt => exempt,
    BookAmountColumn.exonerated => exonerated,
    BookAmountColumn.notSubject => notSubject,
    BookAmountColumn.base16 => base16,
    BookAmountColumn.vat16 => vat16,
    BookAmountColumn.base8 => base8,
    BookAmountColumn.vat8 => vat8,
    BookAmountColumn.base31 => base31,
    BookAmountColumn.vat31General => vat31General,
    BookAmountColumn.vat31Additional => vat31Additional,
    BookAmountColumn.withheld => withheld,
  };

  /// Base imponible de todas las alicuotas.
  int get taxableBase => base16 + base8 + base31;

  /// IVA de todas las alicuotas.
  int get vat => vat16 + vat8 + vat31;

  /// Lo que no paga IVA: exento, exonerado y no sujeto.
  int get untaxed => exempt + exonerated + notSubject;
}

/// Un asiento del libro: una factura, una nota o un comprobante.
class BookEntry {
  /// Crea el asiento.
  const BookEntry({
    required this.position,
    required this.id,
    required this.entryClass,
    required this.type,
    required this.number,
    required this.date,
    required this.counterpartyTaxId,
    required this.counterpartyName,
    required this.amounts,
    this.controlNumber,
    this.affectsId,
    this.affectsNumber,
    this.annulled = false,
    this.isAnnulmentNote = false,
    this.afterClosing = false,
    this.withholdingNumber,
    this.withholdingDate,
    this.additionalRateLabel,
    this.taxpayer = true,
    this.invoiceRange,
  });

  /// Si el comprador es contribuyente (ventas).
  final bool taxpayer;

  /// Reporte Z: de que factura a que factura va.
  final String? invoiceRange;

  /// Lugar en el libro (1 a n, por fecha).
  final int position;

  /// Id del documento o del comprobante.
  final String id;

  /// Si es un documento o un comprobante de retencion.
  final BookEntryClass entryClass;

  /// Tipo del asiento.
  final BookEntryType type;

  /// Numero del documento.
  final String number;

  /// Numero de control, si lo tiene.
  final String? controlNumber;

  /// Fecha del asiento.
  final DateTime date;

  /// RIF del cliente (ventas) o del proveedor (compras).
  final String counterpartyTaxId;

  /// Nombre del cliente o del proveedor.
  final String counterpartyName;

  /// Id de la factura que afecta una nota o un comprobante.
  final String? affectsId;

  /// Numero de la factura que afecta una nota o un comprobante.
  final String? affectsNumber;

  /// La factura fue anulada; conserva sus montos.
  final bool annulled;

  /// Es la nota de credito que anula una factura.
  final bool isAnnulmentNote;

  /// Se registro despues del cierre: obliga a una sustitutiva.
  final bool afterClosing;

  /// Montos del asiento.
  final BookAmounts amounts;

  /// Numero del comprobante de retencion del documento: en ventas, el que
  /// emitio el cliente; en compras, el que emiti como agente. `null` sin
  /// retencion.
  final String? withholdingNumber;

  /// Fecha del comprobante de retencion (en compras, la de aplicacion).
  final DateTime? withholdingDate;

  /// Rotulo de la alicuota adicional tal como lo manda el core
  /// (`alicuotaEtiqueta`, «16 % + 15 % adic.»); `null` si el asiento no
  /// tiene base en esa alicuota.
  final String? additionalRateLabel;
}

/// Un libro de un periodo con sus asientos.
class Book {
  /// Crea el libro.
  const Book({
    required this.taxId,
    required this.kind,
    required this.period,
    required this.state,
    required this.count,
    required this.totals,
    required this.entries,
    this.closedAt,
    this.fiscalDebit,
    this.withheldByBuyers,
    this.deductibleCredit,
    this.forma30,
    this.isExample = false,
  });

  /// Datos de ejemplo: no son documentos reales.
  final bool isExample;

  /// RIF del titular, sin guiones.
  final String taxId;

  /// Ventas o compras.
  final BookKind kind;

  /// Periodo `AAAAMM`.
  final String period;

  /// Estado del periodo.
  final PeriodState state;

  /// Cuando se cerro, si esta cerrado.
  final DateTime? closedAt;

  /// Cantidad de asientos del periodo.
  final int count;

  /// Totales de todo el periodo.
  final BookAmounts totals;

  /// Los asientos, por fecha.
  final List<BookEntry> entries;

  /// Ventas: el debito fiscal del mes (`resumen.debitoFiscalTotal`).
  /// `null` en compras o si el core no lo manda.
  final int? fiscalDebit;

  /// Ventas: lo que retuvieron los compradores (`forma30.total.ivaRetenido`).
  /// `null` en compras o si el core no lo manda.
  final int? withheldByBuyers;

  /// Compras: los creditos fiscales deducibles del mes
  /// (`resumen.totalCreditosDeducibles`). `null` en ventas o si el core no
  /// lo manda.
  final int? deductibleCredit;

  /// Ventas: el resumen del mes para la Forma 30; `null` en compras o en un
  /// core anterior al 11/12.
  final Forma30? forma30;
}

/// Un monto del resumen de la Forma 30: base e IVA, en centimos. En la
/// alicuota adicional el IVA trae ademas sus dos partes.
class Forma30Line {
  /// Crea la linea.
  const Forma30Line({
    this.base = 0,
    this.vat = 0,
    this.vatGeneralPart,
    this.vatAdditionalPart,
  });

  /// Base imponible (en la exenta, el monto exento).
  final int base;

  /// Impuesto (en la adicional, el 31 % completo).
  final int vat;

  /// Parte del 16 % del IVA de la adicional; `null` en las demas.
  final int? vatGeneralPart;

  /// Parte del 15 % adicional; `null` fuera de la adicional.
  final int? vatAdditionalPart;

  /// Si no tiene ningun monto.
  bool get isZero => base == 0 && vat == 0;
}

/// Una alicuota del resumen por tipo de documento. Las notas de credito
/// vienen en negativo y [net] es la suma.
class Forma30Movements {
  /// Crea los movimientos.
  const Forma30Movements({
    this.invoices = const Forma30Line(),
    this.debitNotes = const Forma30Line(),
    this.creditNotes = const Forma30Line(),
    this.net = const Forma30Line(),
  });

  /// Facturas.
  final Forma30Line invoices;

  /// Notas de debito.
  final Forma30Line debitNotes;

  /// Notas de credito (negativas).
  final Forma30Line creditNotes;

  /// Neto de las tres.
  final Forma30Line net;

  /// Si ninguna linea tiene montos.
  bool get isZero =>
      invoices.isZero && debitNotes.isZero && creditNotes.isZero && net.isZero;
}

/// Las ventas de un tipo de comprador por alicuota.
class Forma30Block {
  /// Crea el bloque.
  const Forma30Block({
    this.general = const Forma30Movements(),
    this.reduced = const Forma30Movements(),
    this.additional = const Forma30Movements(),
    this.exempt = const Forma30Movements(),
    this.fiscalDebit = 0,
    this.withheld = 0,
  });

  /// Alicuota general (16 %).
  final Forma30Movements general;

  /// Alicuota reducida (8 %).
  final Forma30Movements reduced;

  /// General mas adicional (16 % + 15 %).
  final Forma30Movements additional;

  /// Exentas (sin IVA).
  final Forma30Movements exempt;

  /// Debito fiscal: el neto de las tres alicuotas.
  final int fiscalDebit;

  /// IVA que retuvieron los compradores (las notas de credito restan).
  final int withheld;
}

/// Las ventas del mes como las pide la declaracion de IVA (Forma 30), por
/// tipo de comprador. Lo arma el core con los mismos renglones del libro.
class Forma30 {
  /// Crea el resumen.
  const Forma30({
    required this.contributors,
    required this.nonContributors,
    required this.total,
  });

  /// Compradores contribuyentes (RIF J, G o C, o sujeto pasivo especial).
  final Forma30Block contributors;

  /// No contribuyentes (V, E, P y el consumidor final).
  final Forma30Block nonContributors;

  /// La suma de los dos.
  final Forma30Block total;
}

/// El PDF de un libro tal como lo arma el core.
class BookPdfFile {
  /// Crea el archivo.
  const BookPdfFile({required this.fileName, required this.bytes});

  /// Nombre del `Content-Disposition`, o uno armado en la app si no vino.
  final String fileName;

  /// Contenido del PDF.
  final Uint8List bytes;
}

/// Lo que se declara en el mes (Reglamento de la Ley del IVA, art. 72), en
/// centimos.
class PeriodSummary {
  /// Crea el resumen.
  const PeriodSummary({
    required this.fiscalDebit,
    required this.fiscalCredit,
    required this.previousCredit,
    required this.quota,
    required this.excessCredit,
    required this.monthWithholdings,
    required this.previousWithholdings,
    required this.deductedWithholdings,
    required this.excessWithholdings,
    required this.balanceToPay,
    required this.salesCount,
    required this.purchasesCount,
  });

  /// IVA de las ventas.
  final int fiscalDebit;

  /// IVA de las compras.
  final int fiscalCredit;

  /// Credito a favor que pasa del mes anterior.
  final int previousCredit;

  /// Cuota del mes (nunca negativa).
  final int quota;

  /// Credito que sobra y pasa al mes siguiente.
  final int excessCredit;

  /// Retenciones que hicieron al contribuyente este mes.
  final int monthWithholdings;

  /// Retenciones de meses anteriores por descontar.
  final int previousWithholdings;

  /// Retenciones que se descuentan este mes, hasta la cuota.
  final int deductedWithholdings;

  /// Retenciones que sobran y pasan al mes siguiente.
  final int excessWithholdings;

  /// Saldo a pagar.
  final int balanceToPay;

  /// Asientos del libro de ventas.
  final int salesCount;

  /// Asientos del libro de compras.
  final int purchasesCount;
}

/// Un periodo con lo que declara y su estado de cierre.
class BookPeriod {
  /// Crea el periodo.
  const BookPeriod({
    required this.period,
    required this.state,
    required this.ended,
    required this.entriesAfterClosing,
    required this.needsSubstitute,
    required this.summary,
    this.closedAt,
    this.declared,
  });

  /// Periodo `AAAAMM`.
  final String period;

  /// Abierto o cerrado.
  final PeriodState state;

  /// El mes ya termino: solo entonces se puede cerrar.
  final bool ended;

  /// Cuando se cerro.
  final DateTime? closedAt;

  /// Asientos registrados despues del cierre.
  final int entriesAfterClosing;

  /// Hay que presentar una declaracion sustitutiva.
  final bool needsSubstitute;

  /// Lo que dicen hoy los libros.
  final PeriodSummary summary;

  /// Lo que se guardo al cerrar; `null` mientras esta abierto.
  final PeriodSummary? declared;
}

/// Una opcion del selector de mes.
class BookPeriodOption {
  /// Crea la opcion.
  const BookPeriodOption({
    required this.period,
    required this.state,
    required this.ended,
    this.closedAt,
  });

  /// Periodo `AAAAMM`.
  final String period;

  /// Abierto o cerrado.
  final PeriodState state;

  /// El mes ya termino.
  final bool ended;

  /// Cuando se cerro.
  final DateTime? closedAt;
}
