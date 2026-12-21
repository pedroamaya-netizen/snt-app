/// El QR de una nota de credito o de debito que arma la web.
///
/// `seniat://app/nota?d=<base64url sin relleno de un JSON UTF-8>`, con un
/// solo parametro `d`. El JSON (version 3, 10/12; la 2 tambien es del
/// 10/12 y la 1 del 24/11):
///
/// ```text
/// {"v":3,"t":"NC"|"ND","f":"<uuid factura>","j":"<tipo de ajuste>",
///  "m":"<motivo>","k":"<llave>","i":[[linea,cantidad,centimos],...],
///  "c":<total con IVA en centimos>}
/// ```
///
/// `j` (el `tipoAjuste`: `DEVOLUCION`, `ANULACION` o `ERROR_PRECIO`) va solo
/// y siempre en la nota de credito; ahi `m` es el motivo libre (1 a 250
/// unidades UTF-16, sin saltos de linea). En la de debito no hay `j` y `m` es
/// uno de sus motivos fijos.
///
/// `cantidad` es entera (1 a 99999) y `centimos` es el precio de cada uno sin
/// IVA: facturadas 2 camisas, la nota puede devolver las 2 (QA, 10/12). La
/// version 1 traia `[linea,centimos]` (cantidad 1 por ese monto) y se sigue
/// leyendo igual.
///
/// La anulacion lleva `"a":1` en lugar de `"i"`: son todas las lineas de la
/// factura tal cual. El QR no trae descripcion ni alicuota: salen de la
/// factura, que es inmutable, y la app recalcula `c` antes de firmar, asi que
/// no puede firmar algo distinto de lo que la web mostro.
///
/// Las versiones 1 y 2 no traen `j`: en una nota de credito, `m` tiene que
/// ser la etiqueta de un `NoteAdjustmentType` (los motivos fijos de antes) y
/// de ahi sale el `tipoAjuste` que la app manda y firma.
library;

import 'dart:convert';

import 'package:seniat/core/router/routes.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/proforma_qr.dart';

/// Largo maximo del enlace completo: QR version 30, correccion M, modo byte
/// (medido en la web generando el QR real: v20 = 666, v25 = 997,
/// v30 = 1370). Hasta el 10/12 era 666; el motivo libre de la v3 lo subio.
/// El peor caso realista (credito con motivo de 250 con tildes y 10 lineas)
/// mide 842, version 23.
const int noteQrMaxUrlLength = 1370;

/// El motivo de la anulacion, tal cual lo trae el QR: la etiqueta de
/// `NoteAdjustmentType.annulment`.
const String noteAnnulmentReason = 'Anulación de la operación';

/// El mensaje cuando el codigo no se entiende.
const String noteQrInvalidMessage =
    'Este código no es una nota válida. Pide a quien lo generó que lo cree '
    'de nuevo.';

/// El mensaje cuando el codigo es de una version que esta app no conoce.
const String noteQrUpdateAppMessage =
    'Este código es de una versión más nueva. Actualiza la app para '
    'firmarlo.';

/// La cantidad mas alta de una linea de nota (cinco digitos, como el campo).
const int noteMaxQuantity = 99999;

const String _scheme = 'seniat';
const String _host = 'app';
const int _maxAmount = 1000000000000;
const int _maxTotal = 1000000000000000;
final RegExp _keyPattern = RegExp(r'^[A-Za-z0-9_-]{16,100}$');
final RegExp _payloadPattern = RegExp(r'^[A-Za-z0-9_-]+$');
const Set<String> _knownKeys = {'v', 't', 'f', 'j', 'm', 'k', 'i', 'a', 'c'};

/// Una linea de la factura, cuantas unidades ajusta la nota y el precio de
/// cada una (sin IVA, en centimos).
class NoteQrLine {
  /// Crea la linea. Sin [quantity] es 1 (version 1 del QR).
  const NoteQrLine({
    required this.line,
    required this.cents,
    this.quantity = 1,
  });

  /// Numero de la linea en la factura, desde 1.
  final int line;

  /// Cuantas unidades, de 1 a `noteMaxQuantity`.
  final int quantity;

  /// Precio de cada unidad en centimos.
  final int cents;
}

/// Lo que dice un QR de nota ya validado en su forma.
class NoteQrData {
  /// Crea los datos.
  const NoteQrData({
    required this.kind,
    required this.invoiceId,
    required this.reason,
    required this.key,
    required this.totalCents,
    this.adjustmentType,
    this.lines = const [],
    this.annulment = false,
  });

  /// Credito o debito.
  final NoteKind kind;

  /// Id de la factura, en minusculas.
  final String invoiceId;

  /// El motivo, exacto como lo acepta el core.
  final String reason;

  /// El tipo de ajuste de una nota de credito, deducido de [reason]. `null`
  /// en la de debito.
  final NoteAdjustmentType? adjustmentType;

  /// La `Idempotency-Key` que genero la web.
  final String key;

  /// El total con IVA que la web mostro, en centimos.
  final int totalCents;

  /// Las lineas y montos. Vacio en una anulacion.
  final List<NoteQrLine> lines;

  /// Si es la anulacion: todas las lineas de la factura tal cual.
  final bool annulment;
}

/// El resultado de leer el `d` de un QR de nota.
sealed class NoteQrParse {
  const NoteQrParse();
}

/// El codigo es valido en su forma.
class NoteQrOk extends NoteQrParse {
  /// Crea el resultado.
  const NoteQrOk(this.data);

  /// Lo que dice el codigo.
  final NoteQrData data;
}

/// El codigo no se acepta: [message] es lo que se muestra.
class NoteQrBad extends NoteQrParse {
  /// Crea el rechazo.
  const NoteQrBad(this.message);

  /// Texto para mostrar.
  final String message;
}

const NoteQrBad _bad = NoteQrBad(noteQrInvalidMessage);

/// Lee el parametro `d` de un QR de nota. Estricto: cualquier cosa fuera del
/// contrato se rechaza.
NoteQrParse parseNoteQr(String? payload) {
  if (payload == null || payload.isEmpty) return _bad;
  const prefix = '$_scheme://$_host${Routes.signNote}?${Routes.signNoteParam}=';
  if (payload.length > noteQrMaxUrlLength - prefix.length ||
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
  if (version is! int) return _bad;
  if (version < 1 || version > 3) {
    return const NoteQrBad(noteQrUpdateAppMessage);
  }
  if (json.keys.any((k) => !_knownKeys.contains(k))) return _bad;

  final kind = switch (json['t']) {
    'NC' => NoteKind.credit,
    'ND' => NoteKind.debit,
    _ => null,
  };
  final invoiceId = proformaIdFrom(_asString(json['f']));
  final reason = _asString(json['m']);
  final key = _asString(json['k']);
  final total = json['c'];
  final hasType = json.containsKey('j');
  // Desde la v3 la credito trae el tipo en `j` y un motivo libre; antes, el
  // tipo sale del motivo heredado. La debito nunca lleva `j`.
  final adjustmentType = switch (kind) {
    NoteKind.credit when version >= 3 => NoteAdjustmentType.fromCode(
      _asString(json['j']),
    ),
    NoteKind.credit => NoteAdjustmentType.fromLegacyReason(reason),
    _ => null,
  };
  final reasonOk = switch (kind) {
    NoteKind.credit when version >= 3 => _freeReasonOk(reason),
    NoteKind.credit => true,
    _ => kind?.reasons.contains(reason) ?? false,
  };
  if (kind == null ||
      invoiceId == null ||
      reason == null ||
      !reasonOk ||
      (kind == NoteKind.credit && adjustmentType == null) ||
      (hasType && (kind != NoteKind.credit || version < 3)) ||
      key == null ||
      !_keyPattern.hasMatch(key) ||
      total is! int ||
      total < 1 ||
      total > _maxTotal) {
    return _bad;
  }

  final hasItems = json.containsKey('i');
  final hasAnnulment = json.containsKey('a');
  if (hasItems == hasAnnulment) return _bad;
  if (hasAnnulment) {
    if (json['a'] != 1 || adjustmentType != NoteAdjustmentType.annulment) {
      return _bad;
    }
    return NoteQrOk(
      NoteQrData(
        kind: kind,
        invoiceId: invoiceId,
        reason: reason,
        adjustmentType: adjustmentType,
        key: key,
        totalCents: total,
        annulment: true,
      ),
    );
  }
  final lines = _lines(json['i'], version: version);
  if (lines == null) return _bad;
  return NoteQrOk(
    NoteQrData(
      kind: kind,
      invoiceId: invoiceId,
      reason: reason,
      adjustmentType: adjustmentType,
      key: key,
      totalCents: total,
      lines: lines,
    ),
  );
}

String? _asString(Object? value) => value is String ? value : null;

/// El motivo libre de la v3: de 1 a `noteReasonMaxLength` unidades UTF-16,
/// no solo espacios y en una sola linea (el core rechaza los saltos).
bool _freeReasonOk(String? reason) =>
    reason != null &&
    reason.trim().isNotEmpty &&
    reason.length <= noteReasonMaxLength &&
    !reason.contains(RegExp(r'[\r\n]'));

bool _inRange(Object? value) =>
    value is int && value >= 1 && value <= _maxAmount;

/// Las lineas de `i`: `[linea,centimos]` en la version 1 y
/// `[linea,cantidad,centimos]` en la 2.
List<NoteQrLine>? _lines(Object? raw, {required int version}) {
  if (raw is! List || raw.isEmpty) return null;
  final width = version == 1 ? 2 : 3;
  final seen = <int>{};
  final lines = <NoteQrLine>[];
  for (final entry in raw) {
    if (entry is! List || entry.length != width || !entry.every(_inRange)) {
      return null;
    }
    final line = entry[0] as int;
    final quantity = width == 3 ? entry[1] as int : 1;
    if (quantity > noteMaxQuantity || !seen.add(line)) return null;
    lines.add(
      NoteQrLine(line: line, quantity: quantity, cents: entry.last as int),
    );
  }
  return lines;
}

/// Ubicacion de la app a la que lleva el QR de una nota, o `null` si [raw]
/// no es ese codigo.
///
/// Solo mira la forma del enlace (esquema `seniat`, host `app`, ruta `/nota`,
/// **un solo** parametro `d` con caracteres base64url y no mas de
/// [noteQrMaxUrlLength] caracteres en total). El contenido lo valida
/// [parseNoteQr] en la pantalla, que explica cada rechazo en vez de dejar al
/// lector callado. Hermano de `proformaQrTarget`.
Uri? noteQrTarget(String raw) {
  final text = raw.trim();
  if (text.length > noteQrMaxUrlLength) return null;
  try {
    final uri = Uri.parse(text);
    if (uri.scheme != _scheme ||
        uri.host != _host ||
        uri.path != Routes.signNote) {
      return null;
    }
    final params = uri.queryParametersAll;
    if (params.length != 1) return null;
    if (params[Routes.signNoteParam] case [final value]) {
      if (_payloadPattern.hasMatch(value)) {
        return Uri(
          path: Routes.signNote,
          queryParameters: {Routes.signNoteParam: value},
        );
      }
    }
    return null;
  } on FormatException {
    return null;
  }
}
