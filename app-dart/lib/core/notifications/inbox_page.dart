import 'package:flutter/foundation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';

/// Lo que el Centro tiene cargado de una bandeja paginada.
///
/// Escrita a mano y no con freezed: tiene una lista (ver CLAUDE.md, trampa de
/// freezed 3.2.5 con colecciones).
@immutable
class InboxPage {
  /// Crea el estado.
  const InboxPage({
    required this.items,
    required this.nextPage,
    required this.hasMore,
    this.loadingMore = false,
    this.moreError,
  });

  /// Los avisos cargados, mas nuevos primero y sin repetidos.
  final List<InboxNotification> items;

  /// Siguiente pagina a pedir.
  final int nextPage;

  /// Si puede haber mas: la ultima pagina vino llena. La lista no trae total,
  /// asi que la unica forma de saber que se acabo es una pagina incompleta.
  final bool hasMore;

  /// Si se esta pidiendo la siguiente pagina.
  final bool loadingMore;

  /// Por que fallo la ultima pagina pedida, o `null`. Lo ya cargado se sigue
  /// viendo.
  final Failure? moreError;

  /// Copia con lo indicado cambiado. [moreError] se pasa como funcion para
  /// poder volver a `null`.
  InboxPage copyWith({
    List<InboxNotification>? items,
    int? nextPage,
    bool? hasMore,
    bool? loadingMore,
    Failure? Function()? moreError,
  }) => InboxPage(
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: moreError == null ? this.moreError : moreError(),
  );

  @override
  bool operator ==(Object other) =>
      other is InboxPage &&
      listEquals(other.items, items) &&
      other.nextPage == nextPage &&
      other.hasMore == hasMore &&
      other.loadingMore == loadingMore &&
      other.moreError == moreError;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(items),
    nextPage,
    hasMore,
    loadingMore,
    moreError,
  );
}
