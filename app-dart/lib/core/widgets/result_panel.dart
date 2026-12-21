import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Panel de confirmacion: circulo con tilde, titulo y detalle.
///
/// Cierra cinco tramos del flujo (identidad validada, correo verificado,
/// telefono verificado, domicilio actualizado, biometria activada). Los cinco
/// comparten la misma estructura y solo cambian el texto y lo que va debajo,
/// asi que la unica forma de que se vean iguales es que sean el mismo widget.
///
/// [child] es la valvula de escape para el unico caso que sale del molde: el
/// comprobante del domicilio, que muestra numero de solicitud y fecha.
class ResultPanel extends StatelessWidget {
  /// Crea el panel.
  const ResultPanel({
    required this.title,
    super.key,
    this.message,
    this.icon = LucideIcons.circleCheck,
    this.iconColor = AppColors.textOnDark,
    this.iconBackground = AppColors.success,
    this.child,
  });

  /// Panel con el circulo en verde claro y el tilde verde.
  ///
  /// Es la variante mas suave, para cuando el panel convive con una tarjeta de
  /// comprobante y un circulo verde solido pesaria demasiado.
  const ResultPanel.soft({
    required this.title,
    super.key,
    this.message,
    this.icon = LucideIcons.circleCheck,
    this.child,
  }) : iconColor = AppColors.success,
       iconBackground = AppColors.successSurface;

  /// Titulo, en grande.
  final String title;

  /// Detalle debajo del titulo.
  final String? message;

  /// Icono dentro del circulo.
  final AppIconData icon;

  /// Color del icono.
  final Color iconColor;

  /// Color del circulo.
  final Color iconBackground;

  /// Contenido opcional debajo del detalle.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, color: iconColor, size: 42),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (child != null) ...[
          const SizedBox(height: AppSpacing.lg),
          child!,
        ],
      ],
    );
  }
}
