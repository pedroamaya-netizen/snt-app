import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/vat_suggestion_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_items_editor.dart';

/// La alicuota sugerida de un item (18/12), como en la web: segun lo que se
/// escribe en la descripcion y el precio unitario en UT.
///
/// - Si la descripcion es de un bien conocido, un aviso «Alícuota sugerida»
///   con la razon: verde si ya esta elegida, amarillo con «Usar …» si no.
/// - Si todavia no se reconoce, las categorias que empiezan como lo escrito,
///   para elegir una (pone su alicuota y, sin descripcion, su nombre).
///
/// Solo sugiere: nunca cambia la alicuota por su cuenta. No sale en las
/// lineas fijas de un despacho ni en la contingencia (la alicuota sale del
/// papel).
class VatSuggestionBox extends StatelessWidget {
  /// Crea el bloque del item [index].
  const VatSuggestionBox({
    required this.item,
    required this.index,
    required this.onChanged,
    super.key,
  });

  /// El item.
  final ContingencyItemDraft item;

  /// Su posicion (desde 0), para las llaves.
  final int index;

  /// Algo cambio: se redibuja el editor.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final suggestion = suggestVat(item.description.text, item.priceCents);
    if (suggestion != null) return _notice(suggestion);
    final categories = searchVatCategories(item.description.text);
    if (categories.isEmpty) return const SizedBox.shrink();
    return Wrap(
      key: Key('vat_categories_$index'),
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final (i, rule) in categories.indexed)
          ActionChip(
            key: Key('vat_category_${index}_$i'),
            label: Text(
              '${rule.category} · ${rule.rate.label}',
              style: AppTypography.cardDescription,
            ),
            onPressed: () => _useCategory(rule),
          ),
      ],
    );
  }

  Widget _notice(VatSuggestion suggestion) {
    final same = suggestion.rate == item.vat;
    final title = Text(
      'Alícuota sugerida: ${suggestion.rate.label}.',
      style: AppTypography.dataValue,
    );
    final body = Text(
      same
          ? '${suggestion.reason} Ya la tienes seleccionada.'
          : suggestion.reason,
    );
    final child = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        title,
        body,
        if (!same)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton.secondary(
              key: Key('vat_suggestion_use_$index'),
              label: 'Usar ${suggestion.rate.label}',
              size: AppButtonSize.sm,
              expanded: false,
              onPressed: () {
                item.vat = suggestion.rate;
                onChanged();
              },
            ),
          ),
      ],
    );
    return same
        ? InfoBanner.success(key: Key('vat_suggestion_$index'), child: child)
        : InfoBanner.warning(key: Key('vat_suggestion_$index'), child: child);
  }

  void _useCategory(VatRule rule) {
    item.vat = suggestionForRule(rule, item.priceCents).rate;
    if (item.description.text.trim().isEmpty) {
      item.description.text = rule.category;
    }
    onChanged();
  }
}
