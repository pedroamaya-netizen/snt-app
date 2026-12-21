import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:seniat/core/app_update/update_policy.dart';

/// De donde sale la [UpdatePolicy].
///
/// Es una interfaz para que el `UpdateGate` se pruebe sin Firebase y para
/// que un telefono donde Firebase no arranco siga funcionando.
abstract interface class UpdatePolicySource {
  /// La politica que el telefono ya tiene, sin red: la descargada en un
  /// arranque anterior. Sirve antes del primer frame.
  Future<UpdatePolicy> cached();

  /// Descarga la politica de la consola, la activa y la devuelve.
  Future<UpdatePolicy> fetch();
}

/// Sin Firebase no hay consola: nada se bloquea.
class DisabledUpdatePolicySource implements UpdatePolicySource {
  /// Crea la fuente.
  const DisabledUpdatePolicySource();

  @override
  Future<UpdatePolicy> cached() async => UpdatePolicy.none;

  @override
  Future<UpdatePolicy> fetch() async => UpdatePolicy.none;
}

/// [UpdatePolicySource] sobre Firebase Remote Config.
///
/// Cada flavor tiene su propio proyecto de Firebase, asi que cada uno tiene
/// su propio minimo. Las dos claves:
/// - [minimumBuildKey]: entero, el build mas bajo admitido. Con las
///   condiciones de plataforma de la consola puede ser distinto en iOS y en
///   Android.
/// - [updateUrlKey]: texto, la pagina para actualizar. Solo se acepta
///   `https`; cualquier otra cosa se toma como ausente.
class RemoteConfigUpdatePolicySource implements UpdatePolicySource {
  /// Crea la fuente sobre [_config].
  ///
  /// `minimumFetchInterval` es cada cuanto, como mucho, se pide la consola:
  /// entre medio se usa la copia del telefono.
  RemoteConfigUpdatePolicySource(
    this._config, {
    required this._minimumFetchInterval,
  });

  /// Clave del build minimo.
  static const minimumBuildKey = 'min_supported_build';

  /// Clave de la pagina para actualizar.
  static const updateUrlKey = 'update_url';

  /// Tope de una descarga. Corre en segundo plano, pero un fetch colgado no
  /// tiene que retener la conexion.
  static const fetchTimeout = Duration(seconds: 15);

  final FirebaseRemoteConfig _config;
  final Duration _minimumFetchInterval;
  bool _configured = false;

  @override
  Future<UpdatePolicy> cached() async {
    await _configure();
    await _config.ensureInitialized();
    // Lo descargado en el arranque anterior queda pendiente hasta activarlo.
    await _config.activate();
    return _read();
  }

  @override
  Future<UpdatePolicy> fetch() async {
    await _configure();
    await _config.fetchAndActivate();
    return _read();
  }

  /// Fija los ajustes y los valores por defecto una vez. Si falla, el proximo
  /// llamado lo vuelve a intentar.
  Future<void> _configure() async {
    if (_configured) return;
    await _config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: fetchTimeout,
        minimumFetchInterval: _minimumFetchInterval,
      ),
    );
    await _config.setDefaults(const {minimumBuildKey: 0, updateUrlKey: ''});
    _configured = true;
  }

  UpdatePolicy _read() {
    final minimum = _config.getInt(minimumBuildKey);
    final url = Uri.tryParse(_config.getString(updateUrlKey).trim());
    return UpdatePolicy(
      minimumBuild: minimum < 0 ? 0 : minimum,
      updateUrl: url != null && url.scheme == 'https' && url.host.isNotEmpty
          ? url
          : null,
    );
  }
}
