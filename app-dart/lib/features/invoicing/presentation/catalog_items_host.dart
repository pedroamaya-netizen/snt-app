import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/presentation/catalog_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_browse_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_item_support.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_product_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_items_editor.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';

/// Mi catalogo en una pantalla que edita items: el asistente de factura y
/// proforma, y el cobro rapido. Las notas y la contingencia no lo usan.
///
/// Junta lo que hacen las dos pantallas con el catalogo para no repetirlo:
/// elegir una sugerencia (un producto llena descripcion y alicuota y deja el
/// precio; un combo entra como una linea por producto), «Buscar en mi
/// catálogo», «Guardar en mi catálogo», «Quitar combo» y los usos al
/// emitir. Los items son de la pantalla; aqui solo se modifican dentro de
/// `setState`.
mixin CatalogItemsHost<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  /// Los items en edicion de la pantalla (la misma lista, no una copia).
  List<ContingencyItemDraft> get catalogItems;

  /// Un item vacio nuevo, con un id que no se repite.
  ContingencyItemDraft newBlankItem();

  /// Un id de item que no se repite.
  int nextItemId();

  /// La tasa BCV vigente de [currency] (codigo ISO: `USD`, `EUR`), o `null`
  /// si hoy no hay. Con ella un precio del catalogo en divisas pasa a
  /// bolivares.
  ExchangeRate? catalogRateOf(String currency);

  /// Si [item] sigue como se creo: «Buscar en mi catálogo» lo reemplaza en
  /// vez de dejarlo vacio arriba de lo agregado.
  bool isBlankItem(ContingencyItemDraft item) =>
      item.origin == null &&
      item.priceCents <= 0 &&
      item.description.text.trim().isEmpty;

  int _groups = 0;

  /// El soporte del catalogo para el editor, o `null` mientras no hay
  /// catalogo (cargando o con error: entonces el editor es el de siempre).
  /// Se llama desde `build`: observa el catalogo.
  ItemsCatalog? watchItemsCatalog() {
    final catalog = ref.watch(catalogProvider).value;
    final index = ref.watch(catalogIndexProvider);
    if (catalog == null || index == null) return null;
    return ItemsCatalog(
      catalog: catalog,
      index: index,
      onPick: (id, match) => _pick(catalog, id, match),
      onBrowse: () => unawaited(_browse(catalog)),
      onSave: (id) => unawaited(_save(catalog, id)),
      onRemoveCombo: _removeCombo,
    );
  }

  /// Lo que salio del catalogo en los items de ahora, para los usos.
  CatalogUsage get catalogUsage => CatalogUsage(
    productIds: {
      for (final d in catalogItems)
        if (d.origin case final origin?) origin.productId,
    },
    comboIds: {
      for (final d in catalogItems)
        if (d.origin?.combo case final combo?) combo.id,
    },
  );

  /// Suma los usos de [usage] tras emitir con exito. No espera ni falla: si
  /// el core no los recibe, la factura ya esta emitida.
  void recordCatalogUsage(CatalogUsage usage) {
    if (usage.isEmpty) return;
    unawaited(ref.read(catalogProvider.notifier).recordUsage(usage));
  }

  CatalogOrigin _origin(
    Catalog catalog,
    CatalogProduct product, [
    CatalogComboOrigin? combo,
  ]) => CatalogOrigin(
    productId: product.id,
    section: catalog.sectionName(product.sectionId),
    combo: combo,
  );

  ContingencyItemDraft _line(
    Catalog catalog,
    CatalogProduct product,
    int quantity, [
    CatalogComboOrigin? combo,
  ]) => ContingencyItemDraft.fromCatalog(
    id: nextItemId(),
    description: product.name,
    vat: product.vat,
    quantity: quantity.toDouble(),
    origin: _origin(catalog, product, combo),
    priceCents: catalogPriceInBolivares(product, catalogRateOf),
  );

  /// Una linea por producto de [combo], agrupadas.
  List<ContingencyItemDraft> _comboLines(Catalog catalog, CatalogCombo combo) {
    final group = CatalogComboOrigin(
      id: combo.id,
      name: combo.name,
      group: 'g${_groups++}',
    );
    return [
      for (final (product, quantity) in catalog.componentsOf(combo))
        _line(catalog, product, lineQuantityOf(quantity), group),
    ];
  }

  void _pick(Catalog catalog, int itemId, CatalogMatch match) {
    final items = catalogItems;
    final i = items.indexWhere((d) => d.id == itemId);
    if (i < 0) return;
    setState(() {
      switch (match) {
        case ProductMatch(:final product):
          final item = items[i];
          item.description.text = product.name;
          item
            ..vat = product.vat
            ..origin = _origin(catalog, product)
            ..suggesting = false;
          // Con precio guardado la linea sale lista; sin el (o sin tasa para
          // pasarlo a bolivares) se deja lo que ya habia escrito.
          if (catalogPriceInBolivares(product, catalogRateOf)
              case final cents?) {
            item.price.text = textOfCents(cents);
          }
        case ComboMatch(:final combo):
          final lines = _comboLines(catalog, combo);
          if (lines.isEmpty) return;
          items.removeAt(i).dispose();
          items.insertAll(i, lines);
      }
    });
  }

  Future<void> _browse(Catalog catalog) async {
    final selection = await showCatalogBrowseSheet(context, catalog);
    if (selection == null || !mounted) return;
    final lines = [
      for (final (product, quantity) in selection.products)
        _line(catalog, product, quantity),
      for (final combo in selection.combos) ..._comboLines(catalog, combo),
    ];
    if (lines.isEmpty) return;
    setState(() {
      final items = catalogItems;
      for (final blank in items.where(isBlankItem).toList()) {
        items.remove(blank);
        blank.dispose();
      }
      items.addAll(lines);
    });
  }

  Future<void> _save(Catalog catalog, int itemId) async {
    final item = catalogItems.where((d) => d.id == itemId).firstOrNull;
    if (item == null) return;
    final saved = await showCatalogProductSheet(
      context,
      initialName: item.description.text.trim(),
      initialVat: item.vat,
      // El precio escrito en la linea esta en bolivares.
      initialPriceCents: item.priceCents > 0 ? item.priceCents : null,
    );
    if (saved == null || !mounted) return;
    setState(() {
      item.description.text = saved.name;
      item
        ..vat = saved.vat
        ..suggesting = false
        ..origin = CatalogOrigin(
          productId: saved.id,
          // La seccion pudo crearse al guardar: se lee del catalogo nuevo.
          section: ref
              .read(catalogProvider)
              .value
              ?.sectionName(saved.sectionId),
        );
    });
    showAppToast(context, 'Guardado en Mi catálogo');
  }

  void _removeCombo(String group) => setState(() {
    final items = catalogItems;
    for (final line
        in items.where((d) => d.origin?.combo?.group == group).toList()) {
      items.remove(line);
      line.dispose();
    }
    if (items.isEmpty) items.add(newBlankItem());
  });
}
