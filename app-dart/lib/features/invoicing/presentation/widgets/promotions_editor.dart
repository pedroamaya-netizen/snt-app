import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_items_editor.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/option_select_field.dart';

/// Una promocion o regalo que se esta escribiendo: el bien que se regala, el
/// monto que se rebaja (con IVA) y el texto con que sale en la factura, como
/// una linea en negativo (18/12).
class PromotionDraft {
  /// Crea la promocion vacia.
  PromotionDraft({required this.id, this.itemId})
    : amount = TextEditingController(),
      description = TextEditingController();

  /// Identificador de la promocion.
  final int id;

  /// El `id` del [ContingencyItemDraft] al que se aplica, o `null` si
  /// todavia no se eligio.
  int? itemId;

  /// Monto que se rebaja, en bolivares y con IVA.
  final TextEditingController amount;

  /// Texto con que sale en la factura: «Promoción 2x1».
  final TextEditingController description;

  /// El monto en centimos.
  int get amountCents => centsOfText(amount.text);

  /// Libera los controladores.
  void dispose() {
    amount.dispose();
    description.dispose();
  }
}

/// Lo que le falta a [promotion] para poder emitir, o `null` si esta
/// completa. [items] son los items del documento.
String? promotionProblem(
  PromotionDraft promotion,
  List<ContingencyItemDraft> items,
) {
  final item = _itemOf(promotion, items);
  if (item == null) return 'Elige el producto.';
  return discountAmountProblem(
        promotion.amountCents,
        promotionCapCents(item.toItem()),
      ) ??
      discountDescriptionProblem(promotion.description.text);
}

ContingencyItemDraft? _itemOf(
  PromotionDraft promotion,
  List<ContingencyItemDraft> items,
) {
  for (final item in items) {
    if (item.id == promotion.itemId) return item;
  }
  return null;
}

/// Los items de dominio de [items]. El bien regalado va como un item normal,
/// con su IVA: la promocion no lo cambia ([promotionsOf]).
List<ContingencyItem> itemsOf(List<ContingencyItemDraft> items) => [
  for (final draft in items) draft.toItem(),
];

/// Las promociones y regalos de [promotions] como lineas en negativo: cada
/// una con el numero de la linea (desde 1) de su bien en [items]. Una
/// promocion sin bien o sin monto no cuenta.
List<DocumentPromotion> promotionsOf(
  List<ContingencyItemDraft> items,
  List<PromotionDraft> promotions,
) => [
  for (final promotion in promotions)
    if (promotion.amountCents > 0 &&
        items.indexWhere((i) => i.id == promotion.itemId) >= 0)
      DocumentPromotion(
        description: promotion.description.text.trim(),
        amountCents: promotion.amountCents,
        giftLine: items.indexWhere((i) => i.id == promotion.itemId) + 1,
      ),
];

/// Lo que explica el bloque: una linea en negativo que rebaja el total.
const promotionsExplanation =
    'El producto que regalas sale como un ítem normal, con su IVA. La '
    'promoción es una línea en negativo que rebaja lo que se paga, sin '
    'cambiar la base imponible ni el IVA. Un regalo es el precio completo '
    'del producto con su IVA.';

/// «Promociones y regalos» de la factura y la proforma (18/12, como la web):
/// cada uno es una linea en negativo sobre un item, con un monto (con IVA)
/// que no pasa del precio del item con su IVA y el texto con que sale en la
/// factura. No rebaja la base imponible ni el IVA, solo lo que se paga. Un
/// item admite una sola promocion, asi que el selector no ofrece los que ya
/// tienen una.
///
/// No guarda estado: la pantalla es duena de [promotions] y redibuja con
/// [onChanged], [onAdd] y [onRemove].
class PromotionsEditor extends StatelessWidget {
  /// Crea el bloque.
  const PromotionsEditor({
    required this.items,
    required this.promotions,
    required this.showErrors,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
    super.key,
  });

  /// Los items del documento.
  final List<ContingencyItemDraft> items;

  /// Las promociones escritas.
  final List<PromotionDraft> promotions;

  /// Si se muestran los errores de lo que falta.
  final bool showErrors;

  /// Algo cambio.
  final VoidCallback onChanged;

  /// «Agregar promoción».
  final VoidCallback onAdd;

  /// «Quitar», con el id de la promocion.
  final ValueChanged<int> onRemove;

  static String _itemLabel(ContingencyItemDraft item, int index) {
    final name = item.description.text.trim();
    return '${index + 1}. ${name.isEmpty ? 'Ítem ${index + 1}' : name}';
  }

  /// Los items que se pueden elegir en [promotion]: los que no tienen otra.
  List<(ContingencyItemDraft, String)> _choices(PromotionDraft promotion) {
    final taken = {
      for (final p in promotions)
        if (p.id != promotion.id && p.itemId != null) p.itemId,
    };
    return [
      for (final (i, item) in items.indexed)
        if (!taken.contains(item.id)) (item, _itemLabel(item, i)),
    ];
  }

  /// Sin promociones es solo el enlace, para no alargar el paso de los
  /// items; con alguna, la tarjeta con la explicacion y cada promocion.
  @override
  Widget build(BuildContext context) {
    final canAdd = promotions.length < items.length;
    if (promotions.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: AppTextLink(
          key: const Key('promotion_add'),
          label: 'Agregar una promoción o regalo',
          icon: LucideIcons.plus,
          contentAlignment: Alignment.centerLeft,
          onPressed: onAdd,
        ),
      );
    }
    return AppCard(
      key: const Key('promotions_card'),
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          const Text('Promociones y regalos', style: AppTypography.cardTitle),
          const Text(
            promotionsExplanation,
            key: Key('promotions_explanation'),
            style: AppTypography.cardDescription,
          ),
          for (final promotion in promotions) _promotion(promotion),
          if (canAdd)
            AppTextLink(
              key: const Key('promotion_add'),
              label: 'Agregar otra',
              icon: LucideIcons.plus,
              contentAlignment: Alignment.centerLeft,
              onPressed: onAdd,
            ),
        ],
      ),
    );
  }

  Widget _promotion(PromotionDraft promotion) {
    final choices = _choices(promotion);
    final item = _itemOf(promotion, items);
    final lineCents = item == null ? 0 : promotionCapCents(item.toItem());
    final selected = [
      for (final (choice, label) in choices)
        if (choice.id == promotion.itemId) label,
    ];
    final id = promotion.id;
    final amountError = item == null
        ? null
        : discountAmountProblem(promotion.amountCents, lineCents);
    return Column(
      key: Key('promotion_$id'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        OptionSelectField(
          fieldKey: 'promotion_${id}_item',
          label: 'Producto',
          placeholder: 'Elige el producto',
          options: [for (final (_, label) in choices) label],
          value: selected.isEmpty ? null : selected.first,
          onChanged: (label) {
            for (final (choice, text) in choices) {
              if (text == label) promotion.itemId = choice.id;
            }
            onChanged();
          },
        ),
        if (showErrors && item == null)
          Text(
            'Elige el producto.',
            key: Key('promotion_${id}_item_error'),
            style: AppTypography.cardDescription.copyWith(
              color: AppColors.error,
            ),
          ),
        ContingencyMoneyField(
          key: Key('promotion_${id}_amount'),
          label: 'Monto de la promoción (con IVA)',
          controller: promotion.amount,
          helperText: lineCents > 0
              ? 'Hasta ${formatCents(lineCents)}, el precio del producto con '
                    'su IVA. Para un regalo, el monto completo.'
              : null,
          errorText: showErrors || promotion.amountCents > lineCents
              ? amountError
              : null,
          onChanged: (_) => onChanged(),
        ),
        AppTextField(
          key: Key('promotion_${id}_text'),
          label: 'Cómo sale en la factura',
          hint: 'Promoción 2x1',
          controller: promotion.description,
          inputFormatters: [
            LengthLimitingTextInputFormatter(maxDiscountDescriptionLength),
          ],
          errorText: showErrors
              ? discountDescriptionProblem(promotion.description.text)
              : null,
          onChanged: (_) => onChanged(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: AppTextLink(
            key: Key('promotion_${id}_remove'),
            label: 'Quitar',
            icon: LucideIcons.trash2,
            onPressed: () => onRemove(id),
          ),
        ),
      ],
    );
  }
}
