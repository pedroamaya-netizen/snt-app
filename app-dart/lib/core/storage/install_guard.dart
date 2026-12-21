import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/storage/device_flags.dart';

/// Borra lo que el Keychain conserva de una instalacion anterior.
///
/// En iOS desinstalar la app borra sus `NSUserDefaults` pero **no** el
/// Keychain: al reinstalar aparecian la sesion, el usuario recordado y el
/// registro del ingreso biometrico de la instalacion vieja (QA, 2026-12-14).
/// Android ya lo cumple: desinstalar borra todo y el manifest no deja
/// restaurar un respaldo.
///
/// La instalacion se reconoce por [installedKey], que vive en [DeviceFlags]
/// y por eso se va con la app. Si no esta, hay dos casos:
///
/// - **Instalacion nueva o reinstalacion**: no queda ninguna marca. Se borra
///   el almacenamiento seguro y la llave del dispositivo.
/// - **Actualizacion desde una version sin [installedKey]**: queda alguna
///   de las marcas previas (la bienvenida vista). No se borra nada, para
///   no cerrarle la sesion a quien solo actualizo.
///
/// En los dos casos se escribe [installedKey], asi que corre una sola vez.
class InstallGuard {
  /// Crea el guardian.
  ///
  /// Borrar el almacenamiento y la llave llegan como funciones para no atar
  /// `core/storage` a la biometria. Las marcas previas son las de
  /// [DeviceFlags] que delatan una version anterior ya instalada.
  const InstallGuard({
    required this._flags,
    required this._clearSecureStorage,
    required this._deleteDeviceKey,
    required this._previousInstallMarkers,
  });

  /// Marca de "esta instalacion ya arranco una vez".
  static const installedKey = 'seniatapp-instalada';

  final DeviceFlags _flags;
  final Future<void> Function() _clearSecureStorage;
  final Future<void> Function() _deleteDeviceKey;
  final List<String> _previousInstallMarkers;

  /// Limpia si es una instalacion nueva. Devuelve `true` si limpio.
  ///
  /// **Nunca propaga.** Si no se puede leer la marca, no se borra nada: es
  /// preferible conservar una sesion vieja a cerrarle la sesion a todos en
  /// cada arranque. Si se borro pero la marca no se pudo escribir, el
  /// proximo arranque vuelve a borrar, que es lo seguro.
  Future<bool> run() async {
    try {
      if (await _flags.read(installedKey)) return false;
      final upgraded = await _anyPreviousMarker();
      if (!upgraded) {
        await _clearSecureStorage();
        await _deleteDeviceKey();
        debugLog('storage', 'instalacion nueva: almacenamiento limpio');
      }
      await _flags.write(installedKey, value: true);
      return !upgraded;
    } on Object catch (error, stackTrace) {
      debugLog(
        'storage',
        'no se pudo revisar la instalacion: $error',
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> _anyPreviousMarker() async {
    for (final marker in _previousInstallMarkers) {
      if (await _flags.read(marker)) return true;
    }
    return false;
  }
}
