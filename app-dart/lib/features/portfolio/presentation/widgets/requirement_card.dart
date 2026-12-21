import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/presentation/widgets/requirement_tag.dart';

/// Tarjeta de un requerimiento en Mi cartelera fiscal: la del prototipo v3.
///
/// "Grupo N" sobre el titulo, la etiqueta de estado, el aviso ambar si lo
/// hay, y las piezas "Disponible" y "Vigente" (esta ultima no en el RIF, que
/// no vence).
class RequirementCard extends StatelessWidget {
  /// Crea la tarjeta.
  const RequirementCard({
    required this.requirement,
    required this.onTap,
    super.key,
  });

  /// Requerimiento a mostrar.
  final PortfolioRequirement requirement;

  /// Abre el detalle.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tag = requirementTag(requirement);
    final applies = requirement.status != RequirementStatus.notApplicable;

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            icon: requirementIcon(requirement.status),
            background: tag.tone.surface,
            foreground: tag.tone.foreground,
            size: 40,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Grupo ${requirement.group}',
                            style: AppTypography.tagLabel.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            requirement.title,
                            style: AppTypography.optionTitle,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    // Flexible: con la letra grande la etiqueta se parte en
                    // vez de empujar el titulo fuera de la tarjeta.
                    Flexible(
                      child: StatusTag(label: tag.label, tone: tag.tone),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  requirement.subtitle,
                  style: AppTypography.cardDescription,
                ),
                if (requirement.alert case final alert?) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: AppIcon(
                          LucideIcons.triangleAlert,
                          size: 14,
                          color: AppColors.warningIcon,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          alert,
                          style: AppTypography.cardDescription.copyWith(
                            color: AppColors.warningIcon,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (applies) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      StatusTag(
                        label: 'Disponible',
                        tone: requirement.available
                            ? StatusTone.info
                            : StatusTone.neutral,
                      ),
                      if (!requirement.isTaxId)
                        StatusTag(
                          label: 'Vigente',
                          tone: requirement.current
                              ? StatusTone.success
                              : StatusTone.error,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
