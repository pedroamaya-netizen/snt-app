import 'package:seniat/core/push/push_message.dart';

/// Entrega de notificaciones push.
///
/// Existe como abstraccion por lo mismo que `PermissionService`: los tests la
/// sustituyen sin un dispositivo, y el resto de la app no conoce Firebase.
abstract interface class PushService {
  /// Token de este dispositivo para enviarle notificaciones, o `null` si no
  /// se pudo obtener (simulador de iOS, sin Google Play Services, sin red).
  ///
  /// No requiere el permiso de notificaciones: sin permiso el token existe
  /// igual, solo que el sistema no muestra lo que llega.
  Future<String?> token();

  /// Tokens nuevos. Firebase los rota por su cuenta (reinstalar, restaurar un
  /// backup, borrar datos de la app) y el anterior deja de funcionar.
  Stream<String> get tokenRefreshes;

  /// Mensajes que llegan con la app abierta y en primer plano.
  ///
  /// En ese caso el sistema **no** muestra nada, ni en Android ni en iOS: si
  /// la app no los muestra, se pierden.
  Stream<PushMessage> get foregroundMessages;

  /// Notificaciones que el usuario toco con la app en segundo plano.
  Stream<PushMessage> get openedMessages;

  /// La notificacion que abrio la app desde cerrada, o `null` si se abrio de
  /// otra forma. Se consume una sola vez.
  Future<PushMessage?> launchMessage();
}

/// Push deshabilitado: no hay token y no llega nada.
///
/// Es lo que se usa cuando Firebase no se pudo inicializar. La app tiene que
/// funcionar igual sin notificaciones; un error de configuracion de Firebase
/// no puede dejar a nadie sin poder entrar.
class DisabledPushService implements PushService {
  /// Crea el servicio.
  const DisabledPushService();

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();

  @override
  Stream<PushMessage> get foregroundMessages => const Stream.empty();

  @override
  Stream<PushMessage> get openedMessages => const Stream.empty();

  @override
  Future<PushMessage?> launchMessage() async => null;
}
