import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// La barra del saldo de una factura para la nota de credito (18/12, como la
/// web y V2): cuanto ya se acredito, cuanto acredita esta nota y cuanto
/// queda por acreditar. Una nota de credito no puede pasar del saldo.
///
/// [totalCents] es el total de la factura, [creditedCents] lo que ya
/// acreditaron las otras notas y [thisNoteCents] el de la nota en curso.
class CreditBalanceBar extends StatelessWidget {
  /// Crea la barra.
  const CreditBalanceBar({
    required this.totalCents,
    required this.creditedCents,
    required this.thisNoteCents,
    super.key,
  });

  /// Total de la factura.
  final int totalCents;

  /// Lo ya acreditado por las notas vigentes.
  final int creditedCents;

  /// El total de la nota que se arma.
  final int thisNoteCents;

  @override
  Widget build(BuildContext context) {
    final total = totalCents <= 0 ? 1 : totalCents;
    final credited = creditedCents.clamp(0, total);
    final note = thisNoteCents.clamp(0, total - credited);
    final left = (total - credited - note).clamp(0, total);
    final over = thisNoteCents > total - credited;
    final available = (totalCents - creditedCents).clamp(0, totalCents);
    return Semantics(
      container: true,
      label:
          'Saldo por acreditar ${formatCents(available)} de '
          '${formatCents(totalCents)}',
      child: Column(
        key: const Key('credit_balance'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              const Text('Saldo por acreditar', style: AppTypography.dataLabel),
              Text(
                formatCents(available),
                key: const Key('credit_balance_available'),
                style: AppTypography.dataValue,
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Row(
                // Sin estirar, las cajas vacias miden 0 de alto.
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (credited > 0)
                    Expanded(
                      flex: credited,
                      child: const ColoredBox(color: AppColors.neutral400),
                    ),
                  if (note > 0)
                    Expanded(
                      flex: note,
                      child: ColoredBox(
                        color: over ? AppColors.error : AppColors.brand500,
                      ),
                    ),
                  if (left > 0)
                    Expanded(
                      flex: left,
                      child: const ColoredBox(color: AppColors.neutral200),
                    ),
                ],
              ),
            ),
          ),
          Text(
            [
              if (creditedCents > 0)
                'Ya acreditado ${formatCents(creditedCents)}',
              if (thisNoteCents > 0) 'Esta nota ${formatCents(thisNoteCents)}',
              if (thisNoteCents > 0 && !over)
                'Quedaría ${formatCents(available - thisNoteCents)}',
            ].join(' · '),
            key: const Key('credit_balance_legend'),
            style: AppTypography.cardDescription,
          ),
        ],
      ),
    );
  }
}
