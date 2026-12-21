import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/gradient_header.dart';

/// Encabezado de una pantalla de detalle: gradiente, volver, titulo y contexto.
///
/// Todas las pantallas internas de los dos espacios repiten esta cabeza. Nacio
/// dentro de la Cartelera y subio a `core/` al aparecer el segundo consumidor,
/// que es la regla 3 del design system: sin un componente, treinta pantallas
/// terminan con treinta cabeceras parecidas pero distintas.
///
/// [contextLine] es el indicador de contexto que pide la v10: toda pantalla
/// tiene que decir desde que perfil se esta operando.
class DetailHeader extends StatelessWidget {
  /// Crea el encabezado.
  const DetailHeader({
    required this.title,
    super.key,
    this.backLabel,
    this.onBack,
    this.contextLine,
    this.subtitle,
    this.trailing,
    this.bottom,
  }) : eyebrow = null,
       _layout = _HeaderLayout.stacked;

  /// Encabezado compacto: volver circular y titulo en la misma linea.
  ///
  /// Es la cabeza de las pantallas que muestran **un documento** —el RIF
  /// digital—, donde la tarjeta que sigue lleva el logo y dice a nombre de
  /// quien esta: ahi la linea de contexto seria una segunda respuesta a una
  /// pregunta que el propio documento ya contesta, y el encabezado apilado
  /// empuja la tarjeta fuera de la primera pantalla.
  ///
  /// No reemplaza al constructor normal: el resto de las pantallas de detalle
  /// no muestran un documento y siguen necesitando decir desde que perfil se
  /// esta operando.
  ///
  /// [subtitle] es opcional y va debajo del titulo: lo usa la Cartelera para
  /// decir cuantas obligaciones hay pendientes, como pide su diseño.
  ///
  /// [eyebrow] es una linea chica **sobre** el titulo (el «Facturación» sobre
  /// el nombre del titular). Con ella el titulo va en una sola linea y se
  /// recorta con puntos suspensivos: es un nombre, no una frase.
  const DetailHeader.compact({
    required this.title,
    super.key,
    this.onBack,
    this.subtitle,
    this.trailing,
    this.eyebrow,
  }) : backLabel = null,
       contextLine = null,
       bottom = null,
       _layout = _HeaderLayout.compact;

  /// Titulo de la pantalla.
  final String title;

  /// Texto junto a la flecha ("Cartelera fiscal"). Sin el, solo va la flecha.
  final String? backLabel;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Indicador de contexto: "Perfil personal · Mariana Salas".
  final String? contextLine;

  /// Linea de apoyo debajo del titulo.
  final String? subtitle;

  /// Linea chica sobre el titulo. Solo la variante compacta.
  final String? eyebrow;

  /// Accion a la derecha del titulo.
  final Widget? trailing;

  /// Contenido extra al pie del encabezado, ya dentro del gradiente.
  final Widget? bottom;

  final _HeaderLayout _layout;

  @override
  Widget build(BuildContext context) {
    if (_layout == _HeaderLayout.compact) return _buildCompact(context);

    final theme = Theme.of(context);

    return GradientHeader(
      gradient: AppColors.companyHeaderGradient,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onBack != null) ...[
            _BackControl(label: backLabel, onBack: onBack!),
            const SizedBox(height: AppSpacing.sm),
          ],
          // Wrap y no Row: con tipografia grande el titulo y la accion de la
          // derecha no entran en una linea, y la accion baja en vez de
          // comprimir el titulo hasta hacerlo ilegible.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.sizeOf(context).width -
                      AppSpacing.screenHorizontal * 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (contextLine != null) ...[
                      Text(
                        contextLine!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.textOnDarkMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                    ],
                    Text(
                      title,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.textOnDark,
                        fontSize: 21,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textOnDarkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          if (bottom != null) ...[
            const SizedBox(height: AppSpacing.md),
            bottom!,
          ],
        ],
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    final titleRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onBack != null) ...[
          _RoundBackControl(onBack: onBack!),
          const SizedBox(width: AppSpacing.sm),
        ],
        // Flexible: el titulo se parte en dos lineas antes que
        // comprimir el circulo, que tiene tamano tactil minimo.
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow case final eyebrow?) ...[
                Text(
                  eyebrow,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: AppColors.textOnDarkMuted),
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                title,
                maxLines: eyebrow == null ? null : 1,
                overflow: eyebrow == null ? null : TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppColors.textOnDark,
                  fontSize: 21,
                ),
              ),
              if (subtitle case final subtitle?) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textOnDarkMuted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    return GradientHeader(
      gradient: AppColors.companyHeaderGradient,
      // Margen lg y no screenHorizontal: el chevron esta centrado dentro de un
      // circulo de 44, o sea con 11px de aire propio. Con el margen de 24 el
      // glifo caeria en 35 y se leeria descolgado respecto de la tarjeta.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      // Con [eyebrow] el titulo va en una sola linea y se recorta: un Row
      // deja la accion fija en el borde derecho, como el comp (el nombre largo
      // de una empresa termina en «…» y el «+» no se mueve). Sin [eyebrow] el
      // titulo puede partirse y va el Wrap de siempre.
      child: eyebrow != null
          ? Row(
              children: [
                Expanded(child: titleRow),
                if (trailing case final trailing?) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trailing,
                ],
              ],
            )
          // Wrap y no Row, por lo mismo que el encabezado apilado: a 320px con
          // tipografia al 160% el titulo y la accion de la derecha no entran
          // en una linea, y en un Row la accion no tiene por donde encoger
          // —desborda—. Con Wrap baja a la linea de abajo. En los tamanos
          // normales entra todo en una, que es lo que pide el comp.
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth:
                        MediaQuery.sizeOf(context).width - AppSpacing.lg * 2,
                  ),
                  child: titleRow,
                ),
                ?trailing,
              ],
            ),
    );
  }
}

/// Como se arma el encabezado.
enum _HeaderLayout { stacked, compact }

class _RoundBackControl extends StatelessWidget {
  const _RoundBackControl({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Volver',
      excludeSemantics: true,
      child: Material(
        color: AppColors.onDarkSurface,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onBack,
          child: const SizedBox.square(
            dimension: AppSizes.minTouchTarget,
            child: AppIcon(
              LucideIcons.chevronLeft,
              color: AppColors.textOnDark,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _BackControl extends StatelessWidget {
  const _BackControl({required this.onBack, this.label});

  final String? label;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: label == null ? 'Volver' : 'Volver a $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: onBack,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                LucideIcons.chevronLeft,
                color: AppColors.textOnDark,
                size: 22,
              ),
              if (label != null) ...[
                const SizedBox(width: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textOnDarkMuted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
