import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';

/// Dos piezas una al lado de la otra; con texto grande o pantalla angosta,
/// uno debajo del otro para que no se corten.
class SideBySide extends StatelessWidget {
  /// Crea la fila.
  const SideBySide({
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    super.key,
    this.minWidth = 300,
  });

  /// Lo que va lado a lado.
  final List<Widget> children;

  /// `start` para campos con etiqueta y ayuda: las cajas quedan parejas.
  final CrossAxisAlignment crossAxisAlignment;

  /// Debajo de este ancho se apilan.
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    if (children.length < 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = scale > 1.2 || constraints.maxWidth < minWidth;
        return stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: children,
              )
            : Row(
                crossAxisAlignment: crossAxisAlignment,
                spacing: AppSpacing.sm,
                children: [for (final c in children) Expanded(child: c)],
              );
      },
    );
  }
}
