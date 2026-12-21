import 'package:shared_preferences/shared_preferences.dart';

/// Marcas del telefono que **no** deben sobrevivir a una reinstalacion.
///
/// Existe aparte de `SecureStorage` por una diferencia de plataforma: en iOS
/// el Keychain sobrevive a la desinstalacion de la app, y una marca guardada
/// ahi seguiria puesta despues de reinstalar. Las preferencias del sistema
/// (`NSUserDefaults` en iOS, `SharedPreferences` en Android) se borran con la
/// app, que es lo que piden marcas como "ya vio la bienvenida".
///
/// En Android ademas hace falta que el respaldo automatico no las restaure:
/// por eso el manifest declara `allowBackup="false"` y unas
/// `dataExtractionRules` que excluyen todo.
///
/// **Nada sensible va aca.** Son banderas de interfaz, en texto plano.
abstract interface class DeviceFlags {
  /// Valor de [key], o `false` si nunca se escribio.
  Future<bool> read(String key);

  /// Pone [key] en [value].
  Future<void> write(String key, {required bool value});
}

/// [DeviceFlags] sobre `SharedPreferencesAsync`.
///
/// La API asincrona y no la clasica con cache: la marca se lee una sola vez al
/// arrancar, y asi no hay una copia en memoria que pueda desfasarse de lo
/// escrito.
class SharedPreferencesDeviceFlags implements DeviceFlags {
  /// Crea las marcas. El cliente del plugin se construye al primer uso: en un
  /// test sin plugin registrado, construirlo lanza, y asi solo lanza quien de
  /// verdad lee o escribe.
  SharedPreferencesDeviceFlags();

  SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _client =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<bool> read(String key) async => await _client.getBool(key) ?? false;

  @override
  Future<void> write(String key, {required bool value}) =>
      _client.setBool(key, value);
}
