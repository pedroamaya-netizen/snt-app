import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';

/// En que grupo de fecha va un aviso en el Centro.
///
/// Sale de `createdAt` contra la fecha local del telefono: "Hoy" y "Ayer" son
/// dias de calendario de quien mira, no bloques de 24 horas.
enum NotificationPeriod {
  /// Se creo hoy.
  today('Hoy'),

  /// Se creo ayer.
  yesterday('Ayer'),

  /// En los ultimos siete dias, antes de ayer.
  thisWeek('Esta semana'),

  /// Hace mas de una semana.
  earlier('Anteriores');

  const NotificationPeriod(this.label);

  /// Titulo del grupo.
  final String label;

  /// Grupo de un aviso creado en [createdAt], visto en [now].
  static NotificationPeriod of(DateTime createdAt, DateTime now) =>
      switch (_daysBetween(createdAt, now)) {
        <= 0 => today,
        1 => yesterday,
        < 7 => thisWeek,
        _ => earlier,
      };
}

/// Cuando llego el aviso, en lenguaje natural ("Hace 2 h", "Ayer, 9:41").
String notificationTime(DateTime createdAt, DateTime now) {
  final local = createdAt.toLocal();
  final elapsed = now.difference(local);
  final hour = '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
  return switch (_daysBetween(createdAt, now)) {
    <= 0 when elapsed.inMinutes < 1 => 'Hace un momento',
    <= 0 when elapsed.inHours < 1 => 'Hace ${elapsed.inMinutes} min',
    <= 0 => 'Hace ${elapsed.inHours} h',
    1 => 'Ayer, $hour',
    < 7 => 'Hace ${_daysBetween(createdAt, now)} días',
    _ =>
      '${local.day.toString().padLeft(2, '0')}/'
          '${local.month.toString().padLeft(2, '0')}/${local.year}',
  };
}

/// Las categorias que el Centro ofrece como filtro, en el orden del diseño
/// (`CATEGORIAS_NOTIF` del prototipo v3).
///
/// Sin «Facturación», que la app no tiene, ni «Consultas», que quedo fuera de
/// esta entrega (2026-11-17). Las demas categorias del backend se ven en la
/// lista, sin filtro propio: lo decidio Ezequiel el 2026-11-17.
const notificationFilterCategories = [
  'OBLIGACIONES',
  'SEGURIDAD',
  'EMPRESAS',
  'EDUCATIVO',
];

/// Nombre visible de una categoria del backend (`FISCALIZACION` →
/// "Fiscalización").
///
/// El catalogo es abierto: una categoria nueva se lee igual, sin acentos,
/// hasta que se agregue aqui.
String notificationCategoryLabel(String category) => switch (category) {
  'SEGURIDAD' => 'Seguridad',
  'DOCUMENTOS' => 'Documentos',
  'EMPRESAS' => 'Empresas',
  'OBLIGACIONES' => 'Obligaciones',
  // Fiscalizacion y consultas publicas no estan en la app (DECISIONES §1;
  // INI-39): si backend manda esas categorias, el aviso se lee igual, sin
  // nombrar algo que la app no ofrece.
  'FISCALIZACION' || 'CONSULTAS' => 'Aviso',
  'AYUDA' => 'Ayuda',
  'PAGOS' => 'Pagos',
  'OFICIALES' => 'Oficiales',
  'EDUCATIVO' => 'Educativo',
  _ => _sentence(category, fallback: 'Aviso'),
};

/// Icono de un aviso: el escudo para los de seguridad, como en el diseño;
/// para el resto, el de la clave `icon` del backend.
///
/// Va siempre sobre la pieza solida azul. El diseño del 14/12 pinta cada aviso
/// con el color de su tono, pero backend no manda el tono todavia
/// (APLICACION-84, punto 6): sin el, todos son informativos (Ezequiel,
/// 2026-12-14).
AppIconData notificationBadgeIcon(InboxNotification notification) =>
    notification.type == 'SEGURIDAD'
    ? LucideIcons.shield
    : notificationIcon(notification.icon);

/// Icono de la clave `icon` del backend, o el de por defecto si es `null` o
/// desconocida (lo que pide el contrato).
AppIconData notificationIcon(String? key) => switch (key) {
  'info' => LucideIcons.info,
  _ => LucideIcons.bell,
};

String _sentence(String code, {required String fallback}) {
  final words = code.trim().toLowerCase().replaceAll('_', ' ');
  if (words.isEmpty) return fallback;
  return words[0].toUpperCase() + words.substring(1);
}

/// Dias de calendario locales entre [from] y [to].
int _daysBetween(DateTime from, DateTime to) {
  final a = from.toLocal();
  final b = to.toLocal();
  return DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}
