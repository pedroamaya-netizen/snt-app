import 'package:flutter/foundation.dart';
import 'package:seniat/core/session/session_end.dart';

/// Abre `GET /api/auth/session/status`, que renueva la inactividad sin rotar
/// el token. `true` si respondio bien; un 401 ya cerro la sesion por el
/// `AuthInterceptor`.
typedef SessionKeepAlive = Future<bool> Function();

/// Cuando vence la sesion, segun la ultima respuesta del backend.
@immutable
class SessionDeadlines {
  /// Crea los vencimientos.
  const SessionDeadlines({required this.idleAt, required this.absoluteAt});

  /// Vence por inactividad. Nunca despues de [absoluteAt].
  final DateTime idleAt;

  /// Vence por el tope de 8 horas, que nada extiende.
  final DateTime absoluteAt;

  /// Diferencia por debajo de la cual los dos vencimientos son el mismo: el
  /// backend trunca cada uno a segundos por separado.
  static const sameInstant = Duration(seconds: 1);

  /// `false` cuando la inactividad ya esta acotada por el tope: renovarla no
  /// sirve, la sesion vence igual.
  bool get idleExtendable => absoluteAt.difference(idleAt) > sameInstant;

  /// Motivo del cierre al llegar a [idleAt].
  SessionEnd get endReason =>
      idleExtendable ? SessionEnd.inactivity : SessionEnd.timeLimit;

  @override
  bool operator ==(Object other) =>
      other is SessionDeadlines &&
      other.idleAt == idleAt &&
      other.absoluteAt == absoluteAt;

  @override
  int get hashCode => Object.hash(idleAt, absoluteAt);
}

/// Cuanto le queda a la sesion (token opaco, backend 2026-12-04).
///
/// api-gateway agrega a toda respuesta con sesion viva —sea `200`, `403`,
/// `429` o un error del servicio— los segundos que quedan:
/// [idleHeader] hasta vencer por inactividad (30 minutos, cada solicitud lo
/// renueva) y [absoluteHeader] hasta el tope de 8 horas. El
/// `AuthInterceptor` los pasa a [recordHeaders] y este objeto los convierte
/// en horas del reloj del telefono.
///
/// Es un [ChangeNotifier] que solo guarda: los avisos y el cierre los decide
/// `SessionExpiryWatcher`, que mira el reloj. Asi la regla se prueba sin
/// temporizadores.
///
/// Los vencimientos se calculan desde que llego la respuesta, que es despues
/// de que el gateway los calculo: quedan unos milisegundos tarde, nunca
/// antes. La app no cierra una sesion que el servidor todavia acepta.
class SessionExpiry extends ChangeNotifier {
  /// Crea el registro. [now] es para los tests.
  SessionExpiry({DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// Segundos hasta vencer por inactividad.
  static const idleHeader = 'X-Session-Idle-Remaining';

  /// Segundos hasta el tope absoluto.
  static const absoluteHeader = 'X-Session-Absolute-Remaining';

  /// Cuanto antes de vencer por inactividad aparece «¿Sigues ahí?». Es lo
  /// que sugiere backend.
  static const idleWarningBefore = Duration(minutes: 2);

  /// Cuanto antes del tope de 8 horas se avisa. Es lo que sugiere backend.
  static const absoluteWarningBefore = Duration(minutes: 10);

  final DateTime Function() _now;

  SessionDeadlines? _deadlines;

  /// Vencimientos de la sesion, o `null` si todavia no llego ninguna
  /// respuesta con las cabeceras (o la sesion se cerro).
  SessionDeadlines? get deadlines => _deadlines;

  /// Registra las cabeceras de una respuesta. Sin las dos, o con un valor que
  /// no es un entero no negativo, no hace nada: es una respuesta sin sesion
  /// viva.
  void recordHeaders({required String? idle, required String? absolute}) {
    final idleSeconds = _seconds(idle);
    final absoluteSeconds = _seconds(absolute);
    if (idleSeconds == null || absoluteSeconds == null) return;
    final now = _now();
    final next = SessionDeadlines(
      idleAt: now.add(Duration(seconds: idleSeconds)),
      // `Idle` nunca es mayor que `Absolute`; si llegara asi, manda el tope.
      absoluteAt: now.add(
        Duration(
          seconds: absoluteSeconds < idleSeconds
              ? idleSeconds
              : absoluteSeconds,
        ),
      ),
    );
    if (next == _deadlines) return;
    _deadlines = next;
    notifyListeners();
  }

  /// Olvida los vencimientos: la sesion se cerro o empezo otra.
  void clear() {
    if (_deadlines == null) return;
    _deadlines = null;
    notifyListeners();
  }

  static int? _seconds(String? value) {
    final seconds = int.tryParse(value?.trim() ?? '');
    return seconds == null || seconds < 0 ? null : seconds;
  }
}
