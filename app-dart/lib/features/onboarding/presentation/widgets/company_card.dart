import 'package:flutter/material.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/status_tag.dart';

/// La empresa de un proceso: la `TarjetaEmpresa` del prototipo v3.
///
/// Sin [legalName] no revela nada: dice "Empresa con RIF" y el RIF que la
/// persona escribio. Asi se ve en el camino B antes del punto seguro y en las
/// solicitudes de acceso.
class CompanyCard extends StatelessWidget {
  /// Crea la tarjeta.
  const CompanyCard({required this.rif, super.key, this.legalName, this.tag});

  /// RIF formateado.
  final String rif;

  /// Razon social, solo despues de un punto seguro.
  final String? legalName;

  /// Etiqueta de aviso ("Modo limitado").
  final String? tag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tag = this.tag;
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconTile(icon: LucideIcons.building2),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  legalName ?? 'Empresa con RIF',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                // Sin partir: un RIF cortado en dos lineas no se lee.
                Text(
                  'RIF ${formatRif(rif)}',
                  softWrap: false,
                  style: theme.textTheme.bodySmall,
                ),
                if (tag != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  StatusTag(label: tag, tone: StatusTone.warning),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
