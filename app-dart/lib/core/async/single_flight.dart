/// Una accion asincrona que corre de a una sola vez.
///
/// Los botones que abren la hoja de firma esperan algo (si la cuenta firma con
/// el telefono) antes de mostrarla. Un doble toque en ese hueco abria dos
/// hojas, y cada una pedia la huella: el usuario veia el dialogo biometrico
/// dos veces (QA, 2026-12-10). Mientras `run` tiene una accion en curso, las
/// llamadas que llegan no hacen nada y reciben el futuro de la que corre.
library;

/// Corre [run] de a una: no hay dos acciones en curso a la vez.
class SingleFlight {
  Future<void>? _running;

  /// Si hay una accion en curso.
  bool get isRunning => _running != null;

  /// Corre [action] si no hay otra en curso; si la hay, no la corre y
  /// devuelve el futuro de la que esta corriendo. Al terminar (bien o con
  /// error) queda libre para la siguiente.
  Future<void> run(Future<void> Function() action) {
    final running = _running;
    if (running != null) return running;
    final future = Future<void>.sync(action);
    _running = future;
    return future.whenComplete(() {
      if (identical(_running, future)) _running = null;
    });
  }
}
