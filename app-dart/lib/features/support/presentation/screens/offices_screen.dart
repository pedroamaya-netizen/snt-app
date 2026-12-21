import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/features/support/domain/seniat_offices.dart';

/// Oficinas del SENIAT: el `oficinas` del diseno del 21/11.
///
/// Solo ubica las oficinas y su horario. Reemplaza a la «Validación
/// asistida», que agendaba una cita que no existe y entregaba un comprobante
/// inventado.
///
/// **No abre el mapa sola**: avisa con [onDirections] y el router decide.
class OfficesScreen extends StatelessWidget {
  /// Crea la pantalla.
  const OfficesScreen({super.key, this.onBack, this.onDirections});

  /// Vuelve a Ayuda y soporte.
  final VoidCallback? onBack;

  /// «Cómo llegar»: abre la oficina en el mapa.
  final ValueChanged<SeniatOffice>? onDirections;

  @override
  Widget build(BuildContext context) {
    return InternalScaffold(
      title: 'Oficinas del SENIAT',
      subtitle: 'Ubica la oficina más cercana y su horario de atención.',
      onBack: onBack,
      children: [
        for (final office in seniatOffices)
          _OfficeCard(
            office: office,
            onDirections: onDirections == null
                ? null
                : () => onDirections!(office),
          ),
        const InfoBanner.info(
          message:
              'Lleva tu cédula original. Para la mayoría de los trámites no '
              'necesitas ir a una oficina: puedes hacerlos desde la app.',
        ),
      ],
    );
  }
}

class _OfficeCard extends StatelessWidget {
  const _OfficeCard({required this.office, this.onDirections});

  final SeniatOffice office;
  final VoidCallback? onDirections;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppIconBadge(
                icon: LucideIcons.mapPin,
                background: AppColors.brand50,
                foreground: AppColors.brand900,
                size: 40,
                borderRadius: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(office.name, style: AppTypography.optionTitle),
                    const SizedBox(height: 2),
                    Text(
                      office.address,
                      style: AppTypography.cardDescription.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: AppIcon(
                            LucideIcons.clock,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            seniatOfficeHours,
                            style: AppTypography.cardDescription,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            label: 'Cómo llegar',
            icon: LucideIcons.navigation,
            size: AppButtonSize.sm,
            onPressed: onDirections,
          ),
        ],
      ),
    );
  }
}
