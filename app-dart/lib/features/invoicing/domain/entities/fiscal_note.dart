/// Tipo de nota que se emite sobre una factura.
enum NoteKind {
  /// Nota de credito.
  credit,

  /// Nota de debito.
  debit;

  /// Valor que viaja en el query `tipo` de la URL.
  String get queryValue => switch (this) {
    credit => 'credito',
    debit => 'debito',
  };

  /// Titulo de la pantalla.
  String get title => switch (this) {
    credit => 'Nota de crédito',
    debit => 'Nota de débito',
  };

  /// Los motivos fijos que acepta el core, tal cual: cualquier otro texto se
  /// rechaza con 422 `MOTIVO_INVALIDO`, asi que no se traducen ni se
  /// retocan. Solo la nota de debito los tiene; la de credito lleva un
  /// [NoteAdjustmentType] y el motivo en texto libre (10/12).
  List<String> get reasons => switch (this) {
    credit => const [],
    debit => const [
      'Error en el precio (facturé de menos)',
      'Servicios o ítems no incluidos',
      'Intereses o cargos adicionales',
    ],
  };

  /// El tipo de documento del core: `NOTA_CREDITO` o `NOTA_DEBITO`.
  String get documentCode => switch (this) {
    credit => 'NOTA_CREDITO',
    debit => 'NOTA_DEBITO',
  };

  /// Tramo de la ruta del core: `credit-notes` o `debit-notes`.
  String get pathSegment => switch (this) {
    credit => 'credit-notes',
    debit => 'debit-notes',
  };

  /// Lee el tipo del query: `debito` es [debit]; todo lo demas, [credit].
  static NoteKind fromQuery(String? value) =>
      value == 'debito' ? debit : credit;
}

/// Largo maximo del motivo libre de la nota de credito, en unidades UTF-16
/// (`String.length`, como el core).
const int noteReasonMaxLength = 250;

/// Tipo de ajuste de una nota de credito (`tipoAjuste` del core). La nota de
/// debito no lo lleva.
///
/// El orden es el del selector. «Descuento posterior» ya no existe: el
/// descuento va en la factura.
enum NoteAdjustmentType {
  /// La factura cobro de mas.
  priceError('ERROR_PRECIO', 'Error en el precio (facturé de más)'),

  /// Devolucion de lo vendido.
  returned('DEVOLUCION', 'Devolución de bienes o servicios'),

  /// Deja sin efecto toda la factura.
  annulment('ANULACION', 'Anulación de la operación');

  const NoteAdjustmentType(this.code, this.label);

  /// Valor que viaja al core y que se firma: `ERROR_PRECIO`.
  final String code;

  /// Texto para mostrar.
  final String label;

  /// El tipo de [code], o `null` si no lo conocemos.
  static NoteAdjustmentType? fromCode(String? code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }

  /// El tipo cuyo [label] es [reason]: antes del tipo de ajuste, el motivo
  /// de una nota de credito era una de estas etiquetas (como lo trae el QR
  /// de la web). `null` si no es ninguna.
  static NoteAdjustmentType? fromLegacyReason(String? reason) {
    for (final type in values) {
      if (type.label == reason) return type;
    }
    return null;
  }
}

final _discountReason = RegExp(
  'descuento|rebaja|bonificaci[oó]n',
  caseSensitive: false,
  unicode: true,
);

/// Lo que se avisa cuando el motivo habla de un descuento o una rebaja.
const noteDiscountReasonMessage =
    'Los descuentos y rebajas posteriores a la venta no se documentan con '
    'una nota de crédito. Usa devolución, anulación o error en el precio.';

/// Si el [reason] de una nota de credito es un descuento, rebaja o
/// bonificacion posterior a la venta (18/12, como la web y V2): eso no se
/// documenta con nota de credito. Es una ayuda del telefono por el texto
/// que se escribe; la regla es del Equipo Tributario y el core es quien
/// manda.
bool noteReasonIsDiscount(String reason) => _discountReason.hasMatch(reason);

/// El problema del motivo libre [reason] de una nota de credito, o `null`
/// si sirve: obligatorio, de hasta [noteReasonMaxLength] caracteres y que no
/// sea un descuento posterior a la venta.
String? noteReasonError(String reason) {
  final text = noteReasonText(reason);
  if (text.isEmpty) return 'Escribe el motivo.';
  if (noteReasonIsDiscount(text)) return noteDiscountReasonMessage;
  if (text.length > noteReasonMaxLength) {
    return 'El motivo admite hasta $noteReasonMaxLength caracteres.';
  }
  return null;
}

/// El motivo libre tal como viaja y se firma: sin espacios en los extremos
/// y en una sola linea. Un salto de linea dentro del motivo se confundiria
/// con las lineas `item=` del texto que firma el telefono.
String noteReasonText(String reason) =>
    reason.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
