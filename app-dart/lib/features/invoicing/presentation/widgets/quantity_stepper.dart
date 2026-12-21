import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/features/invoicing/domain/quantity_logic.dart';

/// La cantidad en un solo campo, con el boton - a la izquierda y el + a la
/// derecha dentro del mismo borde. Sigue editable a mano, con decimales
/// (hasta 6, 18/12); - no deja la cantidad en cero o menos y + no pasa de
/// [max]. Los botones suman o restan uno. Lo usan los items del documento y
/// las lineas de una nota.
class QuantityStepper extends StatelessWidget {
  /// Crea el campo.
  const QuantityStepper({
    required this.keyOf,
    required this.controller,
    required this.value,
    required this.errorText,
    required this.onChanged,
    required this.onStep,
    super.key,
    this.label = '¿Cuántos?',
    this.max = maxQuantity,
    this.decimals = true,
  });

  /// El tope del campo: cinco digitos enteros.
  static const int maxQuantity = maxItemQuantity;

  /// Si acepta decimales. Las notas solo piden enteras.
  final bool decimals;

  /// La llave de cada parte (`quantity`, `decrease`, `increase`): cada
  /// pantalla conserva las suyas para sus pruebas.
  final String Function(String name) keyOf;

  /// El texto del campo.
  final TextEditingController controller;

  /// La cantidad escrita (0 si esta vacia).
  final double value;

  /// El error a mostrar, o `null`.
  final String? errorText;

  /// Despues de escribir a mano.
  final VoidCallback onChanged;

  /// Al tocar - o +, con la cantidad nueva.
  final ValueChanged<double> onStep;

  /// La etiqueta del campo.
  final String label;

  /// El tope de +: [maxQuantity], o menos (lo facturado en una nota).
  final int max;

  Widget _button({
    required String keyName,
    required String tooltip,
    required AppIconData icon,
    required double? target,
  }) => IconButton(
    key: Key(keyOf(keyName)),
    tooltip: tooltip,
    onPressed: target == null ? null : () => onStep(target),
    constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    padding: EdgeInsets.zero,
    style: IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: AppIcon(
      icon,
      size: 18,
      color: target == null ? AppColors.neutral400 : AppColors.brand900,
    ),
  );

  @override
  Widget build(BuildContext context) => AppTextField(
    key: Key(keyOf('quantity')),
    label: label,
    controller: controller,
    keyboardType: decimals
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.number,
    textAlign: TextAlign.center,
    inputFormatters: [
      if (decimals)
        // Hasta 5 enteros y 6 decimales, con coma o punto.
        FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}([.,]\d{0,6})?$'))
      else ...[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(5),
      ],
    ],
    errorText: errorText,
    onChanged: (_) => onChanged(),
    leadingAction: _button(
      keyName: 'decrease',
      tooltip: 'Quitar uno',
      icon: LucideIcons.minus,
      target: value > 1 ? value - 1 : null,
    ),
    trailingAction: _button(
      keyName: 'increase',
      tooltip: 'Agregar uno',
      icon: LucideIcons.plus,
      target: value < max
          ? (value < 1 ? 1 : (value + 1).clamp(1, max) + 0.0)
          : null,
    ),
  );
}
