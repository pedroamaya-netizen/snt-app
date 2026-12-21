import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';

// Reglas de las ordenes de entrega y guias de despacho (11/12) que la app
// valida antes de mandar: los limites, las cantidades y lo pendiente. El
// core vuelve a validar todo.

/// Largo maximo de la direccion de destino y de la descripcion del motivo.
const int dispatchLongTextMax = 250;

/// Largo maximo de la unidad de una linea.
const int dispatchUnitMax = 20;

/// Largo maximo de la descripcion de una linea.
const int dispatchDescriptionMax = 250;

/// Largo maximo de la placa y de la cedula del conductor.
const int dispatchShortCodeMax = 15;

/// Largo maximo del vehiculo.
const int dispatchVehicleMax = 100;

/// Largo maximo de la marca, el modelo, el numero de transporte, la licencia
/// y el contacto del conductor.
const int dispatchTransportFieldMax = 50;

/// Largo maximo del nombre del conductor y del destinatario.
const int dispatchNameMax = 150;

/// Lineas que admite un despacho.
const int dispatchMaxLines = 500;

/// La unidad que se propone en una linea nueva.
const String dispatchDefaultUnit = 'UND';

/// Las unidades que ofrece el selector de cada linea, como `(codigo,
/// nombre)` (14/12, igual que la web). Viaja el codigo, como texto.
const List<(String, String)> dispatchUnits = [
  ('UND', 'Unidad'),
  ('CAJA', 'Caja'),
  ('BULTO', 'Bulto'),
  ('PAQ', 'Paquete'),
  ('DOC', 'Docena'),
  ('PAR', 'Par'),
  ('KG', 'Kilogramo'),
  ('TON', 'Tonelada'),
  ('LT', 'Litro'),
  ('M3', 'Metro cúbico'),
];

/// Las opciones del selector de unidad como `(codigo, texto)`: las de
/// [dispatchUnits] (`UND · Unidad`) y, si la linea ya trae una unidad
/// [current] que no esta en la lista, esa al final, tal cual, para no
/// perderla.
List<(String, String)> dispatchUnitOptions([String? current]) {
  final options = [
    for (final (code, name) in dispatchUnits) (code, '$code · $name'),
  ];
  final extra = current?.trim() ?? '';
  if (extra.isNotEmpty && !options.any((o) => o.$1 == extra)) {
    options.add((extra, extra));
  }
  return options;
}

/// Las unidades de medida (peso o volumen): con ellas la cantidad ya dice
/// «capacidad, peso o volumen» y el peso es opcional. Con las demas es
/// obligatorio (`PESO_REQUERIDO`, Providencia 0071, art. 21).
const Set<String> dispatchMeasureUnits = {'KG', 'TON', 'LT', 'M3'};

/// Si una linea con [unit] tiene que llevar peso.
bool dispatchWeightRequired(String? unit) =>
    !dispatchMeasureUnits.contains(unit?.trim().toUpperCase());

/// El peso unitario que se precarga al elegir [unit] (como el Vercel): 1 kg
/// por KG y 1000 kg por TON; `null` con las demas.
WeightGrams? dispatchUnitWeightPreset(String? unit) =>
    switch (unit?.trim().toUpperCase()) {
      'KG' => gramsPerKg,
      'TON' => 1000 * gramsPerKg,
      _ => null,
    };

final RegExp _weightPattern = RegExp(r'^\d{1,12}([.,]\d{1,3})?$');
final RegExp _pricePattern = RegExp(r'^\d{1,13}([.,]\d{1,2})?$');

/// Lee un peso escrito en kg (`1,2`, `12`) como gramos. `null` si no es un
/// numero positivo con hasta 3 decimales.
WeightGrams? parseWeight(String text) => _parseScaled(text, _weightPattern, 3);

/// Lee un precio escrito en bolivares (`25,50`, `100`) como centimos.
/// `null` si no es un numero positivo con hasta 2 decimales.
int? parseDispatchPrice(String text) => _parseScaled(text, _pricePattern, 2);

int? _parseScaled(String text, RegExp pattern, int decimals) {
  final value = text.trim();
  if (!pattern.hasMatch(value)) return null;
  final parts = value.replaceAll(',', '.').split('.');
  var scale = 1;
  for (var i = 0; i < decimals; i++) {
    scale *= 10;
  }
  final whole = int.parse(parts[0]);
  final fraction = parts.length == 2
      ? int.parse(parts[1].padRight(decimals, '0'))
      : 0;
  final scaled = whole * scale + fraction;
  return scaled > 0 ? scaled : null;
}

/// [grams] en kg para leer: `1,2 kg`, `1.250 kg`. Sin ceros sobrantes.
String formatWeight(WeightGrams grams) {
  final whole = grams ~/ gramsPerKg;
  var fraction = (grams % gramsPerKg).toString().padLeft(3, '0');
  while (fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  final digits = _thousands(whole);
  return fraction.isEmpty ? '$digits kg' : '$digits,$fraction kg';
}

/// [grams] como se escribe en el campo del peso: `1,2`, `1000`.
String weightFieldText(WeightGrams grams) =>
    formatWeight(grams).replaceAll(' kg', '').replaceAll('.', '');

String _thousands(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// El problema del peso de una linea con [unit], o `null` si sirve: el
/// escrito tiene que ser un numero valido y, si la unidad no es de medida,
/// tiene que haber unitario o total.
String? dispatchWeightError({
  required String unit,
  required String unitWeight,
  required String totalWeight,
}) {
  for (final text in [unitWeight, totalWeight]) {
    if (text.trim().isNotEmpty && parseWeight(text) == null) {
      return 'Escribe un peso mayor que cero, con hasta 3 decimales.';
    }
  }
  if (dispatchWeightRequired(unit) &&
      unitWeight.trim().isEmpty &&
      totalWeight.trim().isEmpty) {
    return 'Con esta unidad, indica el peso unitario o el total (kg).';
  }
  return null;
}

/// Como va el precio de un despacho segun su motivo (Providencia 0071,
/// art. 21, decisiones U3 y U17).
enum DispatchPriceMode {
  /// Venta sin factura: precio en todas las lineas, sin opcion.
  required,

  /// Traslado entre almacenes: sin precios.
  none,

  /// Los demas motivos: todas las lineas o ninguna, a eleccion.
  optional,

  /// Con factura: el core copia el de la factura; no se escribe.
  fromInvoice,
}

/// El modo de precio de un despacho con [reason], con o sin factura.
DispatchPriceMode dispatchPriceMode(
  DispatchReason? reason, {
  required bool withInvoice,
}) {
  if (withInvoice) return DispatchPriceMode.fromInvoice;
  return switch (reason) {
    DispatchReason.sale => DispatchPriceMode.required,
    DispatchReason.warehouseTransfer => DispatchPriceMode.none,
    _ => DispatchPriceMode.optional,
  };
}

/// El problema del precio escrito [text] de una linea, o `null` si sirve.
String? dispatchPriceError(String text) {
  if (text.trim().isEmpty) {
    return 'Indica el precio o desactiva «Incluir precios».';
  }
  return parseDispatchPrice(text) == null
      ? 'Escribe un precio mayor que cero, con hasta 2 decimales.'
      : null;
}

/// Saltos de linea y caracteres de control: el core los rechaza en todos los
/// textos (`DESPACHO_TEXTO_INVALIDO`) porque cambiarian el texto firmado.
final RegExp dispatchControlChars = RegExp(r'[\x00-\x1F\x7F]');

final RegExp _quantityPattern = RegExp(r'^\d{1,12}([.,]\d{1,6})?$');

/// Lee una cantidad escrita (`2,5`, `2.5`, `10`) como millonesimas. `null`
/// si no es un numero positivo con hasta 12 enteros y 6 decimales.
QuantityMicros? parseQuantity(String text) {
  final value = text.trim();
  if (!_quantityPattern.hasMatch(value)) return null;
  final parts = value.replaceAll(',', '.').split('.');
  final whole = int.parse(parts[0]);
  final fraction = parts.length == 2 ? int.parse(parts[1].padRight(6, '0')) : 0;
  final micros = whole * quantityScale + fraction;
  return micros > 0 ? micros : null;
}

/// Una cantidad del JSON del core (`2.50`, `10`) como millonesimas,
/// redondeada a seis decimales.
QuantityMicros quantityFromJson(num value) => (value * quantityScale).round();

/// La cantidad en millonesimas como texto de campo, sin separador de miles
/// (`2500000` es `2,5`): la que se lee de vuelta con `itemQuantityOf`.
String quantityTextOfMicros(QuantityMicros micros) {
  final whole = micros ~/ quantityScale;
  final fraction = (micros % quantityScale)
      .toString()
      .padLeft(6, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole,$fraction';
}

/// [micros] para leer: `2,5`, `10`, `1.250,75`. Sin ceros sobrantes.
String formatDispatchQuantity(QuantityMicros micros) {
  final whole = micros.abs() ~/ quantityScale;
  var fraction = (micros.abs() % quantityScale).toString().padLeft(6, '0');
  while (fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  final digits = whole.toString();
  final buffer = StringBuffer(micros < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return fraction.isEmpty ? '$buffer' : '$buffer,$fraction';
}

/// El problema de la cantidad escrita [text] de una linea, o `null` si
/// sirve. Con [pending] (la orden de una factura) no puede pasar de lo que
/// falta por entregar.
String? dispatchQuantityError(String text, {QuantityMicros? pending}) {
  if (text.trim().isEmpty) return 'Escribe la cantidad.';
  final value = parseQuantity(text);
  if (value == null) {
    return 'Escribe una cantidad mayor que cero, con hasta 6 decimales.';
  }
  if (pending != null && value > pending) {
    return 'Quedan ${formatDispatchQuantity(pending)} por entregar.';
  }
  return null;
}

/// El problema de un texto obligatorio, o `null` si sirve.
String? requiredTextError(String text, String message) =>
    text.trim().isEmpty ? message : null;

/// [text] recortado, o `null` si queda vacio: lo que no se escribio no
/// viaja.
String? optionalText(String text) {
  final value = text.trim();
  return value.isEmpty ? null : value;
}

/// La fecha de hoy en Caracas como `AAAA-MM-DD`, la que el core toma por
/// defecto y el minimo de la fecha del traslado.
String caracasTodayIso(DateTime now) => isoDate(caracasDate(now));

/// [date] (sus campos de año, mes y dia) como `AAAA-MM-DD`.
String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// `AAAA-MM-DD` como `dd/MM/yyyy`; si no tiene esa forma, tal cual.
String formatIsoDate(String iso) {
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// Los motivos que se ofrecen (flujo unico, iguales en orden y guia): con
/// factura solo la venta; sin factura, todos.
List<DispatchReason> dispatchReasonsFor({required bool withInvoice}) =>
    withInvoice ? const [DispatchReason.sale] : DispatchReason.values;

/// Si el destinatario se escribe: sin factura, salvo en el traslado entre
/// almacenes (el core pone al propio emisor). Con factura es el de ella.
bool dispatchAsksRecipient(
  DispatchReason? reason, {
  required bool withInvoice,
}) => !withInvoice && reason != DispatchReason.warehouseTransfer;

/// El titulo del despacho: `Guía de despacho Nº 000001`.
String dispatchTitle(Dispatch d) => '${d.type.label} Nº ${d.number}';

/// Si se puede facturar desde el documento («Facturar esta orden/guía»):
/// vigente y venta pendiente de facturar, orden o guia. La consignacion
/// nace `NO_APLICA` y no se factura desde aqui (U19).
bool canInvoiceDispatch(Dispatch d) =>
    !d.isVoided && d.billing == DispatchBilling.pending;

/// «Facturar esta orden» o «Facturar esta guía».
String invoiceDispatchLabel(DispatchType type) => switch (type) {
  DispatchType.deliveryOrder => 'Facturar esta orden',
  DispatchType.dispatchGuide => 'Facturar esta guía',
};

/// Si se puede marcar entregado: vigente y sin entregar, en cualquier
/// facturacion y tipo (antes o despues de facturar, U14).
bool canMarkDelivered(Dispatch d) => !d.isVoided && !d.isDelivered;

/// Si el core permitiria anularlo (pieza 6 y U23): vigente, sin entregar y,
/// si es una venta facturada despues por una factura que lo cito, no se
/// anula (primero se anula la factura con una nota de credito). El que
/// nacio de una factura si se anula mientras no este entregado.
bool canVoidDispatch(Dispatch d) =>
    !d.isVoided &&
    !d.isDelivered &&
    (d.billing != DispatchBilling.invoiced || d.bornFromInvoice);

/// Largo maximo del motivo de anulacion.
const int dispatchVoidReasonMax = 250;

/// Lo que dice el dialogo de «Marcar entregada» (U22).
const String markDeliveredWarning =
    'Una vez entregada no se puede anular; solo se cierra al facturarla.';

/// Cuanto dura «Deshacer» tras marcar entregada; recien al vencer se llama
/// al core (U22).
const Duration markDeliveredUndoWindow = Duration(seconds: 15);

/// Si el despacho [g] salio en un mes ya cerrado: su mes de emision en Caracas
/// (UTC-4, sin horario de verano) es anterior al mes de [now]. La factura
/// debe emitirse en el mismo periodo de imposicion en que salio la
/// mercancia (Providencia 0071, art. 20; 00093, art. 14 desde abril de
/// 2027), asi que facturarla ahora pide confirmacion. El aviso no cita el
/// articulo (14/12).
bool guideFromClosedPeriod(Dispatch g, DateTime now) {
  final issued = caracasDate(g.issuedAt);
  final today = caracasDate(now);
  return issued.year * 12 + issued.month < today.year * 12 + today.month;
}

/// El mes de emision del despacho [g] en Caracas, para una frase:
/// `noviembre de 2026`.
String guideIssueMonthLabel(Dispatch g) {
  final issued = caracasDate(g.issuedAt);
  final period =
      '${issued.year.toString().padLeft(4, '0')}'
      '${issued.month.toString().padLeft(2, '0')}';
  return '${periodMonthName(period)} de ${issued.year}';
}

/// Un item de la factura que sale de una linea del despacho: la
/// descripcion, la cantidad escrita y el precio del documento (centimos,
/// `null` si no lleva).
typedef GuideInvoiceItem = ({
  String description,
  String quantity,
  int? priceCents,
});

/// Los items de la factura del despacho [g] («Facturar esta orden/guía»):
/// uno por linea, en orden (el core exige que coincidan 1:1 en descripcion
/// y cantidad, U13), con el precio del documento precargado (U5). Una
/// cantidad con decimales se escribe tal cual (`2,5`): la factura de la app
/// las admite desde el 18/12.
List<GuideInvoiceItem> guideInvoiceItems(Dispatch g) => [
  for (final line in g.lines)
    (
      description: line.description.trim(),
      quantity: line.quantity % quantityScale == 0
          ? '${line.quantity ~/ quantityScale}'
          : quantityTextOfMicros(line.quantity),
      priceCents: line.unitPriceCents,
    ),
];

/// El RIF del cliente de la factura del despacho [g]: su destinatario, sin
/// guiones. `null` si es el propio emisor (no se factura a si mismo) o si
/// no tiene la forma de un RIF o una cedula (`V`, `E`, `J`, `P`, `G`, `C` y
/// digitos): entonces el cliente se busca a mano.
String? guideInvoiceClientTaxId(Dispatch g) {
  final rif = normalizeTaxId(g.recipient.taxId);
  if (!RegExp(r'^[VEJPGC]\d+$').hasMatch(rif)) return null;
  if (isOwnDocumentIssuer(rif, g.issuer.taxId)) return null;
  return rif;
}

/// Los despachos de [dispatches] que una factura nueva puede citar: los
/// vigentes pendientes de facturar, orden o guia. Filtra aunque el listado
/// ya venga con `?facturacion=PENDIENTE` (un core anterior lo ignora).
List<Dispatch> pickInvoiceableDispatches(List<Dispatch> dispatches) => [
  for (final d in dispatches)
    if (canInvoiceDispatch(d)) d,
];

/// El rotulo de la referencia que lleva la factura segun el tipo del
/// despacho citado (U21): `Ref. Orden de entrega` o `Ref. Guía de
/// despacho`. Sin tipo (core anterior) es una guia: era lo unico citable.
String citedDispatchLabel(DispatchDocumentRef ref) =>
    'Ref. ${(ref.dispatchType ?? DispatchType.dispatchGuide).label}';

/// El despacho citado como texto corto: `Nº 000001 · control 00-00000002 ·
/// 11/12/2026`.
String citedGuideText(DispatchDocumentRef guide) => [
  'Nº ${guide.number}',
  if (guide.controlNumber case final control?) 'control $control',
  formatShortDate(guide.issuedAt),
].join(' · ');

/// Ayuda del motivo «Otro» (14/12): regalar mercancia (muestras gratuitas)
/// es un retiro gravado con IVA (Ley del IVA, art. 4.3) y no se ampara con
/// este documento; llevarla a una feria y traerla de vuelta si.
const otherReasonHint =
    'Si regalas la mercancía (muestras gratuitas), no uses este documento: '
    'es un retiro con IVA. Llevarla a una feria y traerla de vuelta sí se '
    'ampara aquí.';

/// La leyenda del documento de origen (como la nota dice que factura
/// afecta), con el texto del prototipo de Vercel: el que nacio de una
/// factura dice que factura entrega; el que se facturo despues, en que
/// factura; el pendiente, que la factura lo citara. Igual en orden y guia.
/// [pdf] cambia el texto del pendiente, que en el PDF se lee fuera de la
/// app.
String dispatchInvoiceLegend(Dispatch d, {bool pdf = false}) {
  if (d.invoice case final invoice?) {
    final date = formatShortDate(invoice.issuedAt);
    return d.bornFromInvoice
        ? 'Entrega de la factura Nº ${invoice.number} · control '
              '${invoice.controlNumber ?? '—'} · $date'
        : 'Facturada en la factura Nº ${invoice.number} · control '
              '${invoice.controlNumber ?? '—'} · $date';
  }
  if (d.billing != DispatchBilling.pending) {
    return 'No aplica (traslado sin venta)';
  }
  if (d.isVoided) return 'No aplica (documento anulado)';
  return pdf
      ? 'Pendiente de facturar (la factura indicará el número y la fecha '
            'de este documento)'
      : 'Pendiente: la factura debe indicar el número y la fecha de este '
            'documento';
}

/// La guia de despacho vigente de una factura, o `null` si no tiene.
///
/// Por ahora una factura lleva una sola guia (18/12, por validar con
/// Tributos): mientras esta siga vigente no se emite otra; una anulada no
/// cuenta. Las ordenes de entrega no entran en la cuenta.
Dispatch? activeGuideOf(InvoiceDeliveries deliveries) {
  for (final d in deliveries.orders) {
    if (d.type == DispatchType.dispatchGuide && !d.isVoided) return d;
  }
  return null;
}

/// La entrega para leer: `Entregada el 12/12/2026` o `Sin entregar`.
String dispatchDeliveryText(Dispatch d) => switch (d.deliveredAt) {
  final at? => 'Entregada el ${formatShortDate(at)}',
  null when d.isDelivered => 'Entregada',
  null => 'Sin entregar',
};

/// El estado con sus tres datos (flujo unico): vigencia, facturacion y
/// entrega, como `(rotulo, valor)`. El anulado dice cuando y por que, y ya
/// no se factura ni se entrega (el core deja `facturacion` como estaba,
/// pero ninguna factura lo puede citar).
/// [assumeDelivered] es la entrega que espera «Deshacer».
List<(String, String)> dispatchStateFacts(
  Dispatch d, {
  bool assumeDelivered = false,
}) => [
  ('Vigencia', d.validity.label),
  if (d.isVoided) ...[
    if (d.voidedAt case final at?) ('Anulada el', formatShortDate(at)),
    if (d.voidReason case final reason? when reason.isNotEmpty)
      ('Motivo de la anulación', reason),
  ],
  (
    'Facturación',
    d.isVoided && d.billing == DispatchBilling.pending
        ? 'No se factura'
        : d.billing.label,
  ),
  (
    'Entrega',
    assumeDelivered && !d.isDelivered
        ? 'Entregada'
        : d.isVoided && !d.isDelivered
        ? 'No se entrega'
        : dispatchDeliveryText(d),
  ),
];

/// El texto corto del estado para la etiqueta: el anulado gana; si no, la
/// entrega y despues la facturacion.
String dispatchStateLabel(Dispatch d) {
  if (d.isVoided) return 'Anulada';
  if (d.isDelivered) return 'Entregada';
  return switch (d.billing) {
    DispatchBilling.pending => 'Pendiente de facturar',
    DispatchBilling.invoiced => 'Facturada',
    DispatchBilling.notApplicable => 'Emitida',
  };
}

/// Los totales del documento como `(rotulo, valor)`: el total referencial
/// (sin IVA) si lleva precios y el peso total si alguna linea trae peso.
List<(String, String)> dispatchTotalsFacts(Dispatch d) => [
  if (d.referenceTotalCents case final total?)
    ('Total referencial (sin IVA)', formatCents(total)),
  if (d.totalWeightGrams case final weight?)
    ('Peso total', formatWeight(weight)),
];

/// El detalle de una linea emitida para leer: `10 UND · Bs. 25,50 c/u ·
/// subtotal Bs. 255,00 · 12 kg`, sin lo que no trae.
String dispatchLineDetail(DispatchLine line) => [
  '${formatDispatchQuantity(line.quantity)} ${line.unit}'.trim(),
  if (line.unitPriceCents case final price?) '${formatCents(price)} c/u',
  if (line.subtotalCents case final subtotal?)
    'subtotal ${formatCents(subtotal)}',
  if (line.weightGrams case final weight?) formatWeight(weight),
  if (line.invoiceLine case final n?) 'línea $n de la factura',
].join(' · ');

/// Los datos del despacho para el detalle y el PDF, como `(rotulo, valor)`.
/// Sin IVA. [pdf] elige el texto de la leyenda de la factura.
List<(String, String)> dispatchFacts(Dispatch d, {bool pdf = false}) => [
  ('Fecha de emisión', formatShortDate(d.issuedAt)),
  if (d.transferDate case final date?)
    ('Fecha del traslado', formatIsoDate(date)),
  // Un despacho sin motivo (los de antes) no muestra el rotulo vacio.
  if (d.reasonText.isNotEmpty) ('Motivo', d.reasonText),
  if (d.reasonDescription case final text? when text.isNotEmpty)
    ('Descripción del motivo', text),
  ('Factura', dispatchInvoiceLegend(d, pdf: pdf)),
  ('Destinatario', d.recipient.name),
  ('RIF del destinatario', d.recipient.taxId),
  ('Dirección de destino', d.destination),
];

/// Lo que dice una solicitud de despacho antes de firmarla (la del QR de la
/// web), como `(rotulo, valor)`. [invoiceNumber] es el numero de la factura
/// de la orden, si se conoce.
List<(String, String)> dispatchRequestFacts(
  DispatchRequest r, {
  String? invoiceNumber,
}) => [
  ('Documento', dispatchRequestTitle(r)),
  if (r.invoiceId != null) ('Factura', 'Nº ${invoiceNumber ?? '—'}'),
  if (r.recipient case final recipient?) ...[
    ('Destinatario', recipient.name),
    ('RIF del destinatario', recipient.taxId),
  ],
  if (r.reason case final reason?) ('Motivo', reason.label),
  if (r.reasonDescription case final text?) ('Descripción del motivo', text),
  ('Dirección de destino', r.destination),
  (
    'Fecha del traslado',
    r.transferDate == null
        ? 'La de la emisión'
        : formatIsoDate(r.transferDate!),
  ),
  ...dispatchRequestTotalsFacts(r),
];

/// Los totales de una solicitud: el total referencial si lleva precios
/// (con factura los pone el core) y el peso total si alguna linea trae.
List<(String, String)> dispatchRequestTotalsFacts(DispatchRequest r) {
  final subtotals = [for (final l in r.lines) l.subtotalCents];
  final weights = [for (final l in r.lines) ?l.weightGrams];
  return [
    if (r.withPrices == true &&
        r.invoiceId == null &&
        !subtotals.contains(null))
      (
        'Total referencial (sin IVA)',
        formatCents(subtotals.fold(0, (sum, s) => sum + s!)),
      ),
    if (weights.isNotEmpty)
      ('Peso total', formatWeight(weights.fold(0, (sum, w) => sum + w))),
  ];
}

/// El titulo de una solicitud: `Traslado interno` para la orden sin
/// factura que es un traslado entre almacenes (o sin motivo, como la
/// mandaba la web antes); si no, el tipo.
String dispatchRequestTitle(DispatchRequest r) =>
    r.type == DispatchType.deliveryOrder &&
        r.invoiceId == null &&
        (r.reason == null || r.reason == DispatchReason.warehouseTransfer)
    ? 'Traslado interno'
    : r.type.label;

/// Una linea de la solicitud para leer: `4 UND · Silla · Bs. 25,50 c/u ·
/// 1,2 kg`. Con factura, la descripcion sale de [invoiceDescription] si la
/// linea no trae la suya.
String dispatchRequestLineText(
  DispatchRequestLine line, {
  String? invoiceDescription,
}) {
  final description = line.description ?? invoiceDescription;
  return [
    '${formatDispatchQuantity(line.quantity)} ${line.unit ?? ''}'.trim(),
    ?description,
    if (line.unitPriceCents case final price?) '${formatCents(price)} c/u',
    if (line.weightGrams case final weight?) formatWeight(weight),
    if (line.invoiceLine case final n?) 'línea $n de la factura',
  ].join(' · ');
}

/// El vehiculo y el conductor de un despacho en tres lineas cada uno (pedido
/// del 18/12), con uno o dos datos por linea como `(rotulo, valor)`:
///
/// - Vehiculo: el vehiculo; marca y modelo; placa y numero de transporte.
/// - Conductor: el nombre; identificacion y tipo de licencia; numero de
///   contacto.
///
/// Un dato opcional que no se dio no sale, y una linea sin datos tampoco: un
/// despacho de antes (solo placa, vehiculo y conductor) se lee igual de
/// ordenado.
typedef DispatchTransportLines = ({
  List<List<(String, String)>> vehicle,
  List<List<(String, String)>> driver,
});

const Map<String, String> _licenseGrades = {
  '2DA': '2.º grado',
  '3RA': '3.er grado',
  '4TA': '4.º grado',
  '5TA': '5.º grado',
};

/// La licencia como se lee: `2DA · 2.º grado`. Un valor que la app no conoce
/// (otro texto que mande el core) se muestra tal cual.
String dispatchLicenseText(String license) {
  final grade = _licenseGrades[license.trim().toUpperCase()];
  return grade == null ? license : '${license.trim().toUpperCase()} · $grade';
}

/// Arma [DispatchTransportLines] con el transporte [t].
DispatchTransportLines dispatchTransportLines(DispatchTransport t) {
  String? value(String? text) =>
      text == null || text.trim().isEmpty ? null : text.trim();
  List<List<(String, String)>> lines(List<List<(String, String?)>> rows) => [
    for (final row in rows)
      [
        for (final (label, text) in row)
          if (value(text) case final v?) (label, v),
      ],
  ].where((row) => row.isNotEmpty).toList();
  return (
    vehicle: lines([
      [('Tipo de vehículo', t.vehicleType?.label), ('Vehículo', t.vehicle)],
      [('Marca', t.vehicleBrand), ('Modelo', t.vehicleModel)],
      [('Placa', t.plate), ('Nº de transporte', t.transportNumber)],
    ]),
    driver: lines([
      [('Nombre', t.driverName)],
      [('Identificación', t.driverId), ('Tipo de licencia', _licenseOf(t))],
      [('Nro. de contacto', t.driverContact)],
    ]),
  );
}

String? _licenseOf(DispatchTransport t) {
  final license = t.vehicleType?.license ?? t.driverLicense;
  return license == null || license.trim().isEmpty
      ? null
      : dispatchLicenseText(license);
}

/// El transporte como `(rotulo, valor)`, uno por dato, para las pantallas que
/// los listan: el vehiculo y luego el conductor, con los rotulos de
/// [dispatchTransportLines].
List<(String, String)> dispatchTransportFacts(DispatchTransport t) {
  final lines = dispatchTransportLines(t);
  return [
    for (final row in lines.vehicle) ...row,
    for (final row in lines.driver) ...row,
  ];
}

/// El nombre del PDF del despacho: `guia-despacho-000001.pdf`.
String dispatchPdfFileName(Dispatch d) => '${_fileStem(d)}.pdf';

/// El nombre del XML firmado del despacho.
String dispatchXmlFileName(Dispatch d) => '${_fileStem(d)}.xml';

String _fileStem(Dispatch d) => switch (d.type) {
  DispatchType.deliveryOrder => 'orden-entrega-${d.number}',
  DispatchType.dispatchGuide => 'guia-despacho-${d.number}',
};

/// Lo que se muestra si `ENTREGA_EXCEDE_PENDIENTE` llega sin `detail`.
const String _exceedsFallback =
    'Una línea pasa de lo que falta por entregar de la factura.';

/// Los textos de la app para los `codigo` de los despachos (§14.4 de la guia
/// del front). Los de la clave de firma (`PIN_*`, `FIRMA_DISPOSITIVO_*`) y
/// `SOLICITUD_INVALIDA` conservan el `detail` del core.
const Map<String, String> dispatchCodeMessages = {
  'NO_ENCONTRADO':
      'No encontramos ese despacho, factura o guía entre los de tu cuenta.',
  'TIPO_DESPACHO_REQUERIDO':
      'Elige si es una orden de entrega o una guía de despacho.',
  'MOTIVO_DESPACHO_REQUERIDO': 'Elige el motivo del traslado.',
  'MOTIVO_DESPACHO_INVALIDO':
      'Ese motivo no aplica a este documento. Elige otro.',
  'MOTIVO_DESCRIPCION_REQUERIDA':
      'Con el motivo «Otro», describe el motivo del traslado.',
  'REFERENCIA_NO_ES_FACTURA':
      'El despacho solo se emite sobre una factura emitida por ti.',
  'FACTURA_ANULADA':
      'Esa factura está anulada con una nota de crédito: ya no ampara '
      'despachos.',
  'EMISOR_REQUERIDO':
      'Faltan tus datos de emisor. Vuelve a abrir el despacho e inténtalo de '
      'nuevo.',
  'DOMICILIO_EMISOR_REQUERIDO':
      'Falta tu domicilio fiscal: es obligatorio en un despacho sin factura. '
      'Actualízalo en tu perfil del SENIAT.',
  'DESTINATARIO_REQUERIDO': 'Escribe el RIF y el nombre del destinatario.',
  'DIRECCION_DESTINO_REQUERIDA': 'Escribe la dirección de destino.',
  'TRANSPORTE_REQUERIDO':
      'Escribe la placa, la cédula y el nombre del conductor.',
  'FECHA_TRASLADO_INVALIDA':
      'La fecha del traslado no puede ser anterior a hoy.',
  'SIN_LINEAS': 'Agrega al menos una línea con lo que se traslada.',
  'CANTIDAD_INVALIDA':
      'Cada cantidad tiene que ser mayor que cero, con hasta 6 decimales.',
  'UNIDAD_REQUERIDA':
      'Escribe la unidad de cada línea (por ejemplo, UND o KG).',
  'UNIDAD_INVALIDA': 'Elige la unidad de cada línea de la lista.',
  'PRECIO_REQUERIDO':
      'En una venta, cada línea lleva su precio. Activa «Incluir precios» y '
      'escríbelo.',
  'PRECIO_NO_APLICA': 'El traslado entre almacenes no lleva precios.',
  'PRECIO_INCOMPLETO':
      'El precio va en todas las líneas o en ninguna. Complétalo o desactiva '
      '«Incluir precios».',
  'PRECIO_INVALIDO':
      'Cada precio tiene que ser mayor que cero, con hasta 2 decimales.',
  'PESO_REQUERIDO':
      'Las líneas en UND, CAJA, BULTO, PAQ, DOC o PAR llevan peso: indica el '
      'unitario o el total.',
  'PESO_INVALIDO':
      'Cada peso tiene que ser mayor que cero, con hasta 3 decimales.',
  'DESCRIPCION_REQUERIDA': 'Escribe la descripción de cada línea.',
  'DESPACHO_TEXTO_INVALIDO':
      'Los textos no pueden llevar saltos de línea ni caracteres especiales.',
  'LINEA_FACTURA_REQUERIDA':
      'Cada línea del despacho tiene que ser una línea de la factura.',
  'LINEA_FACTURA_INEXISTENTE':
      'Una línea ya no existe en la factura. Vuelve a abrir el despacho.',
  'LINEA_FACTURA_REPETIDA':
      'Una línea de la factura aparece dos veces en el despacho.',
  'LINEA_FACTURA_NO_APLICA':
      'Sin factura, las líneas no se atan a una línea de factura.',
  'GUIA_YA_FACTURADA': 'Este despacho ya tiene otra factura registrada.',
  'DESPACHO_YA_ENTREGADO': 'Este despacho ya está entregado.',
  'FACTURA_NO_CITA_GUIA': 'Esa factura no cita este despacho.',
  'DESPACHO_MODIFICADO':
      'El despacho cambió mientras tanto. Lo volvimos a cargar: revísalo e '
      'inténtalo de nuevo.',
  'DESPACHO_NO_FACTURABLE':
      'Este despacho no se puede facturar: está anulado o no es una venta.',
  'DESPACHO_YA_FACTURADO': 'Otra factura ya cita este despacho.',
  'DESPACHO_ANULADO': 'Este despacho está anulado.',
  'DESPACHO_ENTREGADO':
      'Ya está entregado y no se puede anular. Si la mercancía regresa, '
      'emite otro despacho de devolución.',
  'DESPACHO_FACTURADO':
      'Ya se facturó y su factura sigue vigente. Para anularlo, anula '
      'primero la factura con una nota de crédito.',
  'MOTIVO_ANULACION_REQUERIDO': 'Escribe el motivo de la anulación.',
  'CERTIFICADO_REQUERIDO':
      'Necesitas tu certificado de facturación activo para emitir despachos.',
  'IDEMPOTENCY_KEY_REQUERIDA':
      'No pudimos preparar la firma del despacho. Inténtalo de nuevo.',
};

/// El texto para mostrar de un fallo de despacho con [code] y el `detail`
/// del core [detail]. `ENTREGA_EXCEDE_PENDIENTE` (trae «pendiente X de Y»)
/// y `FACTURA_NO_COINCIDE_DESPACHO` (dice que linea y que difiere) muestran
/// el `detail`; los demas codigos conocidos, el de la app.
String dispatchErrorText(String? code, String detail) {
  if (code == 'ENTREGA_EXCEDE_PENDIENTE') {
    return detail.isEmpty ? _exceedsFallback : detail;
  }
  if (code == 'FACTURA_NO_COINCIDE_DESPACHO') {
    return detail.isEmpty ? _mismatchFallback : detail;
  }
  return dispatchCodeMessages[code] ?? detail;
}

/// Lo que se muestra si `FACTURA_NO_COINCIDE_DESPACHO` llega sin `detail`.
const String _mismatchFallback =
    'La factura tiene que copiar cada línea del despacho: la misma '
    'descripción y la misma cantidad.';
