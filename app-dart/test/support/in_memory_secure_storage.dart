import 'package:seniat/core/storage/secure_storage.dart';

/// `SecureStorage` en memoria, para tests que no pueden tocar el Keychain.
///
/// Vive en `support/` y no repetido en cada archivo de test porque ya hacían
/// falta tres copias idénticas, y la cuarta iba a ser la que se desviara.
class InMemorySecureStorage implements SecureStorage {
  /// Contenido actual, expuesto para poder afirmar sobre lo que se guardó.
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> deleteAll() async => values.clear();
}

/// `SecureStorage` que falla siempre, como el Keychain sin entitlement en iOS.
class ThrowingSecureStorage implements SecureStorage {
  @override
  Future<String?> read(String key) async =>
      throw StateError('keychain no disponible');

  @override
  Future<void> write(String key, String? value) async =>
      throw StateError('keychain no disponible');

  @override
  Future<void> delete(String key) async =>
      throw StateError('keychain no disponible');

  @override
  Future<void> deleteAll() async => throw StateError('keychain no disponible');
}
