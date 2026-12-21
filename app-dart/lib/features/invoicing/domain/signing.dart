// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Como termino una firma con la clave del certificado.
///
/// La hoja de firma compartida se limita a pintar cada caso; quien firma
/// (un notifier) traduce lo que contesta el core a una de estas variantes.
sealed class SignResult {
  const SignResult();
}

/// El core firmo y emitio el documento.
class SignDone extends SignResult {
  /// Crea el resultado.
  const SignDone(this.document);

  /// El documento emitido.
  final FiscalDocument document;
}

/// El core firmo y emitio algo que no es un documento fiscal (un comprobante
/// de retencion): quien firma ya lo guardo en su estado, y la hoja solo se
/// cierra.
class SignAccepted extends SignResult {
  /// Crea el resultado.
  const SignAccepted();
}

/// La clave no es la del certificado.
class SignWrongKey extends SignResult {
  /// Crea el resultado.
  const SignWrongKey({required this.message, this.attemptsLeft});

  /// Texto del core, listo para mostrar.
  final String message;

  /// Intentos que quedan antes del bloqueo, si el core los dijo.
  final int? attemptsLeft;
}

/// Demasiados intentos fallidos: la firma esta bloqueada.
class SignLocked extends SignResult {
  /// Crea el resultado.
  const SignLocked({required this.message, this.until});

  /// Texto del core, listo para mostrar.
  final String message;

  /// Hasta cuando no se puede firmar, si el core lo dijo.
  final DateTime? until;
}

/// Cualquier otro fallo: no se emitio nada.
class SignFailed extends SignResult {
  /// Crea el resultado.
  const SignFailed(this.message);

  /// Texto para mostrar.
  final String message;
}

/// Los datos extra de un fallo de firma (`PIN_INVALIDO`, `PIN_BLOQUEADO`).
///
/// Viaja en `Failure.cause`; se lee con [signingErrorDetail].
class SigningErrorDetail {
  /// Crea el detalle.
  const SigningErrorDetail({this.attemptsLeft, this.lockedUntil});

  /// `PIN_INVALIDO`: los intentos que quedan antes del bloqueo.
  final int? attemptsLeft;

  /// `PIN_BLOQUEADO`: hasta cuando no se puede firmar.
  final DateTime? lockedUntil;
}

/// El detalle de firma de [cause], o `null` si no trae.
SigningErrorDetail? signingErrorDetail(Object? cause) =>
    cause is SigningErrorDetail ? cause : null;

/// Con que se autoriza la conversion de una proforma en factura.
///
/// El core acepta una sola de las dos: la clave del certificado, o, si la
/// cuenta tiene certificado del telefono, la firma de la llave del telefono
/// sobre la huella de la proforma.
sealed class ConversionAuthorization {
  const ConversionAuthorization();

  /// Autoriza con la clave del certificado. No se registra.
  const factory ConversionAuthorization.key(String key) = KeyAuthorization;

  /// Autoriza con la firma del telefono, en base64 (DER, ECDSA SHA-256).
  const factory ConversionAuthorization.device(String signature) =
      DeviceAuthorization;
}

/// La clave del certificado (`pin` en el cuerpo).
final class KeyAuthorization extends ConversionAuthorization {
  /// Crea la autorizacion.
  const KeyAuthorization(this.key);

  /// La clave tal como la escribio la persona.
  final String key;

  @override
  bool operator ==(Object other) =>
      other is KeyAuthorization && other.key == key;

  @override
  int get hashCode => Object.hash(KeyAuthorization, key);

  @override
  String toString() => 'KeyAuthorization(***)';
}

/// La firma de la llave del telefono (`firmaDispositivo` en el cuerpo).
final class DeviceAuthorization extends ConversionAuthorization {
  /// Crea la autorizacion.
  const DeviceAuthorization(this.signature);

  /// La firma DER en base64.
  final String signature;

  @override
  bool operator ==(Object other) =>
      other is DeviceAuthorization && other.signature == signature;

  @override
  int get hashCode => Object.hash(DeviceAuthorization, signature);

  @override
  String toString() => 'DeviceAuthorization(***)';
}
