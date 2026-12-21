import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/analytics/analytics_service.dart';
import 'package:seniat/core/analytics/screen_tracker.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/router/app_router.dart';

part 'analytics_providers.g.dart';

/// Servicio de medicion de uso.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— devuelve [DisabledAnalyticsService], igual que el push. Con
/// Firebase arriba devuelve siempre el de Firebase, tambien en `dev`: ahi
/// sirve para dejar la recoleccion apagada de forma explicita (ver
/// [FirebaseAnalyticsService]).
@Riverpod(keepAlive: true)
AnalyticsService analyticsService(Ref ref) => Firebase.apps.isEmpty
    ? const DisabledAnalyticsService()
    : FirebaseAnalyticsService(
        FirebaseAnalytics.instance,
        enabled: AppConfig.analyticsEnabled,
      );

/// Registro de pantallas vistas, ya escuchando al router.
///
/// `keepAlive` porque tiene que vivir lo que vive la app; `SeniatApp` lo
/// crea en el primer frame.
@Riverpod(keepAlive: true)
ScreenTracker screenTracker(Ref ref) {
  final tracker = ScreenTracker(
    ref.watch(goRouterProvider),
    ref.watch(analyticsServiceProvider),
  );
  ref.onDispose(tracker.dispose);
  return tracker;
}
