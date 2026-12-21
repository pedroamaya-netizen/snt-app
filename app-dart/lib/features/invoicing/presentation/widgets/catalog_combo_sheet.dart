import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/presentation/catalog_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_product_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_search_field.dart';

/// Abre el formulario de un combo: nuevo ([combo] `null`) o editar.
/// Devuelve el combo guardado, o `null` si se cerro.
Future<CatalogCombo?> showCatalogComboSheet(
  BuildContext context, {
  CatalogCombo? combo,
}) => showAppBottomSheet<CatalogCombo>(
  context,
  title: combo == null ? 'Nuevo combo' : 'Editar combo',
  fixedHeight: true,
  child: CatalogComboForm(combo: combo),
);

/// El cuerpo de [showCatalogComboSheet]: nombre, seccion y sus productos
/// (de 2 a 50), cada uno con su cantidad y «Quitar».
class CatalogComboForm extends ConsumerStatefulWidget {
  /// Crea el formulario.
  const CatalogComboForm({super.key, this.combo});

  /// El combo que se edita, o `null` para uno nuevo.
  final CatalogCombo? combo;

  @override
  ConsumerState<CatalogComboForm> createState() => _CatalogComboFormState();
}

class _CatalogComboFormState extends ConsumerState<CatalogComboForm> {
  static const _maxComponents = 50;
  static const _maxQuantity = 999999.0;

  late final _name = TextEditingController(text: widget.combo?.name ?? '');
  final _search = TextEditingController();
  late String _section = widget.combo?.sectionId ?? catalogNoSection;

  /// Productos elegidos y su cantidad, en orden.
  late final List<CatalogComboComponent> _components = [
    ...?widget.combo?.components,
  ];

  bool _showErrors = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  String? get _nameError {
    final n = _name.text.trim().length;
    return n < 2 || n > 120
        ? 'Escribe el nombre, de 2 a 120 caracteres.'
        : null;
  }

  String? get _componentsError =>
      _components.length < 2 ? 'Elige al menos dos productos.' : null;

  void _add(CatalogProduct product) => setState(() {
    if (_components.length >= _maxComponents) return;
    if (_components.any((c) => c.productId == product.id)) return;
    _components.add(
      CatalogComboComponent(productId: product.id, quantity: 1),
    );
    _search.clear();
    _error = null;
  });

  void _setQuantity(int index, double quantity) => setState(() {
    final c = _components[index];
    _components[index] = CatalogComboComponent(
      productId: c.productId,
      quantity: quantity.clamp(1, _maxQuantity),
    );
  });

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _showErrors = true);
    if (_nameError != null || _componentsError != null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref
        .read(catalogProvider.notifier)
        .saveCombo(
          CatalogComboDraft(
            name: _name.text.trim(),
            sectionId: _section == catalogNoSection ? null : _section,
            components: List.of(_components),
          ),
          id: widget.combo?.id,
        );
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        Navigator.of(context).pop(value);
      case Error(:final failure):
        setState(() {
          _saving = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider).value ?? Catalog.empty;
    final index = ref.watch(catalogIndexProvider);
    final sectionOptions = catalogSectionOptions(catalog);
    final chosen = {for (final c in _components) c.productId};
    final matches = [
      if (index != null)
        for (final m in index.search(_search.text, limit: 20))
          if (m case ProductMatch(:final product)
              when !chosen.contains(product.id))
            product,
    ].take(catalogSuggestionLimit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        AppTextField(
          key: const Key('catalog_combo_name'),
          label: 'Nombre del combo',
          hint: 'Por ejemplo, Combo desayuno',
          controller: _name,
          inputFormatters: [LengthLimitingTextInputFormatter(120)],
          errorText: _showErrors ? _nameError : null,
          onChanged: (_) => setState(() => _error = null),
        ),
        CatalogSelectField(
          fieldKey: 'catalog_combo_section',
          label: 'Sección',
          placeholder: 'Elige la sección',
          options: sectionOptions,
          value: sectionOptions.where((o) => o.code == _section).firstOrNull,
          onChanged: (option) => setState(() => _section = option.code),
          onRetry: () {},
        ),
        const Text('Productos', style: AppTypography.fieldLabel),
        for (final (i, component) in _components.indexed)
          _ComponentRow(
            index: i,
            name: catalog.product(component.productId)?.name ?? 'Producto',
            quantity: component.quantity,
            onLess: component.quantity > 1
                ? () => _setQuantity(i, component.quantity - 1)
                : null,
            onMore: () => _setQuantity(i, component.quantity + 1),
            onRemove: () => setState(() => _components.removeAt(i)),
          ),
        if (_showErrors && _componentsError != null)
          InfoBanner.error(
            key: const Key('catalog_combo_components_error'),
            message: _componentsError,
          ),
        DocumentSearchField(
          fieldKey: 'catalog_combo_search',
          hint: 'Busca un producto para agregarlo',
          controller: _search,
          onChanged: (_) => setState(() {}),
        ),
        for (final product in matches)
          AppCard.listItem(
            key: Key('catalog_combo_add_${product.id}'),
            onTap: () => _add(product),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.dataValue,
                      ),
                      Text(
                        productDetail(catalog, product),
                        style: AppTypography.cardDescription,
                      ),
                    ],
                  ),
                ),
                const AppIcon(
                  LucideIcons.plus,
                  size: 18,
                  color: AppColors.blue,
                ),
              ],
            ),
          ),
        const Text(
          'En la factura entra cada producto como un ítem con su propio '
          'IVA; el precio lo escribes en cada factura.',
          style: AppTypography.cardDescription,
        ),
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('catalog_combo_error'),
            message: error,
          ),
        AppButton.primary(
          key: const Key('catalog_combo_save'),
          label: 'Guardar',
          isLoading: _saving,
          onPressed: () => unawaited(_save()),
        ),
        AppButton.ghost(
          key: const Key('catalog_combo_cancel'),
          label: 'Cancelar',
          expanded: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Un producto del combo: nombre, cantidad con − y +, y «Quitar».
class _ComponentRow extends StatelessWidget {
  const _ComponentRow({
    required this.index,
    required this.name,
    required this.quantity,
    required this.onLess,
    required this.onMore,
    required this.onRemove,
  });

  final int index;
  final String name;
  final double quantity;
  final VoidCallback? onLess;
  final VoidCallback onMore;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => AppCard.listItem(
    key: Key('catalog_combo_component_$index'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(name, style: AppTypography.dataValue),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            QuantityStepper(
              keyPrefix: 'catalog_combo_component_$index',
              label: formatQuantity(quantity),
              itemName: name,
              onLess: onLess,
              onMore: onMore,
            ),
            AppButton.destructiveGhost(
              key: Key('catalog_combo_component_${index}_remove'),
              label: 'Quitar',
              onPressed: onRemove,
            ),
          ],
        ),
      ],
    ),
  );
}

/// Cantidad con «−» y «+»: la del combo y la de «Buscar en mi catálogo».
class QuantityStepper extends StatelessWidget {
  /// Crea el control.
  const QuantityStepper({
    required this.keyPrefix,
    required this.label,
    required this.itemName,
    required this.onLess,
    required this.onMore,
    super.key,
  });

  /// Base de las claves de test: `<keyPrefix>_less` y `<keyPrefix>_more`.
  final String keyPrefix;

  /// La cantidad, ya escrita.
  final String label;

  /// Nombre de lo que se cuenta, para el lector de pantalla.
  final String itemName;

  /// Resta uno; `null` lo deshabilita.
  final VoidCallback? onLess;

  /// Suma uno.
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        key: Key('${keyPrefix}_less'),
        tooltip: 'Uno menos de $itemName',
        onPressed: onLess,
        icon: const AppIcon(LucideIcons.circleMinus, size: 20),
      ),
      Semantics(
        label: 'Cantidad $label',
        excludeSemantics: true,
        child: Text(
          label,
          key: Key('${keyPrefix}_quantity'),
          style: AppTypography.dataValue,
        ),
      ),
      IconButton(
        key: Key('${keyPrefix}_more'),
        tooltip: 'Uno más de $itemName',
        onPressed: onMore,
        icon: const AppIcon(LucideIcons.plus, size: 20),
      ),
    ],
  );
}
