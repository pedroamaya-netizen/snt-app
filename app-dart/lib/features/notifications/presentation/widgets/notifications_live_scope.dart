import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/lifecycle/app_foreground.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';

/// Mantiene vivo el stream de notificaciones (`NotificationsLive`) y le avisa
/// cuando la app pasa a segundo plano o vuelve.
///
/// En segundo plano el stream se cierra: iOS corta la conexion de todos modos,
/// y una conexion abierta sin nadie mirando gasta bateria y datos. Al volver
/// se reabre y la bandeja se recarga por REST con el `resync` del servidor.
/// Lo que llega mientras tanto queda en la bandeja.
class NotificationsLiveScope extends ConsumerStatefulWidget {
  /// Envuelve [child].
  const NotificationsLiveScope({required this.child, super.key});

  /// El resto de la app.
  final Widget child;

  @override
  ConsumerState<NotificationsLiveScope> createState() =>
      _NotificationsLiveScopeState();
}

class _NotificationsLiveScopeState
    extends ConsumerState<NotificationsLiveScope> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onState);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onState(AppLifecycleState state) {
    // `inactive` no cuenta: es un instante (el centro de control, una
    // llamada entrante) y cerrar y reabrir por eso pediria la bandeja de
    // nuevo sin motivo.
    final foreground = switch (state) {
      AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => false,
    };
    ref.read(appForegroundProvider.notifier).foreground = foreground;
  }

  @override
  Widget build(BuildContext context) {
    // `listen` y no `watch`: mantiene el provider vivo sin reconstruir la app
    // cada vez que cambia el estado de la conexion.
    ref.listen(notificationsLiveProvider, (_, _) {});
    return widget.child;
  }
}
