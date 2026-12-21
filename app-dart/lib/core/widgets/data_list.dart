import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_card.dart';

/// Datos en filas de etiqueta y valor dentro de una tarjeta: el `Datos` del
/// kit v3.
///
/// La etiqueta va en gris a la izquierda y el valor en negrita a la derecha,
/// con una linea fina entre filas. Como en el diseno, el valor queda
/// alineado a la derecha aunque ocupe varias lineas ("Gerencia regional",
/// "Tipo de contribuyente"). Un dato corto —un RIF, una cedula, un monto— no
/// se parte: si no entra al lado de la etiqueta, baja a su propia linea,
/// tambien a la derecha.
class DataList extends StatelessWidget {
  /// Crea la lista.
  const DataList({
    required this.rows,
    super.key,
    this.tagRows = const [],
  }) : widgetRows = null;

  /// Crea la lista con un widget como valor de cada fila: un nombre con su
  /// RIF debajo, un monto con «Bs.» chico. Si no entran juntos, el valor
  /// baja a su propia linea entero.
  const DataList.widgets({
    required List<(String, Widget)> rows,
    super.key,
  }) : widgetRows = rows,
       rows = const [],
       tagRows = const [];

  /// Etiqueta y valor de cada fila.
  final List<(String, String)> rows;

  /// Filas cuyo valor es una pieza, como la etiqueta de un Estado
  /// («Autorización pendiente» en ambar). Van despues de [rows].
  final List<(String, Widget)> tagRows;

  /// Etiqueta y widget de cada fila, cuando se crea con [DataList.widgets].
  /// Reemplaza a [rows].
  final List<(String, Widget)>? widgetRows;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, (label, value)) in (widgetRows ?? []).indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: AppColors.neutral100),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              // Wrap y no Row: si no entran juntos, el valor baja a su propia
              // linea entero. En una fila con Flexible y Expanded cada uno se
              // queda con la mitad, y un RIF o un monto se parten.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.md,
                runSpacing: 2,
                children: [
                  Text(label, style: AppTypography.dataLabel),
                  value,
                ],
              ),
            ),
          ],
          for (final (index, (label, value)) in rows.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: AppColors.neutral100),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: _DataRow(label: label, value: value),
            ),
          ],
          for (final (index, (label, value)) in tagRows.indexed) ...[
            if (index > 0 || rows.isNotEmpty)
              const Divider(height: 1, color: AppColors.neutral100),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Text(label, style: AppTypography.dataLabel),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: value,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Una fila de [DataList].
class _DataRow extends StatelessWidget {
  const _DataRow({required this.label, required this.value});

  final String label;
  final String value;

  static const double _gap = AppSpacing.md;

  /// Palabras desde las que un valor es texto y se parte junto a la
  /// etiqueta.
  static const _minWrappingWords = 3;

  /// Caracteres seguidos sin espacio desde los que el valor va debajo de la
  /// etiqueta, como `Datos` del kit (KIT-04): un correo, un numero de
  /// planilla o un usuario largo no caben bien al lado.
  static const _longTokenLength = 17;

  double _width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final labelText = Text(label, style: AppTypography.dataLabel);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final labelWidth = _width(context, label, AppTypography.dataLabel);
        final valueWidth = _width(context, value, AppTypography.dataValue);

        // Al lado de la etiqueta si entra en una linea, o si es un texto de
        // varias palabras que se parte entre palabras sin cortar ninguna.
        // Con dos o menos ("Bs. 1.250,00", "V-12.345.678") se trata como un
        // dato que no se parte.
        final besideWidth = maxWidth - labelWidth - _gap;
        final fitsBeside = valueWidth <= besideWidth;
        final words = value.trim().split(RegExp(r'\s+'));
        final hasLongToken = words.any(
          (word) => word.length >= _longTokenLength,
        );
        final wrapsBeside =
            words.length >= _minWrappingWords &&
            labelWidth <= maxWidth / 2 &&
            words.every(
              (word) =>
                  _width(context, word, AppTypography.dataValue) <= besideWidth,
            );

        if (!hasLongToken && (fitsBeside || wrapsBeside)) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              labelText,
              const SizedBox(width: _gap),
              Expanded(
                child: Text(
                  value,
                  style: AppTypography.dataValue,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          );
        }
        // Debajo, alineado a la izquierda (KIT-04).
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            labelText,
            Text(value, style: AppTypography.dataValue),
          ],
        );
      },
    );
  }
}
