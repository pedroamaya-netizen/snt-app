import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_providers.dart';
import 'package:seniat/core/widgets/app_toast.dart';

/// Muestra las notificaciones push que llegan con la app abierta.
///
/// Con la app en primer plano el sistema no muestra nada —ni Android ni iOS—,
/// asi que sin esto el aviso se perderia en silencio. Se muestra como aviso
/// emergente de la app (`showAppToastIn`, tono informativo, con **Ver**) y
/// no como notificacion del sistema para no sumar un paquete
/// (`flutter_local_notifications`) solo para este caso: el usuario ya esta
/// mirando la app. Vive por encima del `Navigator`, asi que [overlay] le da
/// donde dibujarlo.
///
/// Ademas recarga el Centro, para que la campana del Inicio cuente el aviso
/// nuevo sin esperar a que alguien entre.
///
/// **No navega.** "Ver" llama a [onOpen] y el router decide a donde ir.
///
/// "Ver" solo se ofrece si [canOpen] lo permite al llegar el mensaje. Sin una
/// sesion lista —en el login, a mitad del onboarding— el router no abre el
/// aviso, y un boton que no hace nada parece una app rota. El aviso se muestra
/// igual, como informacion: queda en el Centro para despues.
class PushForegroundListener extends ConsumerStatefulWidget {
  /// Envuelve [child].
  const PushForegroundListener({
    required this.onOpen,
    required this.canOpen,
    required this.overlay,
    required this.child,
    super.key,
  });

  /// Abre el aviso del mensaje.
  final ValueChanged<PushMessage> onOpen;

  /// Si en este momento se puede abrir un aviso.
  final bool Function() canOpen;

  /// El `Overlay` del navegador raiz, o `null` si todavia no hay.
  final OverlayState? Function() overlay;

  /// El resto de la app.
  final Widget child;

  @override
  ConsumerState<PushForegroundListener> createState() =>
      _PushForegroundListenerState();
}

class _PushForegroundListenerState
    extends ConsumerState<PushForegroundListener> {
  StreamSubscription<PushMessage>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = ref
        .read(pushServiceProvider)
        .foregroundMessages
        .listen(_show);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _show(PushMessage message) {
    ref
      ..invalidate(unreadNotificationCountProvider)
      ..invalidate(notificationInboxProvider);

    // Sin navegador todavia (un mensaje que llega en el instante en que se
    // reconstruye el arbol) no se muestra: no puede tirar la app por no
    // encontrar donde dibujarse, y el aviso queda en el Centro.
    final overlay = widget.overlay();
    if (overlay == null || !overlay.mounted) return;
    showAppToastIn(
      overlay,
      message.title ?? 'Tienes un nuevo aviso del SENIAT',
      text: message.body,
      tone: AppToastTone.info,
      action: widget.canOpen()
          ? AppToastAction(
              label: 'Ver',
              onPressed: () => widget.onOpen(message),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
