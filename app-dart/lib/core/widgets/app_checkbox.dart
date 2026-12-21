import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Casilla cuadrada con su etiqueta al lado.
///
/// Es la casilla de las opciones **reversibles y de bajo compromiso**:
/// "Recordar usuario": una preferencia que acompania a un formulario y no debe
/// robarle atencion.
///
/// Es cuadrada porque es lo que dibuja el comp, y porque la forma es lo que
/// distingue "podes marcar varias" de una eleccion unica.
///
/// El estado lo controla quien la usa ([value] + [onChanged]): la pantalla
/// necesita el valor para enviarlo, asi que tenerlo adentro obligaria a
/// preguntarselo al widget.
class AppCheckbox extends StatelessWidget {
  /// Crea la casilla.
  const AppCheckbox({
    required this.value,
    required this.onChanged,
    required this.label,
    super.key,
    this.small = false,
  });

  /// Si esta marcada.
  final bool value;

  /// Se llama con el valor invertido al tocar. Con `null` no responde.
  final ValueChanged<bool>? onChanged;

  /// Texto que acompania a la casilla.
  final String label;

  /// Texto de 13 en gris: el "Recordarme" del login (`Casilla pequena`).
  final bool small;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      checked: value,
      // El rol de casilla lo da `Semantics`, no el `InkWell`: sin esto el
      // lector de pantalla anuncia un boton y no dice si esta marcada.
      container: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: ConstrainedBox(
            // El area tactil no baja del minimo recomendado aunque el texto sea
            // chico: un cuadrado de 20px es dificil de acertar.
            constraints: const BoxConstraints(
              minHeight: AppSizes.minTouchTarget,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _box(),
                const SizedBox(width: 10),
                // Flexible y no Expanded: dentro de un Wrap la casilla mide lo
                // que mide su contenido, y un Expanded pediria ancho infinito.
                Flexible(
                  child: Text(
                    label,
                    style: small
                        ? AppTypography.fieldMessage.copyWith(
                            color: AppColors.textSecondary,
                          )
                        : theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _box() {
    return AnimatedContainer(
      key: const Key('app-checkbox-box'),
      duration: const Duration(milliseconds: 150),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: value ? AppColors.navy : AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: value ? AppColors.navy : AppColors.neutral300,
          width: 1.5,
        ),
      ),
      child: value
          ? const AppIcon(
              LucideIcons.check,
              size: 12,
              color: AppColors.textOnDark,
            )
          : null,
    );
  }
}
