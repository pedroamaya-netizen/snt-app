import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';

/// Medicion de uso de la app (Google Analytics 4, via Firebase).
///
/// La interfaz es chica a proposito: no hay un `logEvent(nombre, params)`
/// libre. Cada dato que sale hacia Google tiene que pasar por un metodo con
/// nombre propio, para que nunca viaje una cedula, un RIF, un correo o un
/// usuario por descuido. Un evento nuevo se agrega aca como metodo, con
/// parametros que no identifiquen a nadie.
abstract interface class AnalyticsService {
  /// Enciende o apaga la recoleccion segun el flavor. Se llama una vez, en
  /// `bootstrap()`, despues de inicializar Firebase.
  Future<void> start();

  /// Registra que se esta viendo la pantalla [name].
  ///
  /// [name] es el **patron** de la ruta (`/empresa/personas/:id`), nunca la
  /// URL real, que puede llevar un id o el RIF. Ver `analyticsScreenName`.
  Future<void> logScreen(String name);
}

/// Medicion deshabilitada: no manda nada.
///
/// Es lo que se usa cuando Firebase no se pudo inicializar y en los tests.
class DisabledAnalyticsService implements AnalyticsService {
  /// Crea el servicio.
  const DisabledAnalyticsService();

  @override
  Future<void> start() async {}

  @override
  Future<void> logScreen(String name) async {}
}

/// [AnalyticsService] sobre Firebase Analytics.
///
/// Se construye siempre que Firebase este arriba, tambien en `dev`, para que
/// [start] pueda **apagar** la recoleccion de forma explicita: el valor de
/// `setAnalyticsCollectionEnabled` queda guardado en el telefono y gana sobre
/// el manifest y el `Info.plist`.
class FirebaseAnalyticsService implements AnalyticsService {
  /// Crea el servicio.
  FirebaseAnalyticsService(this._analytics, {required this.enabled});

  final FirebaseAnalytics _analytics;

  /// Si esta build manda datos: `AppConfig.analyticsEnabled`.
  final bool enabled;

  @override
  Future<void> start() async {
    try {
      await _analytics.setAnalyticsCollectionEnabled(enabled);
    } on Exception catch (error) {
      // La medicion nunca puede impedir el arranque.
      debugLog('analytics', 'no se pudo configurar la recoleccion: $error');
    }
  }

  @override
  Future<void> logScreen(String name) async {
    if (!enabled) return;
    try {
      // La clase va igual al nombre: sin ella, Firebase pone `Flutter` (o
      // `FlutterViewController` en iOS) y todas las pantallas se ven iguales.
      await _analytics.logScreenView(screenName: name, screenClass: name);
    } on Exception catch (error) {
      debugLog('analytics', 'no se pudo registrar la pantalla: $error');
    }
  }
}
