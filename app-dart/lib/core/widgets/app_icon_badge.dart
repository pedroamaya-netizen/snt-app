import 'package:flutter/material.dart';
import 'package:seniat/core/format/person_initials.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Cuadrado redondeado con un icono adentro.
///
/// Es el elemento que mas se repite en el flujo de activacion: aparece en las
/// tarjetas de opcion, en las filas del checklist, en los encabezados y en el
/// resumen final. Centralizarlo evita que cada pantalla resuelva a mano el
/// mismo cuadrado con un radio distinto.
///
/// El color **no** tiene default a proposito: cada uso del diseno le asigna un
/// significado (azul identidad, verde documentos, naranja domicilio), y un
/// default invitaria a dejarlo sin pensar.
class AppIconBadge extends StatelessWidget {
  /// Crea el badge.
  const AppIconBadge({
    required this.icon,
    required this.background,
    required this.foreground,
    super.key,
    this.size = 44,
    this.borderRadius,
  });

  /// Badge sobre fondo azul, con el blanco translucido del diseno.
  ///
  /// Se usa en los encabezados con gradiente, donde un fondo solido cortaria
  /// el degradado en un rectangulo visible.
  const AppIconBadge.onDark({
    required this.icon,
    super.key,
    this.size = 48,
    this.borderRadius,
  }) : background = AppColors.onDarkSurface,
       foreground = AppColors.textOnDark;

  /// Icono a dibujar.
  final AppIconData icon;

  /// Color de fondo del cuadrado.
  final Color background;

  /// Color del icono.
  final Color foreground;

  /// Lado del cuadrado, en pixeles logicos.
  final double size;

  /// Radio de las esquinas. Por defecto, proporcional a [size].
  ///
  /// Se calcula y no se fija: un radio constante hace que un badge chico se vea
  /// casi cuadrado y uno grande casi circular.
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(
          borderRadius ?? size * 0.3,
        ),
      ),
      child: Center(
        child: AppIcon(
          icon,
          color: foreground,
          size: size * 0.5,
          strokeWidth: 1.8,
        ),
      ),
    );
  }
}

/// Circulo con las iniciales de una persona.
///
/// Lo usan la tarjeta de identidad (azul solido) y las filas de personas de
/// la empresa ([AppInitialsAvatar.soft], el `Avatar` de `empresa.tsx`).
class AppInitialsAvatar extends StatelessWidget {
  /// Crea el avatar a partir del nombre completo.
  const AppInitialsAvatar({
    required this.fullName,
    super.key,
    this.size = 52,
    this.background = AppColors.navy,
    this.foreground = AppColors.textOnDark,
  });

  /// La version suave de las filas de personas: 40 px, fondo `marca-50` e
  /// iniciales en `marca-700`, como el diseno (PJ-38).
  const AppInitialsAvatar.soft({required this.fullName, super.key})
    : size = 40,
      background = AppColors.brand50,
      foreground = AppColors.brand700;

  /// Nombre completo. De aca salen las iniciales.
  final String fullName;

  /// Diametro del circulo.
  final double size;

  /// Color del avatar. El perfil personal usa azul y SAREN usa verde.
  final Color background;

  /// Color de las iniciales.
  final Color foreground;

  /// Primer nombre y primer apellido: la regla de [personInitials].
  String get initials => personInitials(fullName);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      // Se excluye de la semantica: el nombre completo esta escrito al lado, y
      // un lector de pantalla leyendo "M S" antes no aporta nada.
      child: ExcludeSemantics(
        // Sin escalar, como `CompanyAvatar`: con la letra al 160 % las
        // iniciales se saldrian del circulo, que tiene tamano fijo.
        child: Text(
          initials,
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: foreground,
            fontSize: size * 0.34 - 1,
          ),
        ),
      ),
    );
  }
}

/// Pastilla de texto corto sobre fondo tintado.
///
/// El diseno la usa para la duracion estimada ("~8 min"), para el recordatorio
/// del usuario conservado, para las garantias del login ("Conexión protegida")
/// y para los sellos del Inicio ("SAIME", "28/07").
///
/// El [icon] es opcional porque no todas califican lo mismo: "~8 min" se
/// entiende sola, mientras que "Conexión protegida" apoya en un candado. Cuando
/// va con icono, la pastilla se vuelve circular ([AppRadius.pill]): es la forma
/// que tiene en el comp y la que evita que el glifo quede pegado a una esquina.
class AppChip extends StatelessWidget {
  /// Crea la pastilla.
  const AppChip({
    required this.label,
    super.key,
    this.icon,
    this.background = AppColors.chipSurface,
    this.foreground = AppColors.textPrimary,
  });

  /// Pastilla apoyada **sobre** el gradiente azul.
  ///
  /// Existe como constructor y no como dos colores pasados a mano porque es el
  /// caso que mas se repite —los chips del login, el chip de perfil y los
  /// sellos del hero del Inicio— y cada uso a mano es una oportunidad de elegir
  /// un blanco distinto.
  const AppChip.onDark({
    required this.label,
    super.key,
    this.icon,
  }) : background = AppColors.onDarkSurface,
       foreground = AppColors.textOnDark;

  /// Texto.
  final String label;

  /// Icono opcional a la izquierda del texto.
  final AppIconData? icon;

  /// Color de fondo.
  final Color background;

  /// Color del texto y del icono.
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: foreground,
      fontWeight: FontWeight.w600,
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: icon == null ? AppSpacing.xs : AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(
          icon == null ? AppRadius.sm : AppRadius.pill,
        ),
      ),
      child: icon == null
          ? Text(label, style: style)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(icon!, size: 13, color: foreground),
                const SizedBox(width: AppSpacing.xxs),
                // Flexible y no Text pelado: dentro de un Wrap angosto la
                // pastilla se encoge y el texto tiene que poder envolver en vez
                // de desbordar.
                Flexible(child: Text(label, style: style)),
              ],
            ),
    );
  }
}
