/// Reglas de la factura de contingencia: puerto de `contingencia.ts` del
/// prototipo web (`seniatapp-facturacion`) y de las reglas del facturador.
library;

import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Por debajo de esta confianza se le pide a la persona revisar el dato con
/// la foto. Es el `umbralConfianza` que manda el facturador.
const confidenceThreshold = 0.85;

/// Si un dato leido con [confidence] hay que revisarlo con la foto.
///
/// Una foto ilegible ([legible] `false`) no marca nada: no hay lectura que
/// dudar, todo se escribe a mano.
bool isDoubtful(
  double confidence, {
  bool legible = true,
  double threshold = confidenceThreshold,
}) => legible && confidence < threshold;

String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

String _cut(String text, int max) =>
    text.length > max ? text.substring(0, max) : text;

/// `451` pasa a `000451`: el numero de la factura a 6 digitos (hasta 8).
/// Sin digitos devuelve vacio.
String normalizeNumber(String text) {
  final digits = _cut(_digits(text), 8);
  return digits.isEmpty ? '' : digits.padLeft(6, '0');
}

/// `451`, `00-451` o `00-000451` pasan a `00-000451`: el control preimpreso
/// del talonario. Sin digitos devuelve vacio.
String normalizeControl(String text) {
  final clean = text.replaceAll(RegExp(r'\s+'), '');
  final match = RegExp(r'^(\d{2})-(\d{1,8})$').firstMatch(clean);
  if (match != null) return '${match[1]}-${match[2]!.padLeft(6, '0')}';
  final digits = _cut(_digits(clean), 8);
  return digits.isEmpty ? '' : '00-${digits.padLeft(6, '0')}';
}

/// Si [control] ya normalizado cumple `^\d{2}-\d{6,8}$`.
bool isValidControl(String control) =>
    RegExp(r'^\d{2}-\d{6,8}$').hasMatch(control);

/// El RIF en mayusculas, sin espacios ni guiones.
String normalizeTaxId(String text) =>
    text.trim().toUpperCase().replaceAll('-', '');

/// Si [text] es un RIF del core: `[VEJPGC]` y nueve digitos.
bool isValidTaxId(String text) =>
    RegExp(r'^[VEJPGC]\d{9}$').hasMatch(normalizeTaxId(text));

String _taxIdKey(String text) =>
    text.replaceAll(RegExp('[^a-zA-Z0-9]'), '').toLowerCase();

/// Totales de los items del papel, en centimos y en bolivares.
class ContingencyTotals {
  /// Crea los totales.
  const ContingencyTotals({
    required this.baseCents,
    required this.vatCents,
    required this.totalCents,
  });

  /// Suma de las bases (con exento).
  final int baseCents;

  /// IVA total.
  final int vatCents;

  /// Total a pagar.
  final int totalCents;
}

/// Calcula los totales como el facturador: el IVA se redondea por alicuota,
/// sobre la base de cada una. El total ya viene sin las [promotions] (lineas
/// en negativo que no rebajan la base ni el IVA, [computeDraftTotals]).
ContingencyTotals computeTotals(
  List<ContingencyItem> items, {
  List<DocumentPromotion> promotions = const [],
}) {
  final totals = computeDraftTotals(items, promotions: promotions);
  return ContingencyTotals(
    baseCents: totals.subtotal,
    vatCents: totals.totalVat,
    totalCents: totals.total,
  );
}

/// Si el total que dice el papel cuadra con el calculado.
bool totalMatches(ContingencyTotals computed, int paperTotalCents) =>
    computed.totalCents == paperTotalCents;

/// Los datos finales de la factura, para compararlos con lo que leyo el OCR.
class FinalPaperData {
  /// Crea los datos finales.
  const FinalPaperData({
    required this.number,
    required this.control,
    required this.date,
    required this.receiverTaxId,
    required this.items,
    required this.totalCents,
  });

  /// Numero normalizado.
  final String number;

  /// Control normalizado.
  final String control;

  /// Fecha `AAAA-MM-DD`.
  final String date;

  /// RIF del receptor.
  final String receiverTaxId;

  /// Items finales.
  final List<ContingencyItem> items;

  /// Total del papel, en centimos.
  final int totalCents;
}

/// Cuantos datos de los que leyo el OCR termino cambiando la persona.
///
/// Cuenta numero, control, fecha, RIF del receptor, total y, en bloque, los
/// items. Una lectura ilegible da 0: no habia nada leido que corregir.
int countCorrected(PaperReading reading, FinalPaperData data) {
  if (!reading.legible) return 0;
  var n = 0;
  if (normalizeNumber(reading.number.value) != data.number) n++;
  if (normalizeControl(reading.control.value) != data.control) n++;
  if (reading.date.value != data.date) n++;
  if (_taxIdKey(reading.receiverTaxId.value) != _taxIdKey(data.receiverTaxId)) {
    n++;
  }
  if (reading.paperTotal.value != data.totalCents) n++;
  final read = reading.items;
  final changed =
      read.length != data.items.length ||
      [
        for (var i = 0; i < read.length; i++)
          if (read[i].description != data.items[i].description ||
              read[i].quantity != data.items[i].quantity ||
              read[i].priceCents != data.items[i].priceCents ||
              read[i].vat != data.items[i].vat)
            i,
      ].isNotEmpty;
  if (changed) n++;
  return n;
}

/// La hora (de Caracas) hasta la que esta bloqueada la firma:
/// `3:45 p. m.`.
String formatLockedUntil(DateTime until) {
  final c = caracasDate(until);
  final hour12 = c.hour % 12 == 0 ? 12 : c.hour % 12;
  final minutes = c.minute.toString().padLeft(2, '0');
  return '$hour12:$minutes ${c.hour < 12 ? 'a. m.' : 'p. m.'}';
}

/// El detalle que traen los fallos de este modulo, o `null`.
ContingencyErrorDetail? contingencyErrorDetail(Object? cause) =>
    cause is ContingencyErrorDetail ? cause : null;
