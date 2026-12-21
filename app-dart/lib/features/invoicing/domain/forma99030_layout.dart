/// Como se llena la forma 99030 (declaracion de IVA): las tres secciones,
/// sus 48 conceptos y el numero de casilla de cada monto. Es el mismo
/// formulario que arma la web; los montos los calcula el core.
library;

/// Que tipo de monto es una linea de la forma.
enum Forma99030Kind {
  /// Lo que sale de los libros del mes.
  fromBooks,

  /// Lo que la forma suma o resta de otras casillas.
  calculated,

  /// Lo que viene de la declaracion anterior.
  carriedOver,

  /// Una casilla que esta forma de la app no llena (sustitutivas,
  /// percepciones, cesiones): se ve en 0.
  notApplicable,
}

/// Las tres partes de la forma.
enum Forma99030Section {
  /// Ventas y debitos fiscales (conceptos 1 al 9).
  debits('Débitos'),

  /// Compras y creditos fiscales (conceptos 10 al 26).
  credits('Créditos'),

  /// Cuota, retenciones y total a pagar (conceptos 27 al 48).
  settlement('A pagar');

  const Forma99030Section(this.label);

  /// El nombre que se muestra.
  final String label;
}

/// Un concepto de la forma con sus casillas.
class Forma99030Line {
  /// Crea la linea. Una linea trae casilla de base, de impuesto o las dos;
  /// la tercera parte de la forma usa una sola ([taxBox]).
  const Forma99030Line(
    this.item,
    this.concept, {
    this.baseBox,
    this.taxBox,
    this.kind = Forma99030Kind.fromBooks,
    this.highlight = false,
  });

  /// El numero de concepto, del 1 al 48.
  final int item;

  /// El texto del concepto, como en la forma.
  final String concept;

  /// La casilla de la base imponible, si el concepto la trae.
  final int? baseBox;

  /// La casilla del impuesto (o del monto, en la tercera parte).
  final int? taxBox;

  /// De donde sale el monto.
  final Forma99030Kind kind;

  /// Si es el total final que se destaca.
  final bool highlight;
}

const Forma99030Kind _calc = Forma99030Kind.calculated;
const Forma99030Kind _prev = Forma99030Kind.carriedOver;
const Forma99030Kind _na = Forma99030Kind.notApplicable;

/// Los conceptos de cada [Forma99030Section], en el orden de la forma.
const forma99030Lines = <Forma99030Section, List<Forma99030Line>>{
  Forma99030Section.debits: [
    Forma99030Line(1, 'Ventas internas no gravadas', baseBox: 40),
    Forma99030Line(2, 'Ventas de exportación', baseBox: 41),
    Forma99030Line(
      3,
      'Ventas internas gravadas por alícuota general',
      baseBox: 42,
      taxBox: 43,
    ),
    Forma99030Line(
      4,
      'Ventas internas gravadas por alícuota general más alícuota adicional',
      baseBox: 442,
      taxBox: 452,
    ),
    Forma99030Line(
      5,
      'Ventas internas gravadas por alícuota reducida',
      baseBox: 443,
      taxBox: 453,
    ),
    Forma99030Line(
      6,
      'Total ventas y débitos fiscales para efectos de determinación',
      baseBox: 46,
      taxBox: 47,
      kind: _calc,
    ),
    Forma99030Line(
      7,
      'Ajustes a los débitos fiscales de períodos anteriores',
      taxBox: 48,
    ),
    Forma99030Line(
      8,
      'Certificados de débitos fiscales exonerados (recibos de entes '
      'exonerados) registrados en el período',
      taxBox: 80,
    ),
    Forma99030Line(9, 'Total débitos fiscales', taxBox: 49, kind: _calc),
  ],
  Forma99030Section.credits: [
    Forma99030Line(
      10,
      'Compras no gravadas y/o sin derecho a crédito fiscal',
      baseBox: 30,
    ),
    Forma99030Line(
      11,
      'Importaciones gravadas por alícuota general',
      baseBox: 31,
      taxBox: 32,
    ),
    Forma99030Line(
      12,
      'Importaciones gravadas por alícuota general más alícuota adicional',
      baseBox: 312,
      taxBox: 322,
    ),
    Forma99030Line(
      13,
      'Importaciones gravadas por alícuota reducida',
      baseBox: 313,
      taxBox: 323,
    ),
    Forma99030Line(
      14,
      'Compras internas gravadas por alícuota general',
      baseBox: 33,
      taxBox: 34,
    ),
    Forma99030Line(
      15,
      'Compras internas gravadas por alícuota general más alícuota adicional',
      baseBox: 332,
      taxBox: 342,
    ),
    Forma99030Line(
      16,
      'Compras internas gravadas por alícuota reducida',
      baseBox: 333,
      taxBox: 343,
    ),
    Forma99030Line(
      17,
      'Total compras y créditos fiscales del período',
      baseBox: 35,
      taxBox: 36,
      kind: _calc,
    ),
    Forma99030Line(18, 'Créditos fiscales totalmente deducibles', taxBox: 70),
    Forma99030Line(
      19,
      'Créditos fiscales producto de la aplicación del porcentaje de la '
      'prorrata',
      taxBox: 37,
    ),
    Forma99030Line(
      20,
      'Total créditos fiscales deducibles (operación 70 + 37)',
      taxBox: 71,
      kind: _calc,
    ),
    Forma99030Line(
      21,
      'Excedente de créditos fiscales del mes anterior (ítem 60 de la '
      'declaración anterior)',
      taxBox: 20,
      kind: _prev,
    ),
    Forma99030Line(
      22,
      'Reintegro solicitado (solo exportadores)',
      taxBox: 21,
    ),
    Forma99030Line(
      23,
      'Reintegro solicitado por suministro de bienes o servicios a entes '
      'exonerados',
      taxBox: 81,
    ),
    Forma99030Line(
      24,
      'Ajustes a los créditos fiscales de períodos anteriores',
      taxBox: 38,
    ),
    Forma99030Line(
      25,
      'Certificados de débitos fiscales exonerados emitidos por entes '
      'exonerados y registrados en el período',
      taxBox: 82,
    ),
    Forma99030Line(26, 'Total créditos fiscales', taxBox: 39, kind: _calc),
  ],
  Forma99030Section.settlement: [
    Forma99030Line(
      27,
      'Total cuota tributaria del período',
      taxBox: 53,
      kind: _calc,
    ),
    Forma99030Line(
      28,
      'Excedente de crédito fiscal para el mes siguiente',
      taxBox: 60,
      kind: _calc,
    ),
    Forma99030Line(
      29,
      'Impuesto pagado en declaraciones sustituidas',
      taxBox: 22,
      kind: _na,
    ),
    Forma99030Line(
      30,
      'Retenciones descontadas en declaraciones sustituidas',
      taxBox: 51,
      kind: _na,
    ),
    Forma99030Line(
      31,
      'Percepciones descontadas en declaraciones sustituidas',
      taxBox: 24,
      kind: _na,
    ),
    Forma99030Line(32, 'Subtotal impuesto a pagar', taxBox: 78, kind: _calc),
    Forma99030Line(
      33,
      'Retenciones acumuladas por descontar',
      taxBox: 54,
      kind: _prev,
    ),
    Forma99030Line(34, 'Retenciones del período', taxBox: 66),
    Forma99030Line(
      35,
      'Créditos adquiridos por cesión de retenciones',
      taxBox: 72,
      kind: _na,
    ),
    Forma99030Line(
      36,
      'Recuperación de retenciones solicitada (saldo con antigüedad mayor a '
      'dos períodos impositivos)',
      taxBox: 73,
      kind: _na,
    ),
    Forma99030Line(37, 'Total retenciones', taxBox: 74, kind: _calc),
    Forma99030Line(
      38,
      'Retenciones soportadas y descontadas en esta declaración',
      taxBox: 55,
      kind: _calc,
    ),
    Forma99030Line(
      39,
      'Saldo de retenciones de IVA no aplicado',
      taxBox: 67,
      kind: _calc,
    ),
    Forma99030Line(40, 'Subtotal impuesto a pagar', taxBox: 56, kind: _calc),
    Forma99030Line(
      41,
      'Percepciones acumuladas en importaciones por descontar',
      taxBox: 57,
      kind: _na,
    ),
    Forma99030Line(42, 'Percepciones del período', taxBox: 68, kind: _na),
    Forma99030Line(
      43,
      'Créditos adquiridos por cesión de percepciones',
      taxBox: 75,
      kind: _na,
    ),
    Forma99030Line(
      44,
      'Recuperación de percepciones solicitada (saldo con antigüedad mayor a '
      'dos períodos impositivos)',
      taxBox: 76,
      kind: _na,
    ),
    Forma99030Line(45, 'Total percepciones', taxBox: 77, kind: _na),
    Forma99030Line(
      46,
      'Percepciones en aduanas descontadas en esta declaración',
      taxBox: 58,
      kind: _calc,
    ),
    Forma99030Line(
      47,
      'Saldo de percepciones en aduanas no aplicado',
      taxBox: 69,
      kind: _calc,
    ),
    Forma99030Line(
      48,
      'Total a pagar',
      taxBox: 90,
      kind: _calc,
      highlight: true,
    ),
  ],
};

/// Todas las casillas de la forma, sin repetir.
Set<int> forma99030AllBoxes() => {
  for (final lines in forma99030Lines.values)
    for (final line in lines) ...[
      ?line.baseBox,
      ?line.taxBox,
    ],
};
