import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/notifications/notification_dto.dart';
import 'package:seniat/core/notifications/notifications_api.dart';

/// La bandeja del titular de la sesion. **Nunca lanza.**
abstract interface class NotificationsSource {
  /// Avisos por pagina.
  static const pageSize = 20;

  /// La pagina [page] (desde 0) de la bandeja con [filter], mas nuevos
  /// primero. Una pagina con menos de [size] avisos es la ultima.
  Future<Result<List<InboxNotification>>> page(
    InboxFilter filter, {
    required int page,
    int size = pageSize,
  });

  /// Cuantos avisos quedan sin ver, sin filtros.
  Future<Result<int>> unreadCount();

  /// Marca como visto el aviso [id].
  Future<Result<void>> markViewed(String id);

  /// Marca como vistos todos los avisos.
  Future<Result<void>> markAllViewed();
}

/// [NotificationsSource] contra `notifications-service`.
///
/// No guarda nada: las respuestas llegan con `Cache-Control: no-store` porque
/// son datos personales, y no se persisten en el dispositivo.
class ApiNotificationsSource implements NotificationsSource {
  /// Crea la fuente sobre [_api].
  const ApiNotificationsSource(this._api);

  final NotificationsApi _api;

  @override
  Future<Result<List<InboxNotification>>> page(
    InboxFilter filter, {
    required int page,
    int size = NotificationsSource.pageSize,
  }) => _guard(() async {
    final json = await _api.list(
      page: page,
      size: size,
      unread: filter.unreadOnly ? true : null,
      category: filter.category,
      query: filter.normalizedQuery,
    );
    if (json is! List) {
      throw const FormatException('La respuesta no es un arreglo.');
    }
    // El servicio ya las ordena; se reordena igual porque el mock de
    // auth-service, que responde hasta el despliegue, no lo promete.
    final notifications = [
      for (final item in json) NotificationDto.fromJson(item).toEntity(),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(notifications);
  });

  @override
  Future<Result<int>> unreadCount() => _guard(() async {
    return switch (await _api.unreadCount()) {
      {'count': final int count} when count >= 0 => count,
      _ => throw const FormatException('`count` no es un entero.'),
    };
  });

  @override
  Future<Result<void>> markViewed(String id) =>
      _guard(() => _api.markViewed(id));

  @override
  Future<Result<void>> markAllViewed() => _guard(_api.markAllViewed);

  static Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// [NotificationsSource] del modo `USE_FAKE_AUTH`: sin avisos.
///
/// Con el login falso no hay un token que el backend acepte, y pedir la
/// bandeja real terminaria en un 401 que cierra la sesion. Tampoco se inventan
/// avisos: el Centro muestra su estado vacio.
class EmptyNotificationsSource implements NotificationsSource {
  /// Crea la fuente.
  const EmptyNotificationsSource();

  @override
  Future<Result<List<InboxNotification>>> page(
    InboxFilter filter, {
    required int page,
    int size = NotificationsSource.pageSize,
  }) async => const Success(<InboxNotification>[]);

  @override
  Future<Result<int>> unreadCount() async => const Success(0);

  @override
  Future<Result<void>> markViewed(String id) async => const Success(null);

  @override
  Future<Result<void>> markAllViewed() async => const Success(null);
}
