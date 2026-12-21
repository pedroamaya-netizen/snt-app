import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:seniat/core/analytics/analytics_service.dart';
import 'package:seniat/core/analytics/screen_name.dart';

/// Registra en [AnalyticsService] cada pantalla que el usuario llega a ver.
///
/// Escucha al `routerDelegate` y no usa un `NavigatorObserver`: el guard
/// navega con `go` sin pasar por ninguna pantalla, y las pestanas del Inicio
/// viven en navegadores anidados que un observer en el raiz no ve. El
/// delegate ve todo eso, igual que el `trackEntry` del router.
///
/// Una pantalla se registra una vez por llegada: el delegate avisa tambien
/// cuando el guard re-evalua sin mover a nadie, y eso no es una vista nueva.
class ScreenTracker {
  /// Empieza a escuchar al router y registra la pantalla que ya esta a la
  /// vista.
  ScreenTracker(this._router, this._analytics) {
    _router.routerDelegate.addListener(_onChange);
    _onChange();
  }

  final GoRouter _router;
  final AnalyticsService _analytics;
  String? _last;

  void _onChange() {
    final name = analyticsScreenName(
      _router.routerDelegate.currentConfiguration,
    );
    if (name == null || name == _last) return;
    _last = name;
    unawaited(_analytics.logScreen(name));
  }

  /// Deja de escuchar al router.
  void dispose() => _router.routerDelegate.removeListener(_onChange);
}
