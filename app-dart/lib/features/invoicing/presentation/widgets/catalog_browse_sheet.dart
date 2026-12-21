import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_combo_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_product_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_search_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/show_more_button.dart';

/// Lo que se eligio en «Buscar en mi catálogo».
class CatalogSelection {
  /// Crea la seleccion.
  const CatalogSelection({required this.products, required this.combos});

  /// Productos elegidos con su cantidad.
  final List<(CatalogProduct, int)> products;

  /// Combos elegidos.
  final List<CatalogCombo> combos;
}

/// Codigo de la lista de combos en «Buscar en mi catálogo».
const _combos = '__combos';

/// La ultima seccion que se abrio: la hoja vuelve a ella, como el prototipo.
String? _lastSection;

/// «Buscar en mi catálogo»: secciones y combos, seleccion multiple con
/// cantidades. Devuelve lo elegido, o `null` si se cerro sin agregar.
Future<CatalogSelection?> showCatalogBrowseSheet(
  BuildContext context,
  Catalog catalog,
) async {
  final picked = _Picked();
  try {
    return await showAppBottomSheet<CatalogSelection>(
      context,
      title: 'Buscar en mi catálogo',
      fixedHeight: true,
      child: _CatalogBrowser(catalog: catalog, picked: picked),
      footer: catalog.isEmpty
          ? null
          : ListenableBuilder(
              listenable: picked,
              builder: (context, _) {
                final n = picked.count;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      '$n ${n == 1 ? 'seleccionado' : 'seleccionados'}',
                      key: const Key('catalog_browse_count'),
                      style: AppTypography.cardDescription,
                    ),
                    AppButton.primary(
                      key: const Key('catalog_browse_add'),
                      label: 'Agregar $n ${n == 1 ? 'ítem' : 'ítems'}',
                      onPressed: n == 0
                          ? null
                          : () => Navigator.of(
                              context,
                            ).pop(picked.selection(catalog)),
                    ),
                  ],
                );
              },
            ),
    );
  } finally {
    picked.dispose();
  }
}

/// Lo marcado en la hoja: lo comparten el cuerpo y el pie.
class _Picked extends ChangeNotifier {
  /// Producto → cantidad.
  final products = <String, int>{};

  /// Combos marcados.
  final combos = <String>{};

  int get count => products.length + combos.length;

  void toggleProduct(String id, {required bool on}) {
    if (on) {
      products[id] = 1;
    } else {
      products.remove(id);
    }
    notifyListeners();
  }

  void setQuantity(String id, int quantity) {
    products[id] = quantity.clamp(1, 99999);
    notifyListeners();
  }

  void toggleCombo(String id, {required bool on}) {
    if (on) {
      combos.add(id);
    } else {
      combos.remove(id);
    }
    notifyListeners();
  }

  CatalogSelection selection(Catalog catalog) => CatalogSelection(
    products: [
      for (final p in catalog.products)
        if (products[p.id] case final quantity?) (p, quantity),
    ],
    combos: [
      for (final c in catalog.combos)
        if (combos.contains(c.id)) c,
    ],
  );
}

/// El cuerpo de «Buscar en mi catálogo».
class _CatalogBrowser extends StatefulWidget {
  const _CatalogBrowser({required this.catalog, required this.picked});

  final Catalog catalog;

  /// Lo marcado; ver [showCatalogBrowseSheet].
  final _Picked picked;

  @override
  State<_CatalogBrowser> createState() => _CatalogBrowserState();
}

class _CatalogBrowserState extends State<_CatalogBrowser> {
  static const _pageSize = 30;

  final _search = TextEditingController();
  late String? _section = _validSection(_lastSection);
  int _shown = _pageSize;

  Catalog get _catalog => widget.catalog;

  String? _validSection(String? id) {
    if (id == null) return null;
    if (id == catalogNoSection ||
        id == _combos ||
        _catalog.sections.any((s) => s.id == id)) {
      return id;
    }
    return null;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(String? section) => setState(() {
    _section = _lastSection = section;
    _shown = _pageSize;
  });

  int _countIn(String? sectionId) =>
      _catalog.products.where((p) => p.sectionId == sectionId).length;

  @override
  Widget build(BuildContext context) {
    if (_catalog.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: AppSpacing.lg),
        child: EmptyStateView(
          key: Key('catalog_browse_empty'),
          icon: LucideIcons.store,
          iconColor: AppColors.neutral500,
          title: 'Tu catálogo está listo para llenarse',
          message:
              'Agrega lo que vendes en Mi catálogo, o guarda un ítem escrito '
              'a mano con Guardar en mi catálogo.',
        ),
      );
    }
    final query = foldText(_search.text.trim());
    return ListenableBuilder(
      listenable: widget.picked,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          DocumentSearchField(
            fieldKey: 'catalog_browse_search',
            hint: 'Busca por nombre o código',
            controller: _search,
            onChanged: (_) => setState(() => _shown = _pageSize),
          ),
          if (query.isNotEmpty)
            ..._results(
              products: [
                for (final p in _catalog.products)
                  if (foldText(p.name).contains(query) ||
                      foldText(p.code ?? '').contains(query))
                    p,
              ],
              combos: [
                for (final c in _catalog.combos)
                  if (foldText(c.name).contains(query)) c,
              ],
            )
          else if (_section == null)
            ..._sections()
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: AppTextLink(
                key: const Key('catalog_browse_back'),
                label: 'Secciones',
                icon: LucideIcons.arrowLeft,
                onPressed: () => _open(null),
              ),
            ),
            Text(_sectionTitle(_section!), style: AppTypography.cardTitle),
            ..._results(
              products: _section == _combos
                  ? const []
                  : [
                      for (final p in _catalog.products)
                        if (p.sectionId ==
                            (_section == catalogNoSection ? null : _section))
                          p,
                    ],
              combos: _section == _combos ? _catalog.combos : const [],
            ),
          ],
        ],
      ),
    );
  }

  String _sectionTitle(String section) => switch (section) {
    _combos => 'Combos',
    catalogNoSection => 'Sin sección',
    _ => _catalog.sectionName(section) ?? 'Sección',
  };

  List<Widget> _sections() {
    final none = _countIn(null);
    final rows = [
      for (final s in _catalog.sections) (s.id, s.name, _countIn(s.id)),
      if (none > 0) (catalogNoSection, 'Sin sección', none),
      if (_catalog.combos.isNotEmpty)
        (_combos, 'Combos', _catalog.combos.length),
    ];
    return [
      for (final (id, name, n) in rows)
        AppCard.listItem(
          key: Key('catalog_browse_section_$id'),
          onTap: () => _open(id),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(child: Text(name, style: AppTypography.dataValue)),
              Text('$n', style: AppTypography.cardDescription),
              const AppIcon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _results({
    required List<CatalogProduct> products,
    required List<CatalogCombo> combos,
  }) {
    final total = combos.length + products.length;
    if (total == 0) {
      return const [
        Text(
          'Prueba con otra palabra o revisa otra sección.',
          key: Key('catalog_browse_no_results'),
          style: AppTypography.cardDescription,
        ),
      ];
    }
    final picked = widget.picked;
    final visibleCombos = combos.take(_shown).toList();
    final visibleProducts = products
        .take(_shown - visibleCombos.length)
        .toList();
    final remaining = total - visibleCombos.length - visibleProducts.length;
    return [
      for (final c in visibleCombos)
        AppCard.listItem(
          key: Key('catalog_browse_combo_${c.id}'),
          child: _Choice(
            label: c.name,
            detail: comboDetail(c),
            value: picked.combos.contains(c.id),
            onChanged: (on) => picked.toggleCombo(c.id, on: on),
          ),
        ),
      for (final p in visibleProducts)
        AppCard.listItem(
          key: Key('catalog_browse_product_${p.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Choice(
                label: p.name,
                detail: productDetail(_catalog, p),
                value: picked.products.containsKey(p.id),
                onChanged: (on) => picked.toggleProduct(p.id, on: on),
              ),
              if (picked.products[p.id] case final quantity?)
                Align(
                  alignment: Alignment.centerRight,
                  child: QuantityStepper(
                    keyPrefix: 'catalog_browse_product_${p.id}',
                    label: '$quantity',
                    itemName: p.name,
                    onLess: quantity > 1
                        ? () => picked.setQuantity(p.id, quantity - 1)
                        : null,
                    onMore: () => picked.setQuantity(p.id, quantity + 1),
                  ),
                ),
            ],
          ),
        ),
      if (remaining > 0)
        ShowMoreButton(
          key: const Key('catalog_browse_more'),
          remaining: remaining,
          pageSize: _pageSize,
          onPressed: () => setState(() => _shown += _pageSize),
        ),
    ];
  }
}

/// Una casilla de area completa con el nombre y, debajo, su detalle.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppCheckbox(value: value, label: label, onChanged: onChanged),
      Padding(
        padding: const EdgeInsets.only(left: AppSpacing.xxl),
        child: Text(detail, style: AppTypography.cardDescription),
      ),
    ],
  );
}
