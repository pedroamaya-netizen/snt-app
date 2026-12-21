import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/notifications/notifications_source.dart';

/// Un aviso con la forma del contrato de `notifications-service`.
InboxNotification inboxNotification({
  String id = '1',
  String title = 'Bienvenido al nuevo SENIAT',
  String description = 'Le damos la bienvenida al nuevo portal del SENIAT.',
  String type = 'INFORMATIVA',
  String? icon = 'info',
  DateTime? createdAt,
  DateTime? viewedAt,
  String? category,
  String? target,
  String? detail,
  String? source,
}) => InboxNotification(
  id: id,
  title: title,
  description: description,
  type: type,
  icon: icon,
  createdAt: createdAt ?? DateTime.utc(2026, 11, 14, 12),
  viewedAt: viewedAt,
  category: category,
  target: target,
  detail: detail,
  source: source,
);

/// [NotificationsSource] en memoria que se porta como el servicio: filtra
/// con [InboxFilter.matches], pagina, cuenta los no vistos y los marca.
/// Registra cada llamada para verificar recargas.
class FakeNotificationsSource implements NotificationsSource {
  /// Crea la fuente.
  FakeNotificationsSource([List<InboxNotification> items = const []])
    : items = [...items];

  /// La bandeja, mas nuevos primero.
  List<InboxNotification> items;

  /// Si no es `null`, las paginas fallan con esto.
  Failure? failure;

  /// Si no es `null`, el contador falla con esto.
  Failure? countFailure;

  /// Si no es `null`, marcar falla con esto.
  Failure? markFailure;

  /// Las paginas pedidas, en orden.
  final List<({InboxFilter filter, int page})> pages = [];

  /// Cuantas veces se pidio el contador.
  int countCalls = 0;

  /// Los avisos marcados uno a uno, en orden.
  final List<String> viewed = [];

  /// Cuantas veces se marco todo.
  int markAllCalls = 0;

  /// Cuantas paginas se pidieron.
  int get calls => pages.length;

  @override
  Future<Result<List<InboxNotification>>> page(
    InboxFilter filter, {
    required int page,
    int size = NotificationsSource.pageSize,
  }) async {
    pages.add((filter: filter, page: page));
    final failure = this.failure;
    if (failure != null) return Error(failure);
    final matching = items.where(filter.matches).toList();
    return Success(matching.skip(page * size).take(size).toList());
  }

  @override
  Future<Result<int>> unreadCount() async {
    countCalls++;
    final failure = countFailure;
    if (failure != null) return Error(failure);
    return Success(items.where((n) => !n.isRead).length);
  }

  @override
  Future<Result<void>> markViewed(String id) async {
    viewed.add(id);
    final failure = markFailure;
    if (failure != null) return Error(failure);
    final now = DateTime.utc(2026, 11, 14, 15);
    items = items
        .map((n) => n.id == id ? n.copyWith(viewedAt: n.viewedAt ?? now) : n)
        .toList();
    return const Success(null);
  }

  @override
  Future<Result<void>> markAllViewed() async {
    markAllCalls++;
    final failure = markFailure;
    if (failure != null) return Error(failure);
    final now = DateTime.utc(2026, 11, 14, 15);
    items = [for (final n in items) n.copyWith(viewedAt: n.viewedAt ?? now)];
    return const Success(null);
  }
}
