/// Lo que firma el telefono para autorizar una orden de entrega o una guia
/// de despacho (`IntencionDespacho` del core-facturador, version 2 del flujo
/// unico, guia movil §3.11).
///
/// El despacho no existe antes de firmarse, asi que el telefono firma este
/// texto (SHA256withECDSA sobre sus bytes UTF-8) y el core lo arma igual
/// desde la solicitud para verificarlo. Lleva la `Idempotency-Key`: una
/// firma capturada no sirve para otro despacho.
///
/// ```text
/// v2
/// <ORDEN_ENTREGA | GUIA_DESPACHO>
/// factura=<facturaId o vacio>
/// motivo=<motivo o vacio>
/// motivoDescripcion=<texto o vacio>
/// destinatarioRif=<RIF o vacio>
/// destinatarioNombre=<texto o vacio>
/// destino=<direccionDestino>
/// fechaTraslado=<AAAA-MM-DD o vacio>
/// placa=<placa o vacio>
/// vehiculo=<vehiculo o vacio>
/// conductorCedula=<cedula o vacio>
/// conductorNombre=<nombre o vacio>
/// conPrecios=<true | false>
/// item=<lineaFactura>|<cantidad>|<largo>:<unidad>|<largo>:<desc>|
///      <precioUnitario>|<pesoUnitarioKg>|<pesoTotalKg>
/// llave=<Idempotency-Key>
/// ```
///
/// (cada `item=` va en una sola linea). Cada valor va tal cual viaja en el
/// cuerpo (sin recortar); lo que no viaja va vacio. Lo que el core completa
/// solo (motivo, destinatario, fecha de hoy) no entra. Los numeros van sin
/// ceros sobrantes ni exponente y el largo es el de `String.length`
/// (unidades UTF-16, igual que Java). Sin salto de linea al final. El
/// emisor no entra. La app firma siempre la v2: el core la acepta con o sin
/// precio y peso (la v1 solo sin ellos).
library;

import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';

/// [micros] como decimal sin ceros sobrantes ni exponente: `2500000` es
/// `2.5`, `10000000` es `10`, `1` es `0.000001`. Es como el core escribe la
/// cantidad (`BigDecimal.stripTrailingZeros().toPlainString()`).
String quantityAsDecimal(QuantityMicros micros) => scaledDecimal(micros, 6);

/// Centimos como decimal del contrato: `2550` es `25.5`, `10000` es `100`.
String centsAsDecimal(int cents) => scaledDecimal(cents, 2);

/// Gramos como kilogramos del contrato: `1200` es `1.2`, `12000` es `12`.
String gramsAsDecimal(WeightGrams grams) => scaledDecimal(grams, 3);

/// [value] con [decimals] decimales implicitos (`value / 10^decimals`)
/// escrito sin ceros sobrantes ni exponente.
String scaledDecimal(int value, int decimals) {
  var scale = 1;
  for (var i = 0; i < decimals; i++) {
    scale *= 10;
  }
  final sign = value < 0 ? '-' : '';
  final abs = value.abs();
  final whole = abs ~/ scale;
  final fraction = abs % scale;
  if (fraction == 0) return '$sign$whole';
  var digits = fraction.toString().padLeft(decimals, '0');
  while (digits.endsWith('0')) {
    digits = digits.substring(0, digits.length - 1);
  }
  return '$sign$whole.$digits';
}

/// El texto (v2) que firma el telefono para emitir [request] con la llave
/// de idempotencia [idempotencyKey].
String dispatchSigningIntent(DispatchRequest request, String idempotencyKey) {
  final recipient = request.recipient;
  final transport = request.transport;
  final lines = <String>[
    'v2',
    request.type.code,
    'factura=${request.invoiceId ?? ''}',
    'motivo=${request.reason?.code ?? ''}',
    'motivoDescripcion=${request.reasonDescription ?? ''}',
    'destinatarioRif=${recipient?.taxId ?? ''}',
    'destinatarioNombre=${recipient?.name ?? ''}',
    'destino=${request.destination}',
    'fechaTraslado=${request.transferDate ?? ''}',
    'placa=${transport.plate}',
    'vehiculo=${transport.vehicle ?? ''}',
    'conductorCedula=${transport.driverId}',
    'conductorNombre=${transport.driverName}',
    'conPrecios=${request.withPrices ?? false}',
    for (final line in request.lines) _itemLine(line),
    'llave=$idempotencyKey',
  ];
  return lines.join('\n');
}

String _itemLine(DispatchRequestLine line) =>
    'item=${line.invoiceLine ?? ''}|${quantityAsDecimal(line.quantity)}|'
    '${_withLength(line.unit)}|${_withLength(line.description)}|'
    '${_optional(line.unitPriceCents, centsAsDecimal)}|'
    '${_optional(line.unitWeightGrams, gramsAsDecimal)}|'
    '${_optional(line.totalWeightGrams, gramsAsDecimal)}';

String _optional(int? value, String Function(int) format) =>
    value == null ? '' : format(value);

String _withLength(String? value) {
  final text = value ?? '';
  return '${text.length}:$text';
}
