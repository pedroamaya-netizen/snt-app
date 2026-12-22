import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Selector de vistas: el `Segmento` del kit del 21/11 (KIT-03).
///
/// Con dos opciones se reparten el ancho a mitades, con texto de 14. Con tres
/// o mas, cada una parte del ancho de su texto, de 13, y el sobrante se
/// reparte parejo (el `flex-auto` del kit): «Accionistas / Representantes /
/// Beneficiarios» no parte palabras. Si no entran, se achican en proporcion y
/// el texto se corta con «…» en una linea; nunca se salen del riel. Hay 4
/// entre opciones y la elegida va en blanco con una sombra leve.
class SegmentedChoice<T> extends StatelessWidget {
  /// Crea el selector.
  const SegmentedChoice({
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.keyOf,
    super.key,
  });

  /// Valor y rotulo de cada opcion.
  final List<(T, String)> options;

  /// Valor elegido.
  final T selected;

  /// Se llama al elegir.
  final ValueChanged<T> onSelected;

  /// Clave de cada opcion, para los tests.
  final String Function(T value) keyOf;

  static const double _gap = AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final many = options.length >= 3;
    final style = AppTypography.fieldLabel.copyWith(
      fontSize: many ? 13 : 14,
      fontWeight: FontWeight.w600,
    );
    final padding = many ? AppSpacing.xs : AppSpacing.sm;
    final scaler = MediaQuery.textScalerOf(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.neutral100,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxs),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final widths = _widths(
              constraints.maxWidth,
              many: many,
              style: style,
              padding: padding,
              scaler: scaler,
            );
            return Row(
              children: [
                for (final (index, (value, label)) in options.indexed) ...[
                  if (index > 0) const SizedBox(width: _gap),
                  SizedBox(
                    width: widths[index],
                    child: _Option(
                      optionKey: Key(keyOf(value)),
                      label: label,
                      style: style,
                      padding: padding,
                      isSelected: value == selected,
                      onTap: () => onSelected(value),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// El ancho de cada opcion en [maxWidth].
  List<double> _widths(
    double maxWidth, {
    required bool many,
    required TextStyle style,
    required double padding,
    required TextScaler scaler,
  }) {
    final available = maxWidth - _gap * (options.length - 1);
    if (!many) {
      return List.filled(options.length, available / options.length);
    }
    final natural = [
      for (final (_, label) in options)
        (TextPainter(
              text: TextSpan(text: label, style: style),
              textDirection: TextDirection.ltr,
              textScaler: scaler,
              maxLines: 1,
            )..layout()).width +
            padding * 2,
    ];
    final total = natural.fold<double>(0, (sum, width) => sum + width);
    if (total <= available) {
      final extra = (available - total) / options.length;
      return [for (final width in natural) width + extra];
    }
    return [for (final width in natural) width * available / total];
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.optionKey,
    required this.label,
    required this.style,
    required this.padding,
    required this.isSelected,
    required this.onTap,
  });

  final Key optionKey;
  final String label;
  final TextStyle style;
  final double padding;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.sm);
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: isSelected ? AppColors.segmentShadow : null,
        ),
        child: Material(
          color: isSelected ? AppColors.surfaceWhite : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            key: optionKey,
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  // Un rotulo largo se achica antes que cortarse.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: style.copyWith(
                        color: isSelected
                            ? AppColors.brand900
                            : AppColors.textSecondary,
                      ),
                    ),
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
