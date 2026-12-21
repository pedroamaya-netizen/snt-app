import 'dart:convert';

import 'package:seniat/core/storage/secure_storage.dart';

/// Lo que el telefono recuerda del equipo registrado.
///
/// **Nunca la clave ni un token**: con el `credentialId` y la llave del chip
/// se pide un reto nuevo en cada ingreso.
final class BiometricDeviceRecord {
  /// Crea el registro.
  const BiometricDeviceRecord({
    required this.credentialId,
    required this.username,
  });

  /// `credentialId` que devolvio el registro.
  final String credentialId;

  /// Usuario de la cuenta duena: precarga el login, va a `session/active` y
  /// decide si otro ingreso con clave es de otra persona (D3 del diseno).
  final String username;
}

/// Registro del equipo en el Keychain / Keystore.
class BiometricCredentialStore {
  /// Crea el store sobre [_storage].
  const BiometricCredentialStore(this._storage);

  /// Clave del registro (JSON `{credentialId, username}`).
  static const recordKey = 'auth.biometric_device';

  /// Clave de la copia del JWT que usaba la huella hasta 2026-11. Se borra
  /// al arrancar: ese token ya no abre nada que la app use.
  static const legacyTokenKey = 'auth.biometric_token';

  final SecureStorage _storage;

  /// El registro, o `null` si no hay. Un valor ilegible se borra.
  Future<BiometricDeviceRecord?> read() async {
    final raw = await _storage.read(recordKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final credentialId = json['credentialId'];
      final username = json['username'];
      if (credentialId is String && username is String) {
        return BiometricDeviceRecord(
          credentialId: credentialId,
          username: username,
        );
      }
    } on Object {
      // Ilegible: se trata como ausente y se borra abajo.
    }
    await clear();
    return null;
  }

  /// Guarda [record] en lugar del que hubiera.
  Future<void> save(BiometricDeviceRecord record) => _storage.write(
    recordKey,
    jsonEncode({
      'credentialId': record.credentialId,
      'username': record.username,
    }),
  );

  /// Borra el registro.
  Future<void> clear() => _storage.delete(recordKey);

  /// Borra la copia del JWT del mecanismo anterior.
  Future<void> clearLegacyToken() => _storage.delete(legacyTokenKey);
}
