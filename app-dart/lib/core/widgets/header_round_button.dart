import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Boton redondo de 44 sobre el encabezado azul: blanco al 10 % con un
/// contorno al 15 % (el `BotonRedondo` y el "Volver" del prototipo).
///
/// [HeaderRoundButton.back] es el de volver, el caso mas comun. Con [count]
/// lleva el globo rojo de no leidos, como la campana del Inicio.
class HeaderRoundButton extends StatelessWidget {
  /// Crea el boton.
  const HeaderRoundButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
    this.count = 0,
  });

  /// Boton de volver.
  const HeaderRoundButton.back({required this.onPressed, super.key})
    : icon = LucideIcons.chevronLeft,
      label = 'Volver',
      count = 0;

  /// Icono.
  final AppIconData icon;

  /// Lo que anuncia el lector de pantalla.
  final String label;

  /// Accion.
  final VoidCallback onPressed;

  /// No leidos. Con 0 no hay globo.
  final int count;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: AppColors.onDarkSurface,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.onDarkBorder),
      ),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: AppSizes.headerButton,
          child: AppIcon(
            icon,
            size: icon == LucideIcons.chevronLeft ? 22 : 20,
            color: AppColors.textOnDark,
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: count > 0 ? '$label ($count sin leer)' : label,
      excludeSemantics: true,
      child: count == 0
          ? button
          : Stack(
              clipBehavior: Clip.none,
              children: [
                button,
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: AppColors.brand950, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$count',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textOnDark,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
