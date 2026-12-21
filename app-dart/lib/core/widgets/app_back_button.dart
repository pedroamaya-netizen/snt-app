import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Fondo sobre el que va un [AppBackButton].
enum AppBackButtonTone {
  /// Pantalla clara: circulo blanco con borde y flecha azul.
  light,

  /// Encabezado azul: circulo blanco al 12 % y flecha blanca.
  dark,
}

/// Flecha redonda de volver, integrada en el encabezado: el `BotonAtras` del
/// kit v3. Nunca una fila "Volver" aparte.
///
/// Mide 40 a la vista y 44 al tacto.
class AppBackButton extends StatelessWidget {
  /// Crea la flecha.
  const AppBackButton({
    required this.onPressed,
    super.key,
    this.tone = AppBackButtonTone.light,
    this.close = false,
    this.icon,
    this.label,
  });

  /// Accion de volver o cerrar.
  final VoidCallback onPressed;

  /// Fondo sobre el que va.
  final AppBackButtonTone tone;

  /// Usa una X ("Cerrar") en vez de la flecha.
  final bool close;

  /// Otro icono, para una accion redonda de encabezado (buscar).
  final AppIconData? icon;

  /// Lo que anuncia el lector de pantalla con [icon].
  final String? label;

  @override
  Widget build(BuildContext context) {
    final dark = tone == AppBackButtonTone.dark;
    // `excludeSemantics` tapa la accion del InkWell: el toque va tambien en
    // el nodo, o el lector de pantalla no puede activarlo.
    return Semantics(
      button: true,
      label: label ?? (close ? 'Cerrar' : 'Volver'),
      onTap: onPressed,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Material(
            color: dark
                ? AppColors.surfaceWhite.withValues(alpha: 0.12)
                : AppColors.surfaceWhite,
            shape: CircleBorder(
              side: dark
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: AppIcon(
                    icon ?? (close ? LucideIcons.x : LucideIcons.chevronLeft),
                    size: 22,
                    color: dark ? AppColors.textOnDark : AppColors.brand900,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
