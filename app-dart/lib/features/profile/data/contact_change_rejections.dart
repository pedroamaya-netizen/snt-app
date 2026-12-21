import 'package:seniat/features/profile/domain/contact_change.dart';

/// Reconoce un rechazo de `/api/user/contact-change/*`.
///
/// **Primero por [code]**, el codigo estable que auth-service manda desde el
/// 2026-11-15 (`b04216b9`, rama `feat/integration-daniel`). Un codigo que la
/// app no conoce, o su ausencia (lo desplegado en dev ese dia no lo trae),
/// cae en la lectura de siempre: estado y texto, en minusculas y sin
/// acentos, como en `features/recovery/data/recovery_rejections.dart`. Las
/// frases las fija `contact_change_rejections_test.dart` con los textos de la
/// coleccion; cuando todos los ambientes manden `code`, esa parte se borra.
///
/// Devuelve `null` sin estado o sin texto; el llamador lo trata como fallo.
ContactChangeRejection? recognizeContactChangeRejection({
  required int? status,
  required String? message,
  String? code,
}) {
  if (message == null || status == null) return null;
  final byCode = switch (code) {
    // Mal escrito o incorrecto con intentos restantes: el mismo envio sirve.
    'CONTACT_CHANGE_OTP_INVALID' ||
    'CONTACT_CHANGE_OTP_MALFORMED' => ContactChangeRejection.retryCode,
    // Vencido, de otro dato, sin validar, agotado o pedido muy seguido: hace
    // falta otro codigo.
    'CONTACT_CHANGE_OTP_EXPIRED' ||
    'CONTACT_CHANGE_OTP_MISMATCH' ||
    'CONTACT_CHANGE_OTP_REQUIRED' ||
    'CONTACT_CHANGE_OTP_ATTEMPTS_EXHAUSTED' ||
    'OTP_TOO_MANY_REQUESTS' ||
    'OTP_TOO_SOON' => ContactChangeRejection.newCode,
    // Dato de otro contribuyente, ventana de 48 h o el tope de codigos de la
    // hora para este canal (2026-11-30): sin salida desde aca.
    'CONTACT_CHANGE_ALREADY_LINKED' ||
    'CONTACT_CHANGE_COOLDOWN' ||
    'OTP_TOO_MANY_SENDS' => ContactChangeRejection.stop,
    _ => null,
  };
  if (byCode != null) return byCode;
  final text = _normalize(message);
  bool has(String part) => text.contains(part);

  return switch (status) {
    400 when has('intentos restantes') || has('codigo ingresado') =>
      ContactChangeRejection.retryCode,
    400
        when has('vencio') ||
            has('no corresponde') ||
            has('debe validar el nuevo dato') =>
      ContactChangeRejection.newCode,
    400 || 403 => ContactChangeRejection.invalid,
    404 || 409 => ContactChangeRejection.stop,
    429 => ContactChangeRejection.newCode,
    // La escritura fallo despues de consumir el codigo.
    500 => ContactChangeRejection.newCode,
    503 => ContactChangeRejection.retrySave,
    _ => null,
  };
}

String _normalize(String value) {
  const accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  final buffer = StringBuffer();
  for (final char in value.toLowerCase().split('')) {
    buffer.write(accents[char] ?? char);
  }
  return buffer.toString();
}
