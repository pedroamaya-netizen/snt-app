import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/features/invoicing/presentation/contingency_registration_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_photo_view.dart';

/// «Leyendo tu factura…»: la foto y las tres etapas de la lectura.
///
/// Las etapas anteriores a [stage] van con check, la actual con un punto
/// marcado y las que faltan, apagadas. Sin spinner infinito: los tests
/// avanzan el reloj a pasos.
class ContingencyReadingView extends StatelessWidget {
  /// Crea la vista.
  const ContingencyReadingView({
    required this.photo,
    required this.stage,
    super.key,
  });

  /// La foto que se esta leyendo.
  final ContingencyPhotoView photo;

  /// Etapa en curso, de 0 a 2.
  final int stage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      photo,
      Semantics(
        liveRegion: true,
        child: const Column(
          spacing: AppSpacing.xxs,
          children: [
            Text(
              'Leyendo tu factura…',
              textAlign: TextAlign.center,
              style: AppTypography.taskTitle,
            ),
            Text(
              'Toma unos segundos. Luego revisas lo que leímos.',
              textAlign: TextAlign.center,
              style: AppTypography.paragraph,
            ),
          ],
        ),
      ),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            for (var i = 0; i < contingencyReadingStages.length; i++)
              _Stage(
                key: Key('contingency_stage_$i'),
                label: contingencyReadingStages[i],
                done: i < stage,
                current: i == stage,
              ),
          ],
        ),
      ),
    ],
  );
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.label,
    required this.done,
    required this.current,
    super.key,
  });

  final String label;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.paragraph.copyWith(
      color: done || current ? AppColors.textPrimary : AppColors.neutral500,
      fontWeight: current ? FontWeight.w600 : FontWeight.w400,
    );
    return Row(
      spacing: AppSpacing.xs,
      children: [
        if (done)
          const AppIcon(
            LucideIcons.circleCheck,
            size: 18,
            color: AppColors.success,
          )
        else
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: current ? AppColors.brand500 : AppColors.neutral300,
                width: current ? 4 : 1.5,
              ),
            ),
          ),
        Expanded(child: Text(label, style: style)),
      ],
    );
  }
}
