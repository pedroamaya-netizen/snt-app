import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_card.dart';

/// Pares «dato, valor» en filas que envuelven, dentro de su tarjeta. Con
/// [strongLast] la ultima fila va en negrita.
///
/// Lo usan la pantalla de la nota y la de la nota que viene en un QR.
class NoteFacts extends StatelessWidget {
  /// Crea las filas.
  const NoteFacts(this.rows, {super.key, this.strongLast = false});

  /// Las filas «dato, valor».
  final List<(String, String)> rows;

  /// Si la ultima fila va en negrita.
  final bool strongLast;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        for (final (index, (label, value)) in rows.indexed)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text(
                label,
                style: strongLast && index == rows.length - 1
                    ? AppTypography.cardTitle
                    : AppTypography.dataLabel,
              ),
              Text(
                value,
                style: strongLast && index == rows.length - 1
                    ? AppTypography.cardTitle
                    : AppTypography.dataValue,
              ),
            ],
          ),
      ],
    );
    return AppCard(showBorder: true, showShadow: false, child: column);
  }
}
