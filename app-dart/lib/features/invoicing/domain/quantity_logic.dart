import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';

/// Cantidades con decimales en los items de la factura (18/12/2026): el core
/// acepta hasta 6. Comparte con los despachos la lectura en millonesimas
/// (`parseQuantity`) y el texto (`formatDispatchQuantity`).
///
/// El monto de la linea es cantidad por precio con redondeo half-up al
/// centimo, sin errores de coma flotante: la cantidad se lleva a millonesimas
/// (enteros) antes de multiplicar.
const maxItemQuantity = 99999;

/// La cantidad escrita [text] como numero, o `null` si no sirve.
double? itemQuantityOf(String text) {
  final micros = parseQuantity(text);
  return micros == null ? null : micros / quantityScale;
}

/// Lo que esta mal en la cantidad escrita de un item, o `null` si sirve:
/// mayor que cero, hasta 6 decimales y no mas de [maxItemQuantity].
String? itemQuantityProblem(String text) {
  final micros = parseQuantity(text);
  if (micros == null) {
    return text.trim().isEmpty || RegExp(r'^[0.,]+$').hasMatch(text.trim())
        ? 'Indica la cantidad.'
        : 'Usa un número, con hasta 6 decimales.';
  }
  if (micros > maxItemQuantity * quantityScale) return 'Máximo 99.999.';
  return null;
}

/// El monto en centimos de [quantity] unidades a [priceCents] cada una, con
/// redondeo half-up al centimo.
int amountCentsOf(double quantity, int priceCents) {
  final micros = (quantity * quantityScale).round();
  final whole = micros ~/ quantityScale;
  final fraction = micros % quantityScale;
  // La parte entera y la fraccionaria por separado: no desborda aunque el
  // precio sea muy alto.
  return whole * priceCents +
      (fraction * priceCents + quantityScale ~/ 2) ~/ quantityScale;
}

/// La cantidad para el JSON: entera si lo es (`2`), si no con sus decimales
/// (`1.5`).
num itemQuantityJson(double quantity) =>
    quantity == quantity.truncateToDouble() ? quantity.toInt() : quantity;
