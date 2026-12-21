import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';

/// Tarjeta tocable que ofrece un camino del flujo.
///
/// Es el patron de las tres bifurcaciones del onboarding: persona natural o
/// juridica, usuario existente o nuevo, conservar o actualizar la contrasena.
/// Las tres tienen el mismo esqueleto —icono, titulo, subtitulo, chevron— y
/// solo cambian el detalle de abajo.
///
/// El chevron es parte del componente y no un parametro: si una tarjeta es
/// tocable, tiene que verse tocable, y dejarlo opcional invita a que aparezca
/// una variante sin ninguna senal de que se puede tocar.
class OptionCard extends StatelessWidget {
  /// Crea la tarjeta.
  const OptionCard({
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.durationLabel,
    this.meta,
  });

  /// Ancho compartido por el icono y la duracion.
  ///
  /// Es suficiente para mostrar "~15 min" completo sin que la pastilla salga
  /// de la tarjeta. Usar la misma columna en ambas filas conserva sus ejes.
  static const _leadingColumnWidth = 52.0;

  /// Icono del badge.
  final AppIconData icon;

  /// Fondo del badge.
  final Color iconBackground;

  /// Color del icono.
  final Color iconForeground;

  /// Titulo de la opcion.
  final String title;

  /// Descripcion corta de que hace esta opcion.
  final String subtitle;

  /// Accion. Si es `null`, la tarjeta se ve apagada y no responde.
  final VoidCallback? onTap;

  /// Duracion estimada ("~8 min"), en pastilla.
  final String? durationLabel;

  /// Detalle de lo que hace falta ("Cedula · Correo · Telefono").
  final String? meta;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnabled = onTap != null;

    return Opacity(
      opacity: isEnabled ? 1 : 0.5,
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _leadingColumnWidth,
                  child: Center(
                    child: AppIconBadge(
                      icon: icon,
                      background: iconBackground,
                      foreground: iconForeground,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                // El chevron se alinea con el titulo y no con el centro de la
                // tarjeta: con un subtitulo de dos lineas, centrarlo lo deja
                // visiblemente por debajo del texto que anuncia la accion.
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.xxs),
                  child: AppIcon(
                    LucideIcons.chevronRight,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (durationLabel != null || meta != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // La duracion ocupa la misma columna que el icono y se
                  // centra debajo de el. Aunque la pastilla sea apenas mas
                  // ancha, su eje queda alineado con el del badge.
                  SizedBox(
                    width: _leadingColumnWidth,
                    child: durationLabel == null
                        ? null
                        : Center(
                            child: _DurationChip(label: durationLabel!),
                          ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (meta != null)
                    Expanded(
                      child: Text(
                        meta!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pastilla compacta para el tiempo estimado de una [OptionCard].
class _DurationChip extends StatelessWidget {
  const _DurationChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: AppColors.chipSurface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.textPrimary,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Fila de etiqueta a la izquierda y valor a la derecha.
///
/// La usan la tarjeta de identidad y el resumen del domicilio. Vive en `core/`
/// porque una ficha de datos read-only es de lo que mas se repite en cuanto
/// aparecen pantallas de perfil o de detalle.
class KeyValueRow extends StatelessWidget {
  /// Crea la fila.
  const KeyValueRow({
    required this.label,
    required this.value,
    super.key,
    this.trailing,
    this.keepsValueWhole = false,
  });

  /// Nombre del dato.
  final String label;

  /// Valor del dato.
  final String value;

  /// Widget opcional despues del valor (un sello de verificado, por ejemplo).
  final Widget? trailing;

  /// `true` para un RIF o una cedula, que nunca se parten: si no caben junto a
  /// la etiqueta, bajan enteros a la linea siguiente.
  final bool keepsValueWhole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (keepsValueWhole) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (trailing case final trailing?)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (value.isNotEmpty) ...[
                      Text(
                        value,
                        softWrap: false,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                    ],
                    trailing,
                  ],
                )
              else
                Text(
                  value,
                  softWrap: false,
                  style: theme.textTheme.titleMedium,
                ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      // Se reparte 2/3 para el valor porque los valores del diseno son mas
      // largos que las etiquetas ("SENIAT / SAIME" contra "Fuente").
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.xxs),
                  trailing!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
