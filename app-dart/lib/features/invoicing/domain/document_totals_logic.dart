/// Totales de una factura o proforma por alicuota, con las promociones y
/// regalos (18/12, como la web): la replica en la app de
/// `CalculadoraTotales` del core, para que el resumen y la vista previa den
/// los mismos numeros que el documento emitido.
///
/// Reglas:
/// - una promocion o regalo es una **linea en negativo**: el bien regalado
///   va como un item normal con su IVA, y la promocion rebaja el total sin
///   tocar la base ni el IVA; el monto de la promocion incluye el IVA y no
///   pasa del precio del bien con su IVA ([promotionCapCents]);
/// - la base se acumula por alicuota y se redondea una sola vez, a dos
///   decimales y mitad hacia arriba; el IVA tambien se redondea por
///   alicuota;
/// - con precios que incluyen el IVA la base sale de dividir el monto entre
///   `1 + tasa` y el IVA es lo que sobra. La app siempre manda precios sin
///   IVA; el caso esta para leer igual que el core.
library;

import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

/// Largo maximo del texto de una promocion que acepta el core.
const maxDiscountDescriptionLength = 250;

/// Los `codigo` con que el core rechaza un descuento (422).
const discountExceedsItemCode = 'DESCUENTO_EXCEDE_ITEM';

/// Ver [discountExceedsItemCode]: descuento negativo.
const discountInvalidCode = 'DESCUENTO_INVALIDO';

/// Ver [discountExceedsItemCode]: descuento sin texto.
const discountWithoutDescriptionCode = 'DESCUENTO_SIN_DESCRIPCION';

/// Ver [discountExceedsItemCode]: descuento en una nota.
const discountNotAllowedCode = 'DESCUENTO_NO_APLICA';

/// La parte general (16 %) de la alicuota adicional `A`, en puntos.
const additionalGeneralPercent = 16;

/// La parte propia de la alicuota adicional `A` (15 %), en puntos.
const additionalExtraPercent = 15;

/// Los totales de un documento, en centimos.
class DraftTotals {
  /// Crea los totales.
  const DraftTotals({
    required this.base,
    required this.vat,
    required this.promotions,
  });

  /// La base de cada alicuota. La de exento es el monto exento.
  final Map<VatRate, int> base;

  /// El IVA de cada alicuota; el de exento es cero.
  final Map<VatRate, int> vat;

  /// Lo que rebajan las promociones y regalos (nunca mas que el total con
  /// IVA).
  final int promotions;

  /// La base de [rate].
  int baseOf(VatRate rate) => base[rate] ?? 0;

  /// El IVA de [rate].
  int vatOf(VatRate rate) => vat[rate] ?? 0;

  /// Suma de las bases, con el exento: el `subtotal` del core.
  int get subtotal => base.values.fold(0, (a, b) => a + b);

  /// Suma del IVA de todas las alicuotas.
  int get totalVat => vat.values.fold(0, (a, b) => a + b);

  /// Subtotal mas IVA, sin rebajar las promociones.
  int get gross => subtotal + totalVat;

  /// Lo que se paga sin IGTF: el total con IVA ya sin las promociones.
  int get total => gross - promotions;
}

/// Divide [numerator] entre [denominator] (los dos positivos o cero) con
/// redondeo mitad hacia arriba.
int _halfUp(int numerator, int denominator) =>
    (numerator * 2 + denominator) ~/ (denominator * 2);

/// Los totales de [items] como los calcula el core.
DraftTotals computeDraftTotals(
  List<ContingencyItem> items, {
  List<DocumentPromotion> promotions = const [],
  bool pricesIncludeVat = false,
}) {
  final gross = <VatRate, int>{for (final r in VatRate.values) r: 0};
  for (final item in items) {
    gross[item.vat] = gross[item.vat]! + item.amountCents;
  }
  final base = <VatRate, int>{};
  final vat = <VatRate, int>{};
  for (final rate in VatRate.values) {
    final amount = gross[rate]!;
    if (pricesIncludeVat && rate.percent > 0) {
      // monto / (1 + tasa): en centimos, monto * 100 / (100 + puntos).
      final rateBase = _halfUp(amount * 100, 100 + rate.percent);
      base[rate] = rateBase;
      vat[rate] = amount - rateBase;
    } else {
      base[rate] = amount;
      vat[rate] = _halfUp(amount * rate.percent, 100);
    }
  }
  final totals = DraftTotals(base: base, vat: vat, promotions: 0);
  final asked = promotions.fold(0, (a, p) => a + p.amountCents);
  return DraftTotals(
    base: base,
    vat: vat,
    promotions: asked < totals.gross ? asked : totals.gross,
  );
}

/// Lo mas que puede rebajar una promocion sobre [item]: su monto mas su IVA
/// (`16 %`, `8 %` o `31 %`; el exento no tiene), con el IVA redondeado half-up
/// como el de la linea.
int promotionCapCents(ContingencyItem item) =>
    item.amountCents + _halfUp(item.amountCents * item.vat.percent, 100);

/// El IVA de la alicuota adicional partido en sus dos componentes, como lo
/// muestra el prototipo: la parte general (16 % de [base], redondeada) y la
/// adicional, que es lo que falta para llegar a [vat]. Asi las dos partes
/// suman siempre el IVA del core.
(int general, int extra) additionalVatSplit(int base, int vat) {
  final general = _halfUp(base * additionalGeneralPercent, 100);
  return (general, vat - general);
}

/// El rotulo de la base de [rate] en un resumen: la adicional se muestra
/// como «16 % + 15 %».
String baseRowLabel(VatRate rate) => switch (rate) {
  VatRate.additional => 'Base imponible 16 % + 15 %',
  VatRate.exempt => 'Monto exento (E)',
  _ => 'Base imponible ${rate.percent} %',
};

/// Las filas del IVA de [rate] en un resumen: `(rotulo, centimos)`. La
/// adicional va en dos filas, «IVA 16 % (base adicional)» e «IVA 15 %
/// adicional» ([additionalVatSplit]).
List<(String, int)> vatRowsOf(VatRate rate, int base, int vat) {
  if (rate != VatRate.additional) return [('IVA ${rate.percent} %', vat)];
  final (general, extra) = additionalVatSplit(base, vat);
  return [
    ('IVA $additionalGeneralPercent % (base adicional)', general),
    ('IVA $additionalExtraPercent % adicional', extra),
  ];
}

/// Lo que dice el campo del monto de una promocion, o `null` si sirve. El
/// monto (con IVA) tiene que ser mayor que cero y no pasar del precio del
/// bien con su IVA ([capCents], [promotionCapCents]): un regalo completo es
/// ese tope.
String? discountAmountProblem(int cents, int capCents) {
  if (capCents <= 0) return 'Primero escribe el precio del producto.';
  if (cents <= 0) return 'Escribe el monto de la promoción.';
  if (cents > capCents) {
    return 'No puede pasar del precio del producto con su IVA.';
  }
  return null;
}

/// Lo que dice el campo del texto de una promocion, o `null` si sirve
/// (`DESCUENTO_SIN_DESCRIPCION` del core; el largo lo corta el campo).
String? discountDescriptionProblem(String text) => text.trim().isEmpty
    ? 'Escribe cómo sale la promoción en la factura.'
    : null;

/// El porcentaje de descuento de una linea para la columna «% Desc.» del
/// PDF: `25,00 %`. [amountCents] es el monto sin rebajar; sin monto, cero.
String discountPercentText(int discountCents, int amountCents) {
  if (amountCents <= 0 || discountCents <= 0) return '0,00 %';
  final hundredths = _halfUp(discountCents * 10000, amountCents);
  final whole = hundredths ~/ 100;
  final decimals = (hundredths % 100).toString().padLeft(2, '0');
  return '$whole,$decimals %';
}
