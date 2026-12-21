import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';

/// Los tipos de aviso que el usuario elige recibir en el telefono: los cuatro
/// interruptores de Preferencias del diseno del 21/11 (INI-32).
///
/// Es un enum y no una lista de datos porque el conjunto lo define el producto,
/// no el backend: agregar una categoria es una decision de diseno que ademas
/// necesita su texto y su icono. Si algun dia las categorias llegan por API,
/// esto pasa a ser una entity y el enum queda como fallback.
///
/// El nombre del enum es lo que se persiste (ver `AppPreferences`): renombrar
/// un valor invalida la preferencia guardada de ese usuario, asi que si hay que
/// renombrarlo, se mantiene el nombre viejo en la persistencia. Hasta el
/// 2026-11-23 existia `education`; ahora va dentro de [campaigns] y un
/// `education` guardado se ignora.
///
/// El alta (`NotificationSetupScreen`) muestra otra lista, de cinco, que es
/// solo informativa: no se elige nada ahi.
enum NotificationCategory {
  /// Fechas limite y recordatorios fiscales.
  obligations,

  /// Actividad inusual, accesos nuevos y cambios de clave.
  security,

  /// Resoluciones, providencias y notificaciones del SENIAT.
  official,

  /// Guias, calendarios, incentivos y novedades fiscales.
  campaigns;

  /// Titulo que ve el usuario.
  String get title => switch (this) {
    NotificationCategory.obligations => 'Obligaciones y vencimientos',
    NotificationCategory.security => 'Seguridad de la cuenta',
    NotificationCategory.official => 'Comunicaciones oficiales',
    NotificationCategory.campaigns => 'Campañas informativas y educativas',
  };

  /// Que incluye la categoria, en una linea.
  String get description => switch (this) {
    NotificationCategory.obligations =>
      'Fechas límite, recordatorios y alertas fiscales',
    NotificationCategory.security =>
      'Actividad inusual, nuevos accesos y cambios de clave',
    NotificationCategory.official =>
      'Resoluciones, providencias y notificaciones del SENIAT',
    NotificationCategory.campaigns =>
      'Guías, calendarios, incentivos y novedades fiscales',
  };

  /// Icono del badge.
  AppIconData get icon => switch (this) {
    NotificationCategory.obligations => LucideIcons.triangleAlert,
    NotificationCategory.security => LucideIcons.shield,
    NotificationCategory.official => LucideIcons.fileText,
    NotificationCategory.campaigns => LucideIcons.bookOpen,
  };

  /// Todas las categorias, por nombre: lo que guarda «Activar
  /// notificaciones» (DECISIONES §8, todas encendidas de inicio; INI-30).
  static Set<String> get allNames => {for (final c in values) c.name};
}
