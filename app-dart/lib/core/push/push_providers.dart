import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/push/firebase_push_service.dart';
import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_service.dart';

part 'push_providers.g.dart';

/// Servicio de push.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— devuelve [DisabledPushService] en vez de lanzar: sin push la
/// app sigue funcionando, y los tests que montan la app no necesitan Firebase.
@Riverpod(keepAlive: true)
PushService pushService(Ref ref) => Firebase.apps.isEmpty
    ? const DisabledPushService()
    : FirebasePushService(FirebaseMessaging.instance);

/// La notificacion que abrio la app desde cerrada, hasta que el router la use.
///
/// `bootstrap()` la carga antes del primer frame, pero el router recien puede
/// abrirla cuando el splash termina de decidir a donde va el usuario: antes no
/// se sabe si hay sesion. Por eso se guarda aca y no se navega al leerla.
@Riverpod(keepAlive: true)
class PushLaunch extends _$PushLaunch {
  /// Sin notificacion hasta que `bootstrap()` la cargue.
  @override
  PushMessage? build() => null;

  /// Guarda la notificacion de arranque.
  //
  // Metodo y no setter: un setter sin getter rompe
  // avoid_setters_without_getters, y un getter duplicaria `state`.
  // ignore: use_setters_to_change_properties, ver el comentario de arriba.
  void hold(PushMessage? message) => state = message;

  /// Devuelve la notificacion pendiente y la olvida: se abre una sola vez.
  PushMessage? take() {
    final message = state;
    state = null;
    return message;
  }
}
