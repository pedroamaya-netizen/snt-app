/// Grupo de impuesto por el que se filtran la Cartelera y el Estado de cuenta.
///
/// El backend no trae una categoria: trae el codigo de impuesto (`impuesto`) y
/// un nombre corto (`renta`) cuyos valores posibles no estan documentados. El
/// grupo se decide **por codigo**, con la tabla de [TaxGroup.of], armada a
/// partir de las descripciones de `GET /api/catalogos/impuestos`.
///
/// Vive en `core` porque la usan dos features: si cada una tuviera su tabla,
/// un mismo pago podria ser "Retenciones" en una pantalla e "IVA" en la otra.
enum TaxGroup {
  /// Impuesto al valor agregado, en todas sus variantes salvo la retencion.
  vat('IVA'),

  /// Impuesto sobre la renta, declaraciones y anticipos.
  incomeTax('ISLR'),

  /// Impuesto a las grandes transacciones financieras.
  igtf('IGTF'),

  /// Retenciones de IVA y de ISLR, y demas regimenes de retencion.
  withholding('Retenciones'),

  /// El resto de los impuestos. No tiene chip propio: solo aparece en
  /// "Todas".
  other('Otros');

  const TaxGroup(this.label);

  /// Como se rotula en el chip de filtro.
  final String label;

  /// Los grupos que tienen chip, en el orden del diseño del 21/11 (IVA, ISLR,
  /// IGTF y Retenciones).
  static const List<TaxGroup> filterable = [vat, incomeTax, igtf, withholding];

  /// Grupo del codigo de impuesto [code].
  ///
  /// Un codigo desconocido, vacio o `null` cae en [other]: aparece en "Todas"
  /// y en ningun chip, que es preferible a adivinar su grupo.
  static TaxGroup of(String? code) => switch (code?.trim()) {
    // 30 IVA, 15 IVA en divisa, 30G IVA a entes gubernamentales,
    // 34 IVA bienes exentos o exonerados, 57 anticipo de IVA.
    '30' || '15' || '30G' || '34' || '57' => vat,
    // 25 ISLR personas naturales, 26 ISLR personas juridicas,
    // 28 y 29 estimadas PJ y PN, 44 anticipo de ISLR.
    '25' || '26' || '28' || '29' || '44' => incomeTax,
    // 20 y 21 grandes transacciones financieras, 20B transacciones
    // financieras.
    '20' || '21' || '20B' => igtf,
    // 11 a 14 retenciones de ISLR, 18 retencion de loteria, 35 regimen de
    // retencion de IVA, 36 retencion de IVA a tarjetas, 62 impuesto retenido
    // por cuenta de terceros, 74 a 76 salarios, dividendos y ganancias
    // fortuitas.
    '11' ||
    '12' ||
    '13' ||
    '14' ||
    '18' ||
    '35' ||
    '36' ||
    '62' ||
    '74' ||
    '75' ||
    '76' => withholding,
    _ => other,
  };
}
