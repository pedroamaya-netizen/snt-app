/// El QR de una orden de entrega o guia de despacho que arma la web.
///
/// `seniat://app/despacho?d=<base64url sin relleno de un JSON UTF-8>`, con un
/// solo parametro `d` y no mas de [dispatchQrMaxUrlLength] caracteres.
/// Contrato v2 del 15/12 (flujo unico, el mismo vector
/// `dispatch-qr-vector.json` lo prueba la web); la v1 del 11/12 se sigue
/// leyendo:
///
/// ```text
/// {"v":2,"t":"OE"|"GD","f":"<uuid factura>","m":"<motivo>",
///  "md":"<descripcion del motivo>","dr":"<rif>","dn":"<nombre>",
///  "d":"<destino>","ft":"AAAA-MM-DD","p":"<placa>","vh":"<vehiculo>",
///  "cc":"<cedula>","cn":"<conductor>","cp":true|false,
///  "i":[[lineaFactura|null,"cantidad","unidad","descripcion"|null,
///        "precioUnitario"|null,"pesoUnitarioKg"|null,"pesoTotalKg"|null]],
///  "e":["<nombre emisor>","<domicilio emisor>"],"k":"<llave>"}
/// ```
///
/// `cp` es `conPrecios`: sin el no se declara (va `false` en la
/// intencion) y con `false` ninguna linea trae precio. La v1 es igual con
/// `"v":1`, sin `cp` y con lineas de cuatro campos. Orden y guia pueden
/// citar una factura.
///
/// Una clave va solo si el cuerpo lleva ese campo: lo que falta no viaja y va
/// vacio en la intencion. `cantidad` es texto canonico (sin ceros sobrantes
/// ni exponente) y en el cuerpo se manda como numero. `e` va solo sin
/// factura y no entra en la intencion. `k` es la `Idempotency-Key`.
///
/// La app arma con el JSON el cuerpo de `POST /api/invoicing/dispatches`,
/// firma `dispatchSigningIntent` (siempre la v2, tambien para un QR v1) con
/// la llave del telefono y lo manda con `k`: no puede firmar algo distinto
/// de lo que la web mostro.
library;

import 'dart:convert';

import 'package:seniat/core/router/routes.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/proforma_qr.dart';

/// Largo maximo del enlace completo: QR version 30, correccion M, modo byte.
/// El mismo tope que el de las notas.
const int dispatchQrMaxUrlLength = 1370;

/// El mensaje cuando el codigo no se entiende.
const String dispatchQrInvalidMessage =
    'Este código no es un despacho válido. Pide a quien lo generó que lo '
    'cree de nuevo.';

/// El mensaje cuando el codigo es de una version que esta app no conoce.
const String dispatchQrUpdateAppMessage =
    'Este código es de una versión más nueva. Actualiza la app para '
    'firmarlo.';

const String _scheme = 'seniat';
const String _host = 'app';
const int _version = 2;
final RegExp _payloadPattern = RegExp(r'^[A-Za-z0-9_-]+$');
final RegExp _keyPattern = RegExp(r'^[a-z0-9_-]{1,100}$');
final RegExp _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _canonicalQuantity = RegExp(
  r'^(0|[1-9]\d{0,11})(\.\d{0,5}[1-9])?$',
);
final RegExp _canonicalPrice = RegExp(r'^(0|[1-9]\d{0,12})(\.\d?[1-9])?$');
final RegExp _canonicalWeight = RegExp(
  r'^(0|[1-9]\d{0,11})(\.\d{0,2}[1-9])?$',
);
const Set<String> _knownKeys = {
  'v',
  't',
  'f',
  'm',
  'md',
  'dr',
  'dn',
  'd',
  'ft',
  'p',
  'vh',
  'cc',
  'cn',
  'cp',
  'i',
  'e',
  'k',
};

/// Lo que dice un QR de despacho ya validado en su forma.
class DispatchQrData {
  /// Crea los datos.
  const DispatchQrData({required this.request, required this.key});

  /// La solicitud tal cual la armo la web. El emisor (sin factura) lleva el
  /// RIF vacio: no viaja en el cuerpo, lo pone el core desde el token.
  final DispatchRequest request;

  /// La `Idempotency-Key` que genero la web, en minusculas.
  final String key;
}

/// El resultado de leer el `d` de un QR de despacho.
sealed class DispatchQrParse {
  const DispatchQrParse();
}

/// El codigo es valido en su forma.
class DispatchQrOk extends DispatchQrParse {
  /// Crea el resultado.
  const DispatchQrOk(this.data);

  /// Lo que dice el codigo.
  final DispatchQrData data;
}

/// El codigo no se acepta: [message] es lo que se muestra.
class DispatchQrBad extends DispatchQrParse {
  /// Crea el rechazo.
  const DispatchQrBad(this.message);

  /// Texto para mostrar.
  final String message;
}

const DispatchQrBad _bad = DispatchQrBad(dispatchQrInvalidMessage);

/// Lee el parametro `d` de un QR de despacho. Estricto en la forma: claves
/// desconocidas, tipos equivocados, textos vacios o con saltos de linea y
/// lineas incoherentes con la factura se rechazan. Las reglas de negocio
/// (lo pendiente, el motivo de cada tipo) las valida el core.
DispatchQrParse parseDispatchQr(String? payload) {
  if (payload == null || payload.isEmpty) return _bad;
  const prefix =
      '$_scheme://$_host${Routes.signDispatch}?${Routes.signDispatchParam}=';
  if (payload.length > dispatchQrMaxUrlLength - prefix.length ||
      !_payloadPattern.hasMatch(payload) ||
      payload.length % 4 == 1) {
    return _bad;
  }
  final Object? json;
  try {
    final bytes = base64Url.decode(base64Url.normalize(payload));
    json = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return _bad;
  }
  if (json is! Map<String, dynamic>) return _bad;
  // La version va primero: una version nueva puede traer claves nuevas.
  final version = json['v'];
  if (version is! int || version < 1) return _bad;
  if (version > _version) {
    return const DispatchQrBad(dispatchQrUpdateAppMessage);
  }
  if (json.keys.any((k) => !_knownKeys.contains(k))) return _bad;
  if (version == 1 && json.containsKey('cp')) return _bad;
  try {
    return DispatchQrOk(_data(json, version: version));
  } on FormatException {
    return _bad;
  }
}

DispatchQrData _data(Map<String, dynamic> json, {required int version}) {
  final type = switch (json['t']) {
    'OE' => DispatchType.deliveryOrder,
    'GD' => DispatchType.dispatchGuide,
    _ => throw const FormatException('t'),
  };
  String? text(String name, int max) {
    if (!json.containsKey(name)) return null;
    return _text(json[name], max);
  }

  String required(String name, int max) =>
      text(name, max) ?? (throw FormatException(name));

  String? invoiceId;
  if (json.containsKey('f')) {
    final raw = json['f'];
    invoiceId = raw is String ? proformaIdFrom(raw) : null;
    if (invoiceId == null || invoiceId != raw) {
      throw const FormatException('f');
    }
  }
  // Desde el flujo unico la guia tambien nace de una factura, y sin
  // factura el destinatario puede faltar (traslado entre almacenes): esas
  // reglas las valida el core.

  DispatchReason? reason;
  if (json.containsKey('m')) {
    final code = json['m'];
    reason = code is String ? DispatchReason.fromCode(code) : null;
    if (reason == null) throw const FormatException('m');
  }

  final recipientTaxId = text('dr', dispatchShortCodeMax);
  final recipientName = text('dn', dispatchNameMax);
  if ((recipientTaxId == null) != (recipientName == null)) {
    throw const FormatException('dr');
  }

  // Sin `cp` no se declara (va `false` en la intencion) y no hay precios.
  final declaredPrices = switch (json['cp']) {
    null => null,
    final bool value => value,
    _ => throw const FormatException('cp'),
  };
  final withPrices = declaredPrices ?? false;

  final transferDate = text('ft', 10);
  if (transferDate != null && !_datePattern.hasMatch(transferDate)) {
    throw const FormatException('ft');
  }

  final key = json['k'];
  if (key is! String || !_keyPattern.hasMatch(key)) {
    throw const FormatException('k');
  }

  final hasIssuer = json.containsKey('e');
  if (hasIssuer == (invoiceId != null)) throw const FormatException('e');

  return DispatchQrData(
    key: key,
    request: DispatchRequest(
      type: type,
      invoiceId: invoiceId,
      issuer: hasIssuer ? _issuer(json['e']) : null,
      recipient: recipientTaxId == null
          ? null
          : DispatchParty(taxId: recipientTaxId, name: recipientName!),
      destination: required('d', dispatchLongTextMax),
      reason: reason,
      reasonDescription: text('md', dispatchLongTextMax),
      transferDate: transferDate,
      transport: DispatchTransport(
        plate: required('p', dispatchShortCodeMax),
        vehicle: text('vh', dispatchVehicleMax),
        driverId: required('cc', dispatchShortCodeMax),
        driverName: required('cn', dispatchNameMax),
      ),
      lines: _lines(
        json['i'],
        withInvoice: invoiceId != null,
        width: version == 1 ? 4 : 7,
        withPrices: withPrices,
      ),
      withPrices: declaredPrices,
    ),
  );
}

/// Un texto del contrato: no vacio, sin caracteres de control (un salto de
/// linea partiria la intencion) y hasta [max] unidades UTF-16.
String _text(Object? value, int max) {
  if (value is! String ||
      value.trim().isEmpty ||
      value.length > max ||
      dispatchControlChars.hasMatch(value)) {
    throw const FormatException('texto');
  }
  return value;
}

DispatchParty _issuer(Object? raw) {
  if (raw is! List || raw.length != 2) throw const FormatException('e');
  return DispatchParty(
    taxId: '',
    name: _text(raw[0], dispatchNameMax),
    address: _text(raw[1], dispatchLongTextMax),
  );
}

/// Las lineas de `i`, de [width] campos (4 en la v1, 7 en la v2). Con
/// factura cada una nombra su linea (una vez); sin factura no la nombra y
/// trae descripcion. Sin [withPrices] ninguna trae precio.
List<DispatchRequestLine> _lines(
  Object? raw, {
  required bool withInvoice,
  required int width,
  required bool withPrices,
}) {
  if (raw is! List || raw.isEmpty || raw.length > dispatchMaxLines) {
    throw const FormatException('i');
  }
  final seen = <int>{};
  return [
    for (final entry in raw)
      _line(
        entry,
        withInvoice: withInvoice,
        seen: seen,
        width: width,
        withPrices: withPrices,
      ),
  ];
}

/// Un numero opcional de la linea v2: texto canonico que cumple [pattern] y
/// se lee con [parse], o `null`.
int? _number(
  Object? raw,
  RegExp pattern,
  int? Function(String) parse,
) {
  if (raw == null) return null;
  if (raw is! String || !pattern.hasMatch(raw)) {
    throw const FormatException('i');
  }
  return parse(raw) ?? (throw const FormatException('i'));
}

DispatchRequestLine _line(
  Object? entry, {
  required bool withInvoice,
  required Set<int> seen,
  required int width,
  required bool withPrices,
}) {
  if (entry is! List || entry.length != width) {
    throw const FormatException('i');
  }
  final [invoiceLine, quantity, unit, description, ...extra] = entry;
  final price = extra.isEmpty
      ? null
      : _number(extra[0], _canonicalPrice, parseDispatchPrice);
  if (!withPrices && price != null) throw const FormatException('i');
  if (withInvoice
      ? invoiceLine is! int || invoiceLine < 1 || !seen.add(invoiceLine)
      : invoiceLine != null) {
    throw const FormatException('i');
  }
  if (quantity is! String || !_canonicalQuantity.hasMatch(quantity)) {
    throw const FormatException('i');
  }
  final micros = parseQuantity(quantity);
  if (micros == null) throw const FormatException('i');
  if (!withInvoice && description == null) throw const FormatException('i');
  return DispatchRequestLine(
    invoiceLine: invoiceLine as int?,
    quantity: micros,
    unit: _text(unit, dispatchUnitMax),
    description: description == null
        ? null
        : _text(description, dispatchDescriptionMax),
    unitPriceCents: price,
    unitWeightGrams: extra.isEmpty
        ? null
        : _number(extra[1], _canonicalWeight, parseWeight),
    totalWeightGrams: extra.isEmpty
        ? null
        : _number(extra[2], _canonicalWeight, parseWeight),
  );
}

/// Ubicacion de la app a la que lleva el QR de un despacho, o `null` si [raw]
/// no es ese codigo.
///
/// Solo mira la forma del enlace (esquema `seniat`, host `app`, ruta
/// `/despacho`, **un solo** parametro `d` con caracteres base64url y no mas
/// de [dispatchQrMaxUrlLength] caracteres). El contenido lo valida
/// [parseDispatchQr] en la pantalla, que explica el rechazo. Hermano de
/// `noteQrTarget`.
Uri? dispatchQrTarget(String raw) {
  final text = raw.trim();
  if (text.length > dispatchQrMaxUrlLength) return null;
  try {
    final uri = Uri.parse(text);
    if (uri.scheme != _scheme ||
        uri.host != _host ||
        uri.path != Routes.signDispatch) {
      return null;
    }
    final params = uri.queryParametersAll;
    if (params.length != 1) return null;
    if (params[Routes.signDispatchParam] case [final value]) {
      if (_payloadPattern.hasMatch(value)) {
        return Uri(
          path: Routes.signDispatch,
          queryParameters: {Routes.signDispatchParam: value},
        );
      }
    }
    return null;
  } on FormatException {
    return null;
  }
}
