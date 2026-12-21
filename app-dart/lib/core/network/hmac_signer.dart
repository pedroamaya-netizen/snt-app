import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Cabeceras que identifican y firman una peticion a
/// `external-bridge-service`.
class HmacHeaders {
  /// Crea el juego de cabeceras.
  const HmacHeaders({
    required this.clientId,
    required this.timestamp,
    required this.nonce,
    required this.signature,
  });

  /// Nombre de la cabecera del identificador de cliente.
  static const clientIdHeader = 'X-Hmac-Client-Id';

  /// Nombre de la cabecera del instante de la firma.
  static const timestampHeader = 'X-Hmac-Timestamp';

  /// Nombre de la cabecera del valor de un solo uso.
  static const nonceHeader = 'X-Hmac-Nonce';

  /// Nombre de la cabecera de la firma.
  static const signatureHeader = 'X-Hmac-Signature';

  /// Identificador del cliente que firma.
  final String clientId;

  /// Segundos desde epoch, como texto.
  final String timestamp;

  /// Valor de un solo uso que evita que la peticion se pueda repetir.
  final String nonce;

  /// Firma en Base64.
  final String signature;

  /// Devuelve las cuatro cabeceras listas para agregar a la peticion.
  Map<String, String> toMap() => {
    clientIdHeader: clientId,
    timestampHeader: timestamp,
    nonceHeader: nonce,
    signatureHeader: signature,
  };

  // La firma es material sensible: no se imprime.
  @override
  String toString() => 'HmacHeaders($clientId, $timestamp, <firma oculta>)';
}

/// Firma peticiones para `external-bridge-service`.
///
/// El backend protegio `/api/saime/**` con HMAC de cliente. El algoritmo esta
/// definido por el script de la coleccion Bruno (ver `docs/backend-api.md`), y
/// esta clase lo reproduce **exactamente**: cualquier diferencia de un byte en
/// la cadena canonica produce una firma distinta y un 401 que no explica nada.
///
/// ⚠️ **El secreto vive dentro de la app, y eso no lo protege.** Ver la nota de
/// `AppConfig.hmacClientSecretSaime`.
class HmacSigner {
  /// Crea el firmador.
  ///
  /// [now] y [randomValues] existen para los tests: la firma depende del
  /// instante y del nonce, asi que sin poder fijarlos no se puede afirmar nada
  /// sobre el resultado.
  HmacSigner({
    required this.clientId,
    required this.secret,
    DateTime Function()? now,
    Random? randomValues,
  }) : _now = now ?? DateTime.now,
       _random = randomValues ?? Random.secure();

  /// Identificador del cliente, tal como lo conoce el backend.
  final String clientId;

  /// Secreto compartido con el backend.
  final String secret;

  final DateTime Function() _now;
  final Random _random;

  /// Firma una peticion y devuelve sus cabeceras.
  ///
  /// [path] es la ruta sola, **sin** esquema ni host y **sin** query.
  /// [query] es lo que va despues de `?`, ya codificado, o cadena vacia.
  /// [body] es el cuerpo exactamente como va a viajar; para un GET, `''`.
  ///
  /// Que [body] sea el texto literal enviado no es un detalle: el backend
  /// recalcula el hash sobre los bytes que recibe. Si aca se firmara un JSON
  /// serializado de otra forma —otro orden de claves, otro espaciado— la firma
  /// no coincidiria.
  HmacHeaders sign({
    required String method,
    required String path,
    required String body,
    String query = '',
  }) {
    final timestamp = (_now().millisecondsSinceEpoch ~/ 1000).toString();
    final nonce = _nonce();
    final bodyHash = sha256.convert(utf8.encode(body)).toString();

    // El orden y el separador son parte del contrato: siete lineas unidas por
    // un salto de linea, sin salto final.
    final canonical = [
      method.toUpperCase(),
      path,
      query,
      clientId,
      timestamp,
      nonce,
      bodyHash,
    ].join('\n');

    final signature = base64.encode(
      Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(canonical)).bytes,
    );

    return HmacHeaders(
      clientId: clientId,
      timestamp: timestamp,
      nonce: nonce,
      signature: signature,
    );
  }

  /// Valor de un solo uso.
  ///
  /// Instante en base 36 mas bytes aleatorios, igual que el script de Bruno:
  /// la parte temporal evita colisiones entre peticiones separadas y la
  /// aleatoria, entre peticiones simultaneas.
  String _nonce() {
    final millis = _now().millisecondsSinceEpoch.toRadixString(36);
    final suffix = List.generate(
      12,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();

    return '$millis-$suffix';
  }

  static const _alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
}
