import 'dart:convert';
import 'dart:typed_data';

import 'package:seniat/core/storage/secure_storage.dart';

/// Una llave creada para una solicitud cuyo resultado no se sabe todavia (la
/// respuesta se perdio). Se reutiliza en el siguiente intento en vez de crear
/// otra: el core pudo haber aceptado su CSR.
class PendingDeviceKey {
  /// Crea el registro.
  const PendingDeviceKey({required this.alias, required this.publicKey});

  /// Alias de la llave en el AndroidKeyStore.
  final String alias;

  /// Su `SubjectPublicKeyInfo` DER (publico), para rearmar el CSR.
  final Uint8List publicKey;
}

/// Guarda, por RIF (sin guiones, en mayusculas; ver `deviceKeyScope`), que
/// llave del telefono respalda al certificado y el certificado del telefono
/// (PEM).
///
/// El AndroidKeyStore no renombra llaves: por eso la llave "final" es un
/// puntero ([keyAlias]) a la llave que el core acepto. Sin puntero, la llave
/// es la heredada de la version anterior, si existe (ver
/// `resolveDeviceKeyAlias`). La clave del PEM ([keyFor]) es la misma que
/// usaba esa version: su PEM se lee tal cual. Nada de esto es
/// secreto (el PEM es publico y la llave privada no sale del KeyStore), pero
/// va al almacen seguro con el resto de la sesion.
///
/// No se borra al cerrar la sesion: la llave solo nace al pedir el
/// certificado, y perderla obliga a pedirlo completo de nuevo.
class DeviceCertificateStore {
  /// Crea el store sobre un [SecureStorage].
  const DeviceCertificateStore(this._storage);

  final SecureStorage _storage;

  /// La clave del PEM de [rif]. No cambiar: es la de la version anterior.
  static String keyFor(String rif) => 'invoicing.device_cert.$rif';

  /// La clave del alias de la llave aceptada de [rif].
  static String keyAliasKeyFor(String rif) => 'invoicing.device_key.$rif';

  /// La clave de la llave en espera de [rif].
  static String pendingKeyFor(String rif) =>
      'invoicing.device_key_pending.$rif';

  /// El PEM guardado de [rif], o `null`.
  Future<String?> read(String rif) => _storage.read(keyFor(rif));

  /// Si [rif] ya tiene un PEM guardado.
  Future<bool> has(String rif) async => (await read(rif))?.isNotEmpty ?? false;

  /// Guarda [pem] para [rif], reemplazando el que hubiera.
  Future<void> save(String rif, String pem) => _storage.write(keyFor(rif), pem);

  /// Borra el PEM de [rif]: ya no corresponde a la llave.
  Future<void> deletePem(String rif) => _storage.delete(keyFor(rif));

  /// El alias de la llave que el core acepto para [rif], o `null`.
  Future<String?> keyAlias(String rif) => _storage.read(keyAliasKeyFor(rif));

  /// Adopta [alias] como la llave de [rif].
  Future<void> setKeyAlias(String rif, String alias) =>
      _storage.write(keyAliasKeyFor(rif), alias);

  /// La llave en espera de [rif], o `null`.
  Future<PendingDeviceKey?> pending(String rif) async {
    final raw = await _storage.read(pendingKeyFor(rif));
    if (raw == null) return null;
    final cut = raw.indexOf('|');
    if (cut <= 0) return null;
    try {
      return PendingDeviceKey(
        alias: raw.substring(0, cut),
        publicKey: base64Decode(raw.substring(cut + 1)),
      );
    } on FormatException {
      return null;
    }
  }

  /// Anota [key] como la llave en espera de [rif].
  Future<void> savePending(String rif, PendingDeviceKey key) => _storage.write(
    pendingKeyFor(rif),
    '${key.alias}|${base64Encode(key.publicKey)}',
  );

  /// Olvida la llave en espera de [rif].
  Future<void> clearPending(String rif) => _storage.delete(pendingKeyFor(rif));
}
