import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:seniat/core/app_update/update_policy.dart';
import 'package:seniat/core/app_update/update_policy_source.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';

/// Lee el numero de build instalado, o `null` si no se puede.
typedef InstalledBuildReader = Future<int?> Function();

/// Si la version instalada todavia puede usarse.
///
/// Existe por el corte al token opaco (`../docs/CAMBIOS_CLIENTES_WEB_MOVIL.md`
/// en la raiz del workspace): el dia del corte se sube el minimo en la
/// consola y las versiones que ya no sirven quedan en «Actualiza la app».
/// Sirve igual para cualquier corte futuro.
///
/// Es un [ChangeNotifier] por la misma razon que `SessionController`: el
/// router lo suma a su `refreshListenable` y, cuando cambia, el guard manda a
/// la pantalla de actualizar (o la saca de ahi).
///
/// **Nunca bloquea por un error.** Si la consola no responde se conserva lo
/// que se sabia; si no se puede leer el build instalado, no se bloquea. Una
/// version que la consola ya bloqueo sigue bloqueada sin red, porque Remote
/// Config guarda su copia en el telefono.
class UpdateGate extends ChangeNotifier {
  /// Crea el control sobre [_source].
  UpdateGate(this._source, {required InstalledBuildReader installedBuild})
    : _readInstalledBuild = installedBuild;

  /// Tope de [restore]: corre antes del primer frame y no puede demorarlo.
  static const restoreTimeout = Duration(seconds: 3);

  final UpdatePolicySource _source;
  final InstalledBuildReader _readInstalledBuild;

  UpdatePolicy _policy = UpdatePolicy.none;
  int? _installedBuild;
  bool _installedBuildRead = false;
  Future<void>? _refreshing;

  /// `true` si esta version ya no puede usarse.
  bool get updateRequired => _policy.blocks(_installedBuild);

  /// Pagina para actualizar, solo mientras [updateRequired].
  Uri? get updateUrl => updateRequired ? _policy.updateUrl : null;

  /// Aplica la politica que el telefono ya tiene, sin red. Lo llama
  /// `bootstrap()` antes del primer frame. Nunca lanza.
  Future<void> restore() =>
      _apply('restaurar', () => _source.cached().timeout(restoreTimeout));

  /// Pide la politica a la consola. Lo llaman el arranque, despues del
  /// primer frame, y cada vuelta a primer plano. Nunca lanza; dos llamados a
  /// la vez comparten la descarga.
  Future<void> refresh() => _refreshing ??= _apply(
    'descargar',
    _source.fetch,
  ).whenComplete(() => _refreshing = null);

  Future<void> _apply(
    String step,
    Future<UpdatePolicy> Function() load,
  ) async {
    if (!_installedBuildRead) {
      _installedBuild = await _safeInstalledBuild();
      _installedBuildRead = true;
    }
    final UpdatePolicy policy;
    try {
      policy = await load();
    } on Object catch (error, stackTrace) {
      debugLog(
        'app_update',
        'no se pudo $step la version minima: $error',
        stackTrace: stackTrace,
      );
      return;
    }
    final before = (updateRequired, updateUrl);
    _policy = policy;
    debugLog(
      'app_update',
      'build instalado $_installedBuild, minimo ${policy.minimumBuild}',
    );
    if ((updateRequired, updateUrl) != before) notifyListeners();
  }

  Future<int?> _safeInstalledBuild() async {
    try {
      return await _readInstalledBuild();
    } on Object {
      return null;
    }
  }
}
