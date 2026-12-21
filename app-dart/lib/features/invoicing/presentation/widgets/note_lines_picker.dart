import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/quantity_stepper.dart';
import 'package:seniat/features/invoicing/presentation/widgets/side_by_side.dart';

/// Lo escrito para una linea marcada de la nota: cuantas unidades y el
/// precio de cada una (sin IVA). Lo posee la pantalla, que lo libera con
/// [dispose].
class NoteLineDraft {
  /// Crea el borrador con los valores con que arranca la linea en una nota
  /// [kind] (ver `noteLineDefaultQuantity` y `noteLineDefaultPriceCents`).
  NoteLineDraft.initial(NoteKind kind, FiscalDocumentLine line)
    : quantity = TextEditingController(
        text: '${noteLineDefaultQuantity(kind, line)}',
      ),
      price = TextEditingController(
        text: textOfCents(noteLineDefaultPriceCents(kind, line)),
      );

  /// La cantidad escrita.
  final TextEditingController quantity;

  /// El precio de cada uno, escrito.
  final TextEditingController price;

  /// La cantidad, o 0 si esta vacia.
  int get quantityValue => int.tryParse(quantity.text) ?? 0;

  /// El precio de cada uno en centimos.
  int get priceCents => centsOfText(price.text);

  /// Libera los controladores.
  void dispose() {
    quantity.dispose();
    price.dispose();
  }
}

/// Las lineas de la factura que ajusta una nota: se marcan las que se ajustan
/// y de cada una se escribe cuantas unidades y el precio de cada una (sin
/// IVA). La descripcion y la alicuota quedan las de la factura. Facturadas 2
/// camisas, la nota puede devolver las 2 (QA, 10/12).
///
/// No guarda estado: quien la usa lleva [selected] y los [drafts] de cada
/// linea (por numero de linea) y redibuja con [onToggle] y [onChanged].
class NoteLinesPicker extends StatelessWidget {
  /// Crea la lista.
  const NoteLinesPicker({
    required this.kind,
    required this.lines,
    required this.selected,
    required this.drafts,
    required this.onToggle,
    required this.onChanged,
    super.key,
    this.showErrors = false,
  });

  /// Credito o debito: cambia la etiqueta del precio y sus topes.
  final NoteKind kind;

  /// Las lineas que se pueden ajustar (ver `noteSelectableLines`).
  final List<FiscalDocumentLine> lines;

  /// Numeros de las lineas marcadas.
  final Set<int> selected;

  /// Lo escrito de cada linea marcada, por numero de linea.
  final Map<int, NoteLineDraft> drafts;

  /// Marca o desmarca una linea.
  final void Function(FiscalDocumentLine line, {required bool selected})
  onToggle;

  /// Despues de escribir una cantidad o un precio.
  final VoidCallback onChanged;

  /// Muestra los errores (tras intentar continuar).
  final bool showErrors;

  String get _priceLabel => kind == NoteKind.credit
      ? 'Precio de cada uno que se acredita (sin IVA)'
      : 'Precio de cada uno que se cobra de más (sin IVA)';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        for (final line in lines) _line(line),
        if (showErrors && selected.isEmpty)
          const Text(
            'Elige al menos un ítem de la factura.',
            key: Key('note_lines_empty_error'),
            style: TextStyle(color: AppColors.error),
          ),
      ],
    );
  }

  Widget _line(FiscalDocumentLine line) {
    final isSelected = selected.contains(line.line);
    final draft = drafts[line.line];
    final check = showErrors && isSelected && draft != null;
    final quantityError = check
        ? noteLineQuantityError(kind, line, draft.quantityValue)
        : null;
    final priceError = check && quantityError == null
        ? noteLinePriceError(kind, line, draft.quantityValue, draft.priceCents)
        : null;
    return DecoratedBox(
      key: Key('note_line_${line.line}'),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.brand50 : AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isSelected ? AppColors.brand500 : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            AppCheckbox(
              key: Key('note_line_check_${line.line}'),
              value: isSelected,
              label: line.description,
              onChanged: (value) => onToggle(line, selected: value),
            ),
            Text(
              'Cant. ${_quantity(line.quantity)} · '
              '${formatCents(line.netCents)} · ${line.rateLabel}',
              style: AppTypography.cardDescription,
            ),
            if (isSelected && draft != null) ...[
              SideBySide(
                crossAxisAlignment: CrossAxisAlignment.start,
                minWidth: 260,
                children: [
                  QuantityStepper(
                    keyOf: (name) => 'note_line_${name}_${line.line}',
                    controller: draft.quantity,
                    value: draft.quantityValue.toDouble(),
                    // Las notas siguen con cantidades enteras.
                    decimals: false,
                    max: noteLineMaxQuantity(kind, line),
                    errorText: quantityError,
                    onChanged: onChanged,
                    onStep: (value) {
                      draft.quantity.text = '${value.toInt()}';
                      onChanged();
                    },
                  ),
                  ContingencyMoneyField(
                    key: Key('note_line_value_${line.line}'),
                    label: _priceLabel,
                    controller: draft.price,
                    errorText: priceError,
                    onChanged: (_) => onChanged(),
                  ),
                ],
              ),
              if (draft.quantityValue > 0 && draft.priceCents > 0)
                Text(
                  'Subtotal: '
                  '${formatCents(draft.quantityValue * draft.priceCents)}'
                  ' (sin IVA)',
                  key: Key('note_line_subtotal_${line.line}'),
                  style: AppTypography.cardDescription,
                ),
            ],
          ],
        ),
      ),
    );
  }

  static String _quantity(double q) =>
      q == q.roundToDouble() ? '${q.toInt()}' : '$q'.replaceAll('.', ',');
}
