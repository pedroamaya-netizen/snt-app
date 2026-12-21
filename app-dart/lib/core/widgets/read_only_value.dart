import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Dato que se muestra y no se edita: el `SoloLectura` del kit v3.
///
/// Rotulo chico en gris y el valor debajo. El valor no se parte: una cedula
/// o un usuario cortados a la mitad dejan de reconocerse.
class ReadOnlyValue extends StatelessWidget {
  /// Crea el dato.
  const ReadOnlyValue({
    required this.label,
    required this.value,
    super.key,
    this.emphasized = false,
  });

  /// Rotulo.
  final String label;

  /// Valor.
  final String value;

  /// `true` para el valor grande en negrita (el usuario en la clave nueva).
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.cardDescription),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            softWrap: false,
            style: emphasized
                ? AppTypography.userHighlight
                : AppTypography.optionTitle,
          ),
        ),
      ],
    );
  }
}
