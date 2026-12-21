import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';

/// Vacio de una seccion: la pieza verde y el texto, en una tarjeta.
///
/// Lo usan el Calendario ("Sin compromisos este día") y la Cartelera ("No
/// tienes nada por pagar…"). Es mas bajo que un estado vacio de pantalla
/// porque convive con otras secciones.
class SectionEmptyCard extends StatelessWidget {
  /// Crea el vacio.
  const SectionEmptyCard({required this.text, super.key});

  /// Lo que se dice.
  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const AppIconBadge(
            icon: LucideIcons.circleCheck,
            background: AppColors.successSurface,
            foreground: AppColors.success,
            size: 40,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.alertText.copyWith(
                color: AppColors.neutral600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
