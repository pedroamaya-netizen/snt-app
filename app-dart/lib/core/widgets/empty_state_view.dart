import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/markup_text.dart';

/// Mensaje centrado para cuando una lista queda vacia o no hay nada que ver.
///
/// Existe porque el vacio de la Cartelera **no es un error ni una pantalla en
/// blanco**: que no haya obligaciones en una categoria es una buena noticia y
/// hay que decirlo asi. Sin un componente, cada lista resuelve el caso con su
/// propio `Center` y alguna se olvida.
class EmptyStateView extends StatelessWidget {
  /// Crea el mensaje.
  const EmptyStateView({
    required this.icon,
    required this.title,
    this.message,
    this.iconColor = AppColors.success,
    super.key,
  });

  /// Icono grande.
  final AppIconData icon;

  /// Titular.
  final String title;

  /// Explicacion debajo. Sin ella (o vacia), solo el titular.
  final String? message;

  /// Color del icono.
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xxxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 40, color: iconColor),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message case final message? when message.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            MarkupText(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
