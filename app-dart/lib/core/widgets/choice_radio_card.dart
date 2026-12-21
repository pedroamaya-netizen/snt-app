import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Tarjeta de opcion con un radio: la `TarjetaOpcion` del kit v3.
///
/// Se usa en grupos donde se elige una sola cosa ("Por correo" / "Por SMS").
/// La seleccion la guarda quien llama; la tarjeta solo la muestra.
class ChoiceRadioCard extends StatelessWidget {
  /// Crea la tarjeta.
  const ChoiceRadioCard({
    required this.title,
    required this.selected,
    required this.onTap,
    super.key,
    this.description,
    this.enabled = true,
  });

  /// Texto principal.
  final String title;

  /// Linea gris debajo del titulo.
  final String? description;

  /// Si es la opcion elegida.
  final bool selected;

  /// Se llama al tocarla.
  final VoidCallback onTap;

  /// Con `false` se ve apagada y no responde.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: selected ? AppColors.brand50 : AppColors.surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? AppColors.brand500 : AppColors.border,
            ),
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: _Radio(selected: selected),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppTypography.optionTitle),
                        if (description != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            description!,
                            style: AppTypography.fieldMessage.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.brand900 : AppColors.neutral300,
          width: 1.5,
        ),
      ),
      child: selected
          ? const SizedBox.square(
              dimension: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.brand900,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}
