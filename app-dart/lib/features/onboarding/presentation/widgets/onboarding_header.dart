import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/gradient_header.dart';
import 'package:seniat/core/widgets/header_round_button.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';

/// Encabezado con gradiente de las pantallas del flujo de activacion.
///
/// Reune las cuatro piezas que el diseno repite pantalla tras pantalla: el
/// boton de volver circular, el rotulo de contexto (paso o migaja), el titulo y
/// el subtitulo. Que sean un solo widget es lo que hace que veinte pantallas
/// tengan exactamente el mismo aire arriba.
///
/// El numero del paso **no se pasa como texto**: se pasa el [step] y el rotulo
/// lo calcula [OnboardingStep.progressLabel]. Esa es la razon por la que el
/// contador no puede volver a decir "de 10" en una pantalla y "de 9" en la
/// siguiente, como pasaba en las maquetas.
class OnboardingHeader extends StatelessWidget {
  /// Crea el encabezado.
  const OnboardingHeader({
    required this.title,
    super.key,
    this.onBack,
    this.subtitle,
    this.step,
    this.eyebrow,
    this.eyebrowIcon,
    this.icon,
    this.centered = false,
  }) : assert(
         step == null || eyebrow == null,
         'El paso y la migaja ocupan el mismo lugar: usa uno de los dos.',
       );

  /// Titulo, en blanco y grande.
  final String title;

  /// Accion de volver. Sin ella no se dibuja el boton.
  final VoidCallback? onBack;

  /// Linea de apoyo debajo del titulo.
  final String? subtitle;

  /// Paso del flujo. Dibuja el circulo numerado y el texto "Paso N de M · ...".
  final StepIndicator? step;

  /// Migaja de contexto ("Persona natural · Usuario existente").
  ///
  /// Alternativa a [step] para las pantallas previas al wizard, que todavia no
  /// tienen numero de paso.
  final String? eyebrow;

  /// Icono chico junto a [eyebrow].
  final AppIconData? eyebrowIcon;

  /// Icono grande sobre el titulo.
  final AppIconData? icon;

  /// Centra todo el contenido. Lo usan las pantallas que no son un formulario.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alignment = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;

    return GradientHeader(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          if (onBack != null) ...[
            Row(children: [HeaderRoundButton.back(onPressed: onBack!)]),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (icon != null) ...[
            AppIconBadge.onDark(icon: icon!),
            const SizedBox(height: AppSpacing.md),
          ],
          if (step != null) ...[
            _StepBadge(step: step!),
            const SizedBox(height: AppSpacing.xs),
          ] else if (eyebrow != null) ...[
            _Eyebrow(label: eyebrow!, icon: eyebrowIcon),
            const SizedBox(height: AppSpacing.xs),
          ],
          Text(
            title,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.textOnDark,
              fontSize: 21,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              subtitle!,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textOnDarkMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Circulo numerado + "Paso N de M · Tema".
class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.step});

  final StepIndicator step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Wrap y no Row: con tipografia grande, "Paso 2 de 9 · Verificar correo
    // electronico" no entra en una linea y un Row lo desbordaria.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: ExcludeSemantics(
            child: Text(
              '${step.number}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.textOnDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Text(
          step.progressLabel,
          style: theme.textTheme.labelMedium?.copyWith(
            color: AppColors.textOnDarkMuted,
          ),
        ),
      ],
    );
  }
}

/// Migaja de contexto con icono chico opcional.
class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.label, this.icon});

  final String label;
  final AppIconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      children: [
        if (icon != null)
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon!, size: 15, color: AppColors.textOnDark),
          ),
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: AppColors.textOnDarkMuted,
          ),
        ),
      ],
    );
  }
}
