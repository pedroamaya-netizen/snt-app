import 'package:seniat/core/notifications/inbox_notification.dart';

/// Un elemento de `GET /api/notifications` (y del `data` de cada evento
/// `notification` del stream), con los nombres del JSON.
///
/// Escrito a mano y estricto: un campo obligatorio que falta o cambia de tipo
/// lanza [FormatException], y la fuente lo convierte en un error de contrato.
/// Mostrar un aviso a medias seria peor que decir que no se pudo cargar. Los
/// cuatro campos nuevos (`category`, `target`, `detail`, `source`) son
/// opcionales: el mock de auth-service que responde mientras no se despliega
/// `notifications-service` no los trae.
class NotificationDto {
  /// Crea el DTO.
  const NotificationDto({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.createdAt,
    this.icon,
    this.viewedAt,
    this.category,
    this.target,
    this.detail,
    this.source,
  });

  /// Lee un elemento del arreglo.
  factory NotificationDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('La notificación no es un objeto.');
    }
    return NotificationDto(
      id: switch (json['id']) {
        final int id => id,
        _ => throw const FormatException('`id` no es un entero.'),
      },
      title: _string(json, 'title'),
      description: _string(json, 'description'),
      type: _string(json, 'type'),
      icon: _optionalString(json, 'icon'),
      createdAt: _string(json, 'createdAt'),
      viewedAt: _optionalString(json, 'viewedAt'),
      category: _optionalString(json, 'category'),
      target: _optionalString(json, 'target'),
      detail: _optionalString(json, 'detail'),
      source: _optionalString(json, 'source'),
    );
  }

  /// Identificador (`long`).
  final int id;

  /// Titular.
  final String title;

  /// Texto.
  final String description;

  /// Tipo, valor abierto (`INFORMATIVA`, `SOLICITUD`...).
  final String type;

  /// Clave del icono, o `null`.
  final String? icon;

  /// Instante de creacion, ISO-8601 UTC.
  final String createdAt;

  /// Instante en que se vio, ISO-8601 UTC, o `null` si no se ha leido.
  final String? viewedAt;

  /// Categoria, catalogo abierto, o `null`.
  final String? category;

  /// Pantalla destino, vocabulario abierto, o `null`.
  final String? target;

  /// Texto del detalle, o `null`.
  final String? detail;

  /// Origen, catalogo abierto, o `null`.
  final String? source;

  /// Lo convierte en el aviso del dominio.
  InboxNotification toEntity() => InboxNotification(
    id: '$id',
    title: title,
    description: description,
    type: type,
    icon: icon,
    createdAt: _instant(createdAt, 'createdAt'),
    viewedAt: viewedAt == null ? null : _instant(viewedAt!, 'viewedAt'),
    category: _blankToNull(category),
    target: _blankToNull(target),
    detail: _blankToNull(detail),
    source: _blankToNull(source),
  );

  static String? _blankToNull(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();

  static String _string(Map<String, dynamic> json, String key) =>
      switch (json[key]) {
        final String value => value,
        _ => throw FormatException('`$key` no es un texto.'),
      };

  static String? _optionalString(Map<String, dynamic> json, String key) =>
      switch (json[key]) {
        null => null,
        final String value => value,
        _ => throw FormatException('`$key` no es un texto.'),
      };

  static DateTime _instant(String value, String key) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw FormatException('`$key` no es una fecha ISO-8601.', value);
    }
    return parsed.toUtc();
  }
}
