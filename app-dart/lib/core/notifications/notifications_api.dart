import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'notifications_api.g.dart';

/// Cliente REST de la bandeja de notificaciones (`notifications-service`, por
/// el gateway). Contrato: `docs/notificaciones-mobile.md`.
///
/// La bandeja es la del token: la de la persona, o la compartida de la empresa
/// con un token de `signin-switch`. Las respuestas con cuerpo llegan como JSON
/// crudo (`dynamic`) y las lee `ApiNotificationsSource`; con
/// `Map<String, dynamic>` retrofit_generator 10 emite codigo que no compila.
///
/// El stream (`GET /api/notifications/stream`) no va por aqui: retrofit no
/// sabe leer una respuesta que no termina. Lo abre `NotificationsStream`.
@RestApi()
abstract class NotificationsApi {
  /// Crea el cliente sobre [dio].
  factory NotificationsApi(Dio dio, {String? baseUrl}) = _NotificationsApi;

  /// Una pagina de la bandeja, de la mas nueva a la mas vieja. Arreglo, puede
  /// venir vacio. [category] admite varios codigos separados por coma.
  @GET('/api/notifications')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> list({
    @Query('page') required int page,
    @Query('size') required int size,
    @Query('unread') bool? unread,
    @Query('category') String? category,
    @Query('q') String? query,
  });

  /// `{"count": n}`: todas las no vistas, sin filtros.
  @GET('/api/notifications/unread-count')
  Future<dynamic> unreadCount();

  /// Marca una como vista. Idempotente; 404 si no existe o es de otro dueño.
  @PATCH('/api/notifications/{id}/viewed')
  Future<void> markViewed(@Path('id') String id);

  /// Marca todas como vistas.
  @PATCH('/api/notifications/viewed')
  Future<void> markAllViewed();
}
