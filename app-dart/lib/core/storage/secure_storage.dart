import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';

/// Envoltorio sobre `flutter_secure_storage` con las opciones de la app ya
/// aplicadas.
///
/// Existe para que ningun otro archivo construya un [FlutterSecureStorage] con
/// opciones distintas: la configuracion de seguridad se decide una sola vez y
/// aca. Todo lo sensible (tokens, y nada mas por ahora) pasa por esta clase.
/// **Nunca** usar `SharedPreferences` para nada de esto.
class SecureStorage {
  /// Crea el envoltorio. Se inyecta el storage para poder falsearlo en tests.
  const SecureStorage(this._storage);

  /// Construye la instancia con las opciones de produccion.
  ///
  /// Android no se configura: en flutter_secure_storage 11 ya no existe
  /// `encryptedSharedPreferences`, y el default (AES-GCM con la clave envuelta
  /// por RSA en el Android KeyStore) es mas fuerte que el
  /// EncryptedSharedPreferences que se usaba antes.
  factory SecureStorage.withDefaults() =>
      const SecureStorage(FlutterSecureStorage(iOptions: iOSOptions));

  /// Opciones del Keychain de iOS.
  ///
  /// `first_unlock` y no el default `unlocked`: permite leer el token despues
  /// del primer desbloqueo tras un reinicio, que es lo que necesita un refresh
  /// disparado con la app en segundo plano.
  ///
  /// `_this_device` (M7 de docs/security-pendientes.md): el item no entra en
  /// el backup de iCloud ni del Finder, asi que los tokens no se restauran en
  /// otro iPhone.
  static const iOSOptions = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  );

  /// Opciones con las que se guardo hasta el 2026-12-03. Solo las usa
  /// [migrateLegacyKeychainItems] para encontrar los items viejos.
  static const _legacyIOSOptions = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock,
  );

  /// Pasa los items guardados con `first_unlock` a [iOSOptions].
  ///
  /// La accesibilidad no cambia sola: el plugin la pone en la consulta, asi que
  /// con las opciones nuevas los items viejos no se ven (la sesion se perderia
  /// al actualizar) y escribir sobre ellos falla con `errSecDuplicateItem`.
  /// Por eso se corre al arrancar, antes de leer nada.
  ///
  /// Se puede correr en cada arranque: la consulta vieja solo encuentra items
  /// viejos, y una vez migrados no queda ninguno. Cada item se borra antes de
  /// escribirse porque el Keychain lo identifica por cuenta y servicio, no por
  /// accesibilidad. Un fallo no corta el arranque: se reintenta en el proximo.
  static Future<void> migrateLegacyKeychainItems({
    FlutterSecureStorage from = const FlutterSecureStorage(
      iOptions: _legacyIOSOptions,
    ),
    FlutterSecureStorage to = const FlutterSecureStorage(iOptions: iOSOptions),
  }) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      final legacy = await from.readAll();
      for (final MapEntry(:key, :value) in legacy.entries) {
        await from.delete(key: key);
        await to.write(key: key, value: value);
      }
      if (legacy.isNotEmpty) {
        debugLog('storage', 'keychain: ${legacy.length} items migrados');
      }
    } on Exception catch (error, stackTrace) {
      debugLog(
        'storage',
        'keychain: no se pudo migrar: $error',
        stackTrace: stackTrace,
      );
    }
  }

  final FlutterSecureStorage _storage;

  /// Lee el valor de [key], o `null` si no existe.
  Future<String?> read(String key) => _storage.read(key: key);

  /// Guarda [value] en [key]. Si [value] es `null`, borra la entrada.
  Future<void> write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(
          key: key,
          value: value,
        );

  /// Borra la entrada [key].
  Future<void> delete(String key) => _storage.delete(key: key);

  /// Borra **todo** el almacenamiento seguro de la app.
  Future<void> deleteAll() => _storage.deleteAll();
}
