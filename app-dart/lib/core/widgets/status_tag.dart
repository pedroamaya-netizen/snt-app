import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Tonos de una etiqueta de estado: los de `Etiqueta` del kit v3.
enum StatusTone {
  /// Azul informativo.
  info(AppColors.brand50, AppColors.brand700),

  /// Verde de exito.
  success(AppColors.successSurface, AppColors.success),

  /// Amarillo de aviso.
  warning(AppColors.warningSurface, AppColors.warningIcon),

  /// Rojo de error.
  error(AppColors.errorSurface, AppColors.error),

  /// Gris neutro.
  neutral(AppColors.neutral100, AppColors.neutral600);

  const StatusTone(this.surface, this.foreground);

  /// Fondo.
  final Color surface;

  /// Texto y punto.
  final Color foreground;
}

/// Etiqueta de estado en forma de pastilla: la `Etiqueta` del kit v3.
class StatusTag extends StatelessWidget {
  /// Crea la etiqueta.
  const StatusTag({
    required this.label,
    super.key,
    this.tone = StatusTone.info,
    this.dot = true,
  });

  /// Texto.
  final String label;

  /// Tono.
  final StatusTone tone;

  /// `true` si lleva el punto a la izquierda.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tone.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: tone.foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          // Flexible: una etiqueta larga (el rol de la empresa) baja de linea
          // en vez de desbordar.
          Flexible(
            child: Text(
              label,
              style: AppTypography.tagLabel.copyWith(color: tone.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
