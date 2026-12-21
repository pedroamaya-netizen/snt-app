import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Un monto en bolivares con «Bs.» chico y gris delante de las cifras: el
/// `Monto` del prototipo de facturacion.
///
/// Un monto negativo lleva «−» (U+2212) **antes** de «Bs.». [cents] se pinta
/// siempre como valor absoluto. El monto no se parte en dos lineas: si no
/// entra, se encoge (un monto cortado es ilegible).
class BolivaresAmount extends StatelessWidget {
  /// Crea el monto.
  const BolivaresAmount({
    required this.cents,
    required this.style,
    super.key,
    this.alignment = Alignment.centerRight,
  });

  /// Monto en centimos; el signo decide el «−».
  final int cents;

  /// Estilo de las cifras; el de «Bs.» sale de el.
  final TextStyle style;

  /// Hacia donde se alinea si hay que encogerlo.
  final AlignmentGeometry alignment;

  /// Tamano de «Bs.» respecto de las cifras (`0.68em` en el prototipo).
  static const _unitScale = 0.68;

  @override
  Widget build(BuildContext context) {
    final unitSize = (style.fontSize ?? 14) * _unitScale;
    final negative = cents < 0;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            if (negative) const TextSpan(text: '−'),
            TextSpan(
              text: 'Bs.',
              style: TextStyle(
                fontSize: unitSize,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            TextSpan(text: ' ${formatCentsDigits(cents)}'),
          ],
        ),
        softWrap: false,
        semanticsLabel:
            '${negative ? 'menos ' : ''}${formatCents(cents.abs())}',
      ),
    );
  }
}
