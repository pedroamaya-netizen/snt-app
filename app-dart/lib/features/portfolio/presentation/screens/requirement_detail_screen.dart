import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/documents/document_pdf.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/document_actions.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';
import 'package:seniat/features/portfolio/presentation/widgets/requirement_tag.dart';

/// Detalle de un requerimiento de Mi cartelera: el `RequisitoDetalle` del
/// prototipo v3.
///
/// Resuelve el requerimiento desde `taxPortfolioProvider` por
/// [requirementId]: asi funciona igual si se llega por un enlace directo.
class RequirementDetailScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const RequirementDetailScreen({
    required this.requirementId,
    super.key,
    this.onBack,
  });

  /// Id del requerimiento a mostrar.
  final String requirementId;

  /// Vuelve a Mi cartelera.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(taxPortfolioProvider);
    final requirement = switch (portfolio) {
      AsyncData(:final value) =>
        value.requirements.where((r) => r.id == requirementId).firstOrNull,
      _ => null,
    };

    return InternalScaffold(
      eyebrow: requirement == null ? null : 'Grupo ${requirement.group}',
      title: requirement?.title ?? 'Requerimiento',
      subtitle: requirement?.subtitle,
      onBack: onBack,
      children: switch ((portfolio, requirement)) {
        (AsyncLoading(), _) => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          ),
        ],
        (_, final PortfolioRequirement found) => _body(found),
        _ => const [
          EmptyStateView(
            icon: LucideIcons.circleHelp,
            iconColor: AppColors.textSecondary,
            title: 'No encontramos este requerimiento',
            message: 'Puede que ya no aplique a tu perfil fiscal.',
          ),
        ],
      },
    );
  }

  List<Widget> _body(PortfolioRequirement requirement) {
    final tag = requirementTag(requirement);
    final applies = requirement.status != RequirementStatus.notApplicable;
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: StatusTag(label: tag.label, tone: tag.tone),
      ),
      if (requirement.alert case final alert?)
        InfoBanner.warning(message: alert),
      if (!applies)
        _NotApplicable(
          reason:
              requirement.notApplicableReason ?? 'Este requerimiento no aplica',
        )
      else ...[
        if (requirement.details.isNotEmpty)
          TabSection(
            title: 'Detalles del cumplimiento',
            child: DataList(
              rows: [
                for (final detail in requirement.details)
                  (detail.label, detail.value),
              ],
            ),
          ),
        TabSection(
          title: 'Documentos (${requirement.documents.length})',
          child: requirement.documents.isEmpty
              ? const Text(
                  'Sin documentos asociados.',
                  style: AppTypography.cardDescription,
                )
              : GroupedList(
                  rows: [
                    for (final document in requirement.documents)
                      ListRow(
                        icon: LucideIcons.fileText,
                        tone: IconTone.success,
                        title: document.name,
                        description: '${document.type}, ${document.date}',
                        trailing: StatusTag(
                          label: statusTag(document.status).label,
                          tone: statusTag(document.status).tone,
                        ),
                      ),
                  ],
                ),
        ),
        Row(
          children: [
            Expanded(
              child: DownloadButton(
                doc: DocumentPdf(
                  title: requirement.title,
                  subtitle:
                      'Grupo ${requirement.group}, '
                      '${requirement.subtitle}',
                  fileName: 'requerimiento-${requirement.id}',
                  rows: [
                    ('Estado', tag.label),
                    for (final detail in requirement.details)
                      (detail.label, detail.value),
                    for (final document in requirement.documents)
                      (document.name, '${document.type}, ${document.date}'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: ShareButton(
                title: requirement.title,
                text:
                    '${requirement.title} (${requirement.subtitle}): '
                    '${tag.label.toLowerCase()} en mi cartelera fiscal.',
              ),
            ),
          ],
        ),
      ],
    ];
  }
}

/// Un requerimiento que no aplica: la razon y por que.
class _NotApplicable extends StatelessWidget {
  const _NotApplicable({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          const AppIconBadge(
            icon: LucideIcons.info,
            background: AppColors.neutral100,
            foreground: AppColors.neutral600,
            size: 56,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            reason,
            style: AppTypography.emptyTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxs),
          const Text(
            'Este requerimiento no aplica a tu perfil fiscal actual.',
            style: AppTypography.tabSubtitle,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
