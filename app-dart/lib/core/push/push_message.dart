import 'package:freezed_annotation/freezed_annotation.dart';

part 'push_message.freezed.dart';

/// Una notificacion push, reducida a lo que la app usa.
///
/// Es un tipo propio y no el `RemoteMessage` de Firebase para que el router y
/// las pantallas no dependan de `firebase_messaging`, y para que los tests
/// puedan fabricar mensajes sin el plugin.
///
/// Todos los campos son opcionales a proposito: un mensaje de prueba enviado
/// desde la consola de Firebase no trae `notificationId`, y uno de solo datos
/// no trae titulo. La app tiene que saber que hacer con cualquiera de ellos.
@freezed
abstract class PushMessage with _$PushMessage {
  /// Crea el mensaje.
  const factory PushMessage({
    /// Id del aviso del Centro al que se refiere, o `null` si no apunta a
    /// ninguno. Viaja en el `data` del mensaje con la clave
    /// [PushMessage.idKey].
    String? notificationId,

    /// Titulo visible.
    String? title,

    /// Cuerpo visible.
    String? body,
  }) = _PushMessage;

  /// Clave del `data` del mensaje donde el backend manda el id del aviso.
  ///
  /// Es parte del contrato con el backend: cambiarla aca sin cambiarla alla
  /// hace que tocar una notificacion abra el Centro en vez del aviso.
  static const idKey = 'notificationId';
}
