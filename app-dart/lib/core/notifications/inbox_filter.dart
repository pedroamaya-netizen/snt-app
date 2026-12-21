import 'package:flutter/foundation.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';

/// Filtros de la bandeja: los de `GET /api/notifications` (`unread`,
/// `category`, `q`), que el servidor aplica **antes** de paginar.
///
/// Es la clave de la lista en el Centro: cambiar un filtro pide otra bandeja,
/// no filtra la que ya se cargo (con paginacion, filtrar en el telefono solo
/// veria las paginas que ya llegaron).
@immutable
class InboxFilter {
  /// Crea el filtro. Sin argumentos no filtra nada.
  const InboxFilter({this.unreadOnly = false, this.category, this.query = ''});

  /// Sin filtros.
  static const none = InboxFilter();

  /// Largo maximo de [query]: el servicio responde 400 con mas de 100.
  static const maxQueryLength = 100;

  /// Solo las no vistas («Sin leer»).
  final bool unreadOnly;

  /// Codigo de categoria del backend (`EMPRESAS`), o `null` para todas.
  final String? category;

  /// Texto del buscador, tal como lo escribio la persona.
  final String query;

  /// [query] como lo recibe el servicio: recortado y a lo sumo
  /// [maxQueryLength] caracteres; `null` si queda en blanco.
  String? get normalizedQuery {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length > maxQueryLength
        ? trimmed.substring(0, maxQueryLength)
        : trimmed;
  }

  /// `true` si no filtra nada.
  bool get isEmpty =>
      !unreadOnly && category == null && normalizedQuery == null;

  /// Si [notification] entraria en esta bandeja.
  ///
  /// Sirve para decidir si un aviso que llega por el stream se muestra en la
  /// lista abierta. Imita al servidor: subcadena sin distinguir mayusculas en
  /// titulo o descripcion, **sin** ignorar acentos.
  bool matches(InboxNotification notification) {
    if (unreadOnly && notification.isRead) return false;
    if (category != null && notification.category != category) return false;
    final q = normalizedQuery?.toLowerCase();
    if (q == null) return true;
    return notification.title.toLowerCase().contains(q) ||
        notification.description.toLowerCase().contains(q);
  }

  /// Copia con lo indicado cambiado. [category] se pasa como funcion para
  /// poder volver a `null`.
  InboxFilter copyWith({
    bool? unreadOnly,
    String? Function()? category,
    String? query,
  }) => InboxFilter(
    unreadOnly: unreadOnly ?? this.unreadOnly,
    category: category == null ? this.category : category(),
    query: query ?? this.query,
  );

  @override
  bool operator ==(Object other) =>
      other is InboxFilter &&
      other.unreadOnly == unreadOnly &&
      other.category == category &&
      other.normalizedQuery == normalizedQuery;

  @override
  int get hashCode => Object.hash(unreadOnly, category, normalizedQuery);

  @override
  String toString() =>
      'InboxFilter(unreadOnly: $unreadOnly, category: $category, '
      'query: $normalizedQuery)';
}
