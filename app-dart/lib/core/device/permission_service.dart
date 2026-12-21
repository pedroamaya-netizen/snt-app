import 'package:permission_handler/permission_handler.dart';

/// Como termino un pedido de permiso.
///
/// Se colapsan los estados de `permission_handler` a los tres desenlaces que
/// cambian lo que la UI tiene que hacer. `restricted` y `permanentlyDenied` se
/// mantienen separados de `denied` porque en esos dos casos **volver a pedir no
/// hace nada**: el sistema ya no muestra el dialogo, y una pantalla que insista
/// deja al usuario tocando un boton muerto.
enum PermissionOutcome {
  /// Concedido. Se puede seguir.
  granted,

  /// Denegado esta vez. Tiene sentido volver a pedirlo.
  denied,

  /// Denegado para siempre, o bloqueado por politica del dispositivo. La unica
  /// salida es que el usuario lo habilite desde los Ajustes del sistema.
  permanentlyDenied,
}

/// Pide los permisos del sistema que necesita el flujo de activacion.
///
/// Existe como abstraccion y no como llamadas sueltas a `permission_handler`
/// por dos razones: los tests pueden sustituirla sin un dispositivo, y la
/// decision de que hacer ante un permiso denegado para siempre queda en un solo
/// lugar en vez de repetirse en las tres pantallas que usan la camara.
abstract interface class PermissionService {
  /// Pide el permiso de camara.
  Future<PermissionOutcome> requestCamera();

  /// Pide el permiso de notificaciones.
  ///
  /// En Android 13+ y en iOS abre el dialogo del sistema. En Android 12 y
  /// anteriores el permiso no existe y `permission_handler` devuelve
  /// [PermissionOutcome.granted] sin mostrar nada, y es el resultado correcto:
  /// ahi las notificaciones estan permitidas por defecto.
  Future<PermissionOutcome> requestNotifications();

  /// Estado actual del permiso de notificaciones, **sin pedirlo**.
  ///
  /// [PermissionOutcome.denied] quiere decir que el sistema todavia mostraria
  /// el dialogo. En iOS eso es "nunca se pidio en esta instalacion": iOS
  /// reporta como bloqueado un permiso que el usuario rechazo.
  Future<PermissionOutcome> notificationStatus();

  /// Pide el permiso de galeria.
  ///
  /// En Android moderno esto normalmente devuelve [PermissionOutcome.granted]
  /// sin mostrar dialogo: `image_picker` usa el Photo Picker del sistema, que
  /// no necesita permiso. Se consulta igual para que iOS y las versiones
  /// viejas de Android sigan el mismo camino en el codigo.
  Future<PermissionOutcome> requestPhotos();

  /// Abre la pantalla de Ajustes de la app.
  ///
  /// Devuelve si se pudo abrir. Es la unica salida cuando el permiso quedo en
  /// [PermissionOutcome.permanentlyDenied].
  Future<bool> openSystemSettings();
}

/// Implementacion sobre `permission_handler`.
class PlatformPermissionService implements PermissionService {
  /// Crea el servicio.
  const PlatformPermissionService();

  @override
  Future<PermissionOutcome> requestCamera() => _request(Permission.camera);

  @override
  Future<PermissionOutcome> requestPhotos() => _request(Permission.photos);

  @override
  Future<PermissionOutcome> requestNotifications() =>
      _request(Permission.notification);

  @override
  Future<PermissionOutcome> notificationStatus() async =>
      _outcomeOf(await Permission.notification.status);

  @override
  Future<bool> openSystemSettings() => openAppSettings();

  Future<PermissionOutcome> _request(Permission permission) async =>
      _outcomeOf(await permission.request());

  PermissionOutcome _outcomeOf(PermissionStatus status) {
    return switch (status) {
      // `limited` es el "acceso a fotos seleccionadas" de iOS: el usuario
      // eligio compartir algunas imagenes. Para adjuntar una cedula alcanza,
      // asi que cuenta como concedido y no como una negativa.
      PermissionStatus.granted ||
      PermissionStatus.limited ||
      PermissionStatus.provisional => PermissionOutcome.granted,
      PermissionStatus.permanentlyDenied ||
      PermissionStatus.restricted => PermissionOutcome.permanentlyDenied,
      PermissionStatus.denied => PermissionOutcome.denied,
    };
  }
}
