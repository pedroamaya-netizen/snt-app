import 'package:freezed_annotation/freezed_annotation.dart';

part 'inbox_notification.freezed.dart';

/// Un aviso del Centro de notificaciones, tal como lo entrega
/// `GET /api/notifications`.
///
/// Vive en `core` y no en la feature porque lo leen tres lugares: el Centro,
/// la campana del Inicio (que cuenta los no leidos) y el listener de push (que
/// recarga la lista). Una feature no puede importar otra.
///
/// Solo trae lo que el backend manda (`notifications-service`, contrato de
/// `docs/notificaciones-mobile.md`). `type`, `category`, `target` y `source`
/// son catalogos **abiertos**: pueden ganar valores sin aviso, asi que viajan
/// como texto crudo y la presentacion decide como mostrar uno desconocido.
@freezed
abstract class InboxNotification with _$InboxNotification {
  /// Crea el aviso.
  const factory InboxNotification({
    /// Identificador del backend (un `long`), como texto: es lo que viaja en
    /// el `notificationId` de un push y en la URL del Centro.
    required String id,

    /// Titular, hasta 150 caracteres.
    required String title,

    /// Texto del aviso, hasta 1000 caracteres.
    required String description,

    /// Tipo crudo del backend (`INFORMATIVA`, `SOLICITUD`, `SEGURIDAD`,
    /// `OFICIAL`). Uno desconocido se muestra como informativo.
    required String type,

    /// Cuando se creo, en UTC.
    required DateTime createdAt,

    /// Clave del icono (`info`), o `null`. Una clave desconocida usa el
    /// icono por defecto.
    String? icon,

    /// Cuando se vio, en UTC, o `null` si no se ha leido.
    DateTime? viewedAt,

    /// Categoria cruda (`EMPRESAS`, `SEGURIDAD`...), o `null` si el backend
    /// no la manda (el mock viejo de auth-service no la tenia).
    String? category,

    /// Codigo de la pantalla a la que lleva (`COMPANY_ACCESS_REQUESTS`), o
    /// `null` si no lleva a ninguna. Uno desconocido se ignora.
    String? target,

    /// Texto extra para el detalle, hasta 250 bytes, o `null`.
    String? detail,

    /// Origen crudo (`SENIAT_DIGITAL`, `SEGURIDAD_SENIAT`), o `null`. El texto
    /// visible lo pone la app.
    String? source,
  }) = _InboxNotification;

  const InboxNotification._();

  /// `true` si ya se leyo.
  bool get isRead => viewedAt != null;
}
