import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Lo que quedo listo al terminar un proceso: los `Logros` del kit v3.
class AchievementList extends StatelessWidget {
  /// Crea la lista.
  const AchievementList({required this.items, super.key});

  /// Una linea por logro, en orden.
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, item) in items.indexed) ...[
            if (index > 0) const SizedBox(height: 10),
            Row(
              children: [
                const ExcludeSemantics(
                  child: AppIcon(
                    LucideIcons.circleCheck,
                    size: 18,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(item, style: AppTypography.achievement)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
