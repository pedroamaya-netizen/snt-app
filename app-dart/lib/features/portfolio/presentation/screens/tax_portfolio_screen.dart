import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/documents/document_pdf.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/format/count_in_words.dart';
import 'package:seniat/core/profile/identity_retry.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/document_actions.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';
import 'package:seniat/features/portfolio/presentation/widgets/requirement_card.dart';
import 'package:seniat/features/portfolio/presentation/widgets/requirement_tag.dart';

/// Mi cartelera fiscal: los requerimientos obligatorios y su cumplimiento,
/// como el `MiCartelera` del prototipo v3.
///
/// Los requerimientos son de demostracion: el backend no los tiene (ver
/// `docs/redesign-v3-backend-gaps.md`).
class TaxPortfolioScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const TaxPortfolioScreen({
    super.key,
    this.onBack,
    this.onRequirement,
    this.onCertificate,
  });

  /// Vuelve a la Cartelera.
  final VoidCallback? onBack;

  /// Abre el detalle de un requerimiento, por id.
  final ValueChanged<String>? onRequirement;

  /// Genera el certificado QR. Solo se ofrece con el 100 %.
  final VoidCallback? onCertificate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(taxPortfolioProvider);
    final loaded = switch (portfolio) {
      AsyncData(:final value) => value,
      _ => null,
    };

    return InternalScaffold(
      title: 'Mi cartelera fiscal',
      subtitle: loaded == null
          ? null
          : '${loaded.ownerName}, ${loaded.ownerTaxId}',
      onBack: onBack,
      children: switch (portfolio) {
        AsyncLoading() => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          ),
        ],
        AsyncError(:final error) => [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar tu cartelera fiscal',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('tax_portfolio_retry_button'),
            label: 'Reintentar',
            onPressed: () {
              retryFailedIdentity(ref);
              ref.invalidate(taxPortfolioProvider);
            },
          ),
        ],
        AsyncData(:final value) => [
          _ComplianceCard(portfolio: value),
          _RequirementsHeading(portfolio: value),
          for (final requirement in value.requirements)
            RequirementCard(
              key: Key('requirement_card_${requirement.id}'),
              requirement: requirement,
              onTap: () => onRequirement?.call(requirement.id),
            ),
          _CertificateCard(
            complete: value.isFullyCompliant,
            onCertificate: onCertificate,
          ),
        ],
      },
    );
  }
}

/// Estado de cumplimiento: porcentaje, pieza, barra y leyenda.
class _ComplianceCard extends StatelessWidget {
  const _ComplianceCard({required this.portfolio});

  final TaxPortfolio portfolio;

  @override
  Widget build(BuildContext context) {
    final complete = portfolio.isFullyCompliant;
    final pending = portfolio.applicable.length - portfolio.fulfilled;
    final color = complete ? AppColors.success : AppColors.progressPending;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estado de cumplimiento',
                      style: AppTypography.fieldLabel.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${portfolio.compliance} %',
                      style: AppTypography.statusFigure,
                    ),
                  ],
                ),
              ),
              AppIconBadge(
                icon: complete
                    ? LucideIcons.shieldCheck
                    : LucideIcons.triangleAlert,
                background: complete
                    ? AppColors.successSurface
                    : AppColors.warningSurface,
                foreground: complete
                    ? AppColors.success
                    : AppColors.warningIcon,
                size: 48,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: portfolio.compliance / 100,
              minHeight: 8,
              color: color,
              backgroundColor: AppColors.neutral100,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xxs,
            children: [
              _Legend(
                color: AppColors.success,
                label: portfolio.fulfilled == 1
                    ? '1 cumplido'
                    : '${portfolio.fulfilled} cumplidos',
              ),
              _Legend(
                color: AppColors.progressPending,
                label: pending == 1 ? '1 pendiente' : '$pending pendientes',
              ),
              if (portfolio.notApplicable > 0)
                _Legend(
                  color: AppColors.neutral300,
                  label: '${portfolio.notApplicable} no aplica',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 8),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: AppTypography.cardDescription)),
      ],
    );
  }
}

/// "N requerimientos obligatorios", con Exportar y Compartir debajo: juntos
/// en una fila, el titulo se partia palabra por palabra.
class _RequirementsHeading extends StatelessWidget {
  const _RequirementsHeading({required this.portfolio});

  final TaxPortfolio portfolio;

  @override
  Widget build(BuildContext context) {
    final applicable = portfolio.applicable.length;
    final summary =
        '${portfolio.compliance} %, ${portfolio.fulfilled} de $applicable '
        'cumplidos';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          // Con letras, como `enLetras` del diseno.
          applicable == 1
              ? 'Un requerimiento obligatorio'
              : '${countInWords(applicable)} requerimientos obligatorios',
          style: AppTypography.tabSectionTitle,
        ),
        Wrap(
          spacing: AppSpacing.md,
          children: [
            DownloadLink(
              label: 'Exportar',
              doc: DocumentPdf(
                title: 'Mi cartelera fiscal',
                subtitle: portfolio.ownerName,
                rif: portfolio.ownerTaxId,
                fileName: 'mi-cartelera-fiscal',
                rows: [
                  ('Estado de cumplimiento', summary),
                  for (final requirement in portfolio.requirements)
                    (
                      'Grupo ${requirement.group}: ${requirement.title}',
                      requirementTag(requirement).label,
                    ),
                ],
              ),
            ),
            ShareLink(
              title: 'Mi cartelera fiscal',
              text:
                  '${portfolio.ownerName} (${portfolio.ownerTaxId}): '
                  '${portfolio.compliance} % de cumplimiento, '
                  '${portfolio.fulfilled} de $applicable requerimientos '
                  'obligatorios.',
            ),
          ],
        ),
      ],
    );
  }
}

/// Certificado de cumplimiento. El boton se apaga bajo el 100 % y el rotulo
/// dice por que: un boton gris sin explicacion genera consultas.
class _CertificateCard extends StatelessWidget {
  const _CertificateCard({required this.complete, this.onCertificate});

  final bool complete;
  final VoidCallback? onCertificate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconBadge(
                icon: LucideIcons.qrCode,
                background: AppColors.brand50,
                foreground: AppColors.brand700,
                size: 40,
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Certificado de cumplimiento',
                      style: AppTypography.optionTitle,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Un certificado digital que acredita ante terceros el '
                      'cumplimiento de tu cartelera fiscal.',
                      style: AppTypography.cardDescription,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.primary(
            key: const Key('portfolio_certificate_button'),
            label: complete
                ? 'Generar certificado QR'
                : 'Cumplimiento incompleto',
            icon: LucideIcons.qrCode,
            onPressed: complete ? onCertificate : null,
          ),
        ],
      ),
    );
  }
}
