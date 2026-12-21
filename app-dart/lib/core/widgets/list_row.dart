import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Tonos de la pieza de icono: los de `PiezaIcono` del kit v3.
enum IconTone {
  /// Azul de marca.
  brand(
    AppColors.brand50,
    AppColors.brand700,
    AppColors.brand900,
    AppColors.surfaceWhite,
  ),

  /// Verde de exito.
  success(
    AppColors.successSurface,
    AppColors.success,
    AppColors.green700,
    AppColors.surfaceWhite,
  ),

  /// Amarillo de aviso. Solida, el icono va oscuro: blanco no se leeria.
  warning(
    AppColors.warningSurface,
    AppColors.warningIcon,
    AppColors.yellow,
    AppColors.brand950,
  ),

  /// Rojo de error.
  error(
    AppColors.errorSurface,
    AppColors.error,
    AppColors.red600,
    AppColors.surfaceWhite,
  ),

  /// Gris neutro.
  neutral(
    AppColors.neutral100,
    AppColors.neutral600,
    AppColors.neutral600,
    AppColors.surfaceWhite,
  );

  const IconTone(
    this.surface,
    this.foreground,
    this.solidSurface,
    this.solidForeground,
  );

  /// Fondo de la pieza.
  final Color surface;

  /// Color del icono.
  final Color foreground;

  /// Fondo de la pieza solida: la de las alertas y los avisos del portal.
  final Color solidSurface;

  /// Color del icono sobre la pieza solida.
  final Color solidForeground;
}

/// Icono sobre su pieza de color: la `PiezaIcono` del kit v3.
class IconTile extends StatelessWidget {
  /// Crea la pieza.
  const IconTile({
    required this.icon,
    super.key,
    this.tone = IconTone.brand,
    this.size = 40,
    this.solid = false,
  });

  /// Icono.
  final AppIconData icon;

  /// Tono de la pieza.
  final IconTone tone;

  /// Lado de la pieza. El icono mide la mitad.
  final double size;

  /// Pieza de color solido con el icono claro (`PiezaIcono solida`, diseno
  /// 14/12), como las de las alertas y las notificaciones.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: solid ? tone.solidSurface : tone.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: AppIcon(
        icon,
        size: (size / 2).roundToDouble(),
        color: solid ? tone.solidForeground : tone.foreground,
      ),
    );
  }
}

/// Fila de lista: la `Fila` del kit v3.
///
/// Pieza de icono, titulo, descripcion y un final (por defecto el chevron
/// cuando la fila se puede tocar). Sola lleva su propia tarjeta con borde;
/// dentro de un [GroupedList] va sin borde.
class ListRow extends StatelessWidget {
  /// Crea la fila.
  const ListRow({
    required this.title,
    super.key,
    this.icon,
    this.leading,
    this.tone,
    this.badge,
    this.description,
    this.trailing,
    this.onTap,
    this.bordered = true,
  });

  /// Titulo.
  final String title;

  /// Icono de la pieza, si lleva.
  final AppIconData? icon;

  /// Pieza propia en lugar del icono, como el avatar con iniciales de una
  /// persona. Gana sobre [icon].
  final Widget? leading;

  /// Tono de la pieza. Por defecto, el de marca.
  final IconTone? tone;

  /// Marca en su propia linea, bajo el titulo: junto a el lo partia en
  /// pantallas angostas.
  final Widget? badge;

  /// Bajada.
  final String? description;

  /// Lo que va al final. Sin el, una fila tocable lleva el chevron.
  final Widget? trailing;

  /// Accion. Sin ella la fila no es un boton.
  final VoidCallback? onTap;

  /// `true` si la fila lleva su tarjeta con borde.
  final bool bordered;

  /// Lo mas que puede ocupar el final, respecto del ancho de la pantalla.
  static const _maxEndFraction = 0.4;

  /// La misma fila sin borde, para una lista agrupada.
  ListRow get _unbordered => ListRow(
    key: key,
    title: title,
    icon: icon,
    leading: leading,
    tone: tone,
    badge: badge,
    description: description,
    trailing: trailing,
    onTap: onTap,
    bordered: false,
  );

  @override
  Widget build(BuildContext context) {
    final end =
        trailing ??
        (onTap == null
            ? null
            : const ExcludeSemantics(
                child: AppIcon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: AppColors.neutral400,
                ),
              ));
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      child: Row(
        children: [
          if (leading case final piece?) ...[
            piece,
            const SizedBox(width: AppSpacing.sm),
          ] else if (icon != null) ...[
            IconTile(icon: icon!, tone: tone ?? IconTone.brand),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.optionTitle),
                if (badge case final mark?) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  mark,
                ],
                if (description != null) ...[
                  const SizedBox(height: 2),
                  Text(description!, style: AppTypography.cardDescription),
                ],
              ],
            ),
          ),
          // Con tope y sin Flexible: junto al Expanded del titulo, un Flexible
          // se queda con media fila aunque mida 18 px. Con el tope, una
          // etiqueta larga se parte con la letra grande sin sacar la fila de
          // la pantalla.
          if (end != null) ...[
            const SizedBox(width: AppSpacing.sm),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * _maxEndFraction,
              ),
              child: end,
            ),
          ],
        ],
      ),
    );

    final radius = BorderRadius.circular(bordered ? AppRadius.xl : 0);
    return Material(
      color: AppColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: bordered
            ? const BorderSide(color: AppColors.border)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              highlightColor: AppColors.neutral50,
              child: content,
            ),
    );
  }
}

/// Lista agrupada en una tarjeta: la `Lista` del kit v3.
///
/// Las filas van sin borde, separadas por una linea fina.
class GroupedList extends StatelessWidget {
  /// Crea la lista.
  const GroupedList({required this.rows, super.key});

  /// Filas, en orden. Las [ListRow] se dibujan sin borde aunque lo traigan.
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.neutral100,
              ),
            if (row is ListRow) row._unbordered else row,
          ],
        ],
      ),
    );
  }
}
