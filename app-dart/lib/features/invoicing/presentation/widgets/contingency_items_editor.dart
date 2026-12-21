import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/quantity_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_item_support.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/quantity_stepper.dart';
import 'package:seniat/features/invoicing/presentation/widgets/side_by_side.dart';
import 'package:seniat/features/invoicing/presentation/widgets/vat_suggestion_box.dart';

/// Un item en edicion: sus controladores y su alicuota.
///
/// Lo posee el formulario; [id] identifica la fila para marcar el dato
/// dudoso aunque se agreguen o quiten otras.
class ContingencyItemDraft {
  /// Crea el item vacio.
  ContingencyItemDraft({required this.id, this.vat = VatRate.general})
    : description = TextEditingController(),
      quantity = TextEditingController(text: '1'),
      price = TextEditingController();

  /// Crea el item con un producto de Mi catalogo: su nombre, su alicuota y
  /// la cantidad. El precio es el que el producto guarda, ya en bolivares
  /// ([priceCents]); vacio si no lo guarda o no hay tasa para pasarlo.
  ContingencyItemDraft.fromCatalog({
    required this.id,
    required String description,
    required this.vat,
    required this.origin,
    double quantity = 1,
    int? priceCents,
  }) : description = TextEditingController(text: description),
       quantity = TextEditingController(text: formatQuantity(quantity)),
       price = TextEditingController(text: textOfCents(priceCents ?? 0)),
       showsQuantity = quantity != 1;

  /// Crea el item con lo que leyo el OCR.
  ContingencyItemDraft.read(ReadItem item, {required this.id})
    : vat = item.vat,
      description = TextEditingController(text: item.description),
      quantity = TextEditingController(
        text: formatQuantity(item.quantity.toDouble()),
      ),
      price = TextEditingController(text: textOfCents(item.priceCents));

  /// Identificador de la fila.
  final int id;

  /// Concepto.
  final TextEditingController description;

  /// Cantidad.
  final TextEditingController quantity;

  /// Precio unitario sin IVA.
  final TextEditingController price;

  /// Alicuota del IVA.
  VatRate vat;

  /// De que producto de Mi catalogo salio, o `null` si se escribio a mano.
  /// Solo de pantalla: no viaja al core.
  CatalogOrigin? origin;

  /// Si muestra las sugerencias del catalogo: se escribio en la descripcion
  /// y todavia no se eligio nada ni se cerro la lista.
  bool suggesting = false;

  /// Si la persona escribio en la descripcion: solo entonces se ofrece
  /// «Guardar en mi catálogo» (el concepto propuesto del cobro rapido no).
  bool typed = false;

  /// En el cobro rapido (que no tiene cantidad) muestra la cantidad igual:
  /// la trajo un combo o la busqueda del catalogo y no es 1.
  bool showsQuantity = false;

  /// La cantidad escrita; cero si no hay.
  double get quantityValue => itemQuantityOf(quantity.text) ?? 0;

  /// El precio en centimos.
  int get priceCents => centsOfText(price.text);

  /// Si la fila se puede registrar.
  bool get isValid =>
      description.text.trim().isNotEmpty &&
      itemQuantityProblem(quantity.text) == null &&
      priceCents > 0;

  /// El item de dominio.
  ContingencyItem toItem() => ContingencyItem(
    description: description.text.trim(),
    quantity: quantityValue,
    priceCents: priceCents,
    vat: vat,
  );

  /// Libera los controladores.
  void dispose() {
    description.dispose();
    quantity.dispose();
    price.dispose();
  }
}

/// Los items del papel, editables: descripcion, cantidad, precio y alicuota
/// (G 16 %, R 8 %, E exento; en la factura y la proforma, tambien A 31 %).
///
/// Con [catalog] ofrece Mi catalogo: sugerencias al escribir la
/// descripcion, «Buscar en mi catálogo», los combos agrupados con «Quitar
/// combo» y «Guardar en mi catálogo» bajo un item escrito a mano.
class ContingencyItemsEditor extends StatelessWidget {
  /// Crea el editor.
  const ContingencyItemsEditor({
    required this.items,
    required this.doubtful,
    required this.showErrors,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
    super.key,
    this.addLabel = 'Agregar ítem',
    this.documentStyle = false,
    this.quickStyle = false,
    this.itemTitle = _defaultTitle,
    this.catalog,
    this.fixedLines = false,
    this.suggestVat = false,
  });

  static String _defaultTitle(int index) => 'Ítem ${index + 1}';

  /// Texto del boton que agrega una fila.
  final String addLabel;

  /// El `EditorItems` del prototipo de facturacion (factura, proforma y
  /// notas): cantidad y precio en una fila, la alicuota en un selector y el
  /// monto de la linea. Sin esto queda el editor de la contingencia.
  final bool documentStyle;

  /// El `cobrar` de «Facturar con QR»: concepto, un solo monto sin IVA
  /// (cantidad 1) y la alicuota en un selector de tres. Gana sobre
  /// [documentStyle].
  final bool quickStyle;

  /// Titulo de la fila de indice `index` (desde 0): «Ítem 1», «Concepto uno»...
  final String Function(int index) itemTitle;

  /// Mi catalogo, o `null` para no ofrecerlo (contingencia, o el catalogo
  /// no cargo).
  final ItemsCatalog? catalog;

  /// La factura que cita una orden o guia (flujo unico, U13): las lineas
  /// copian las del despacho 1:1, asi que la descripcion y la cantidad no
  /// se editan y no se agregan ni se quitan filas. El precio y la alicuota
  /// si. Solo con [documentStyle]; no ofrece el catalogo.
  final bool fixedLines;

  /// Sugiere la alicuota segun lo que se escribe y el precio (18/12): un
  /// aviso «Alícuota sugerida» y las categorias. Solo con [documentStyle] o
  /// [quickStyle] y sin [fixedLines]; la contingencia no lo usa.
  final bool suggestVat;

  /// Las filas.
  final List<ContingencyItemDraft> items;

  /// Ids de las filas que el OCR leyo con duda.
  final Set<int> doubtful;

  /// Muestra los errores de cada fila.
  final bool showErrors;

  /// Algo cambio en la fila `id` (para borrar su marca de duda).
  final ValueChanged<int> onChanged;

  /// Agrega una fila.
  final VoidCallback onAdd;

  /// Quita la fila `id`.
  final ValueChanged<int> onRemove;

  /// Las alicuotas que se ofrecen: la contingencia no tiene la adicional.
  List<VatRate> get _rates => documentStyle || quickStyle
      ? VatRate.pickerRates
      : VatRate.contingencyRates;

  @override
  Widget build(BuildContext context) {
    final catalog = fixedLines ? null : this.catalog;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (catalog != null && _startsGroup(i))
            _ComboHeader(
              combo: items[i].origin!.combo!,
              count: _groupSize(items[i].origin!.combo!.group),
              onRemove: () => catalog.onRemoveCombo(
                items[i].origin!.combo!.group,
              ),
            ),
          _ItemCard(
            index: i,
            item: items[i],
            doubtful: doubtful.contains(items[i].id),
            showErrors: showErrors,
            canRemove: items.length > 1 && !fixedLines,
            documentStyle: documentStyle,
            fixedLines: fixedLines,
            quickStyle: quickStyle,
            suggestVat:
                suggestVat && !fixedLines && (documentStyle || quickStyle),
            rates: _rates,
            catalog: catalog,
            title: itemTitle(i),
            onChanged: () => onChanged(items[i].id),
            onRemove: () => onRemove(items[i].id),
          ),
        ],
        if (documentStyle && fixedLines)
          const SizedBox.shrink()
        else if (documentStyle)
          SideBySide(
            children: [
              AppButton.secondary(
                key: const Key('contingency_item_add'),
                label: addLabel,
                icon: LucideIcons.plus,
                onPressed: onAdd,
              ),
              if (catalog != null)
                AppButton.secondary(
                  key: const Key('catalog_browse'),
                  label: 'Mi catálogo',
                  icon: LucideIcons.search,
                  onPressed: catalog.onBrowse,
                ),
            ],
          )
        else ...[
          if (catalog != null)
            AppButton.secondary(
              key: const Key('catalog_browse'),
              label: 'Buscar en mi catálogo',
              icon: LucideIcons.search,
              onPressed: catalog.onBrowse,
            ),
          AppButton.secondary(
            key: const Key('contingency_item_add'),
            label: addLabel,
            icon: LucideIcons.plus,
            onPressed: onAdd,
          ),
        ],
      ],
    );
  }

  /// Si el item [i] es el primero de su combo.
  bool _startsGroup(int i) {
    final group = items[i].origin?.combo?.group;
    if (group == null) return false;
    return i == 0 || items[i - 1].origin?.combo?.group != group;
  }

  int _groupSize(String group) =>
      items.where((d) => d.origin?.combo?.group == group).length;
}

/// «Combo desayuno, 3 ítems» con «Quitar combo», sobre sus lineas.
class _ComboHeader extends StatelessWidget {
  const _ComboHeader({
    required this.combo,
    required this.count,
    required this.onRemove,
  });

  final CatalogComboOrigin combo;
  final int count;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Wrap(
    key: Key('catalog_combo_${combo.group}'),
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.sm,
    children: [
      Text(
        '${combo.name}, $count ${count == 1 ? 'ítem' : 'ítems'}',
        style: AppTypography.cardTitle,
      ),
      AppTextLink(
        key: Key('catalog_combo_remove_${combo.group}'),
        label: 'Quitar combo',
        icon: LucideIcons.x,
        onPressed: onRemove,
      ),
    ],
  );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.index,
    required this.item,
    required this.doubtful,
    required this.showErrors,
    required this.canRemove,
    required this.documentStyle,
    required this.fixedLines,
    required this.quickStyle,
    required this.suggestVat,
    required this.rates,
    required this.catalog,
    required this.title,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final ContingencyItemDraft item;
  final bool doubtful;
  final bool showErrors;
  final bool canRemove;
  final bool documentStyle;
  final bool fixedLines;
  final bool quickStyle;
  final bool suggestVat;
  final List<VatRate> rates;
  final ItemsCatalog? catalog;
  final String title;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  /// Las alicuotas como las nombra el `Selector` del prototipo.

  /// Escribir en la descripcion abre las sugerencias y le quita el origen
  /// del catalogo: ya no es el producto que se eligio.
  void _descriptionChanged() {
    item
      ..origin = null
      ..suggesting = true
      ..typed = true;
    onChanged();
  }

  /// Lo que va bajo la descripcion cuando hay catalogo: el rotulo del
  /// origen, las sugerencias o «Guardar en mi catálogo».
  List<Widget> get _catalogBelowDescription {
    final catalog = this.catalog;
    if (catalog == null) return const [];
    final origin = item.origin;
    if (origin != null) {
      return [
        Align(
          alignment: Alignment.centerLeft,
          child: StatusTag(
            key: Key('catalog_origin_$index'),
            label: origin.label,
            dot: false,
          ),
        ),
      ];
    }
    final text = item.description.text.trim();
    if (item.suggesting) {
      final matches = catalog.index.search(text);
      if (matches.isNotEmpty) {
        return [
          CatalogSuggestionList(
            keyPrefix: 'catalog_item_$index',
            query: text,
            matches: matches,
            catalog: catalog.catalog,
            onPick: (match) => catalog.onPick(item.id, match),
            onUseTyped: () {
              item.suggesting = false;
              onChanged();
            },
          ),
        ];
      }
    }
    if (!item.typed ||
        text.length < catalogMinQueryLength ||
        catalogHasName(catalog.catalog, text)) {
      return const [];
    }
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: AppTextLink(
          key: Key('catalog_save_$index'),
          label: 'Guardar en mi catálogo',
          icon: LucideIcons.plus,
          onPressed: () => catalog.onSave(item.id),
        ),
      ),
    ];
  }

  Widget get _quantity => AppTextField(
    key: Key('contingency_item_quantity_$index'),
    label: 'Cantidad',
    controller: item.quantity,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}([.,]\d{0,6})?$')),
    ],
    errorText: showErrors ? itemQuantityProblem(item.quantity.text) : null,
    onChanged: (_) => onChanged(),
  );

  Widget _price(String label) => ContingencyMoneyField(
    key: Key('contingency_item_price_$index'),
    label: label,
    controller: item.price,
    errorText: showErrors && item.priceCents <= 0 ? 'Indica el precio.' : null,
    onChanged: (_) => onChanged(),
  );

  List<Widget> get _quickFields => [
    AppTextField(
      key: Key('contingency_item_description_$index'),
      label: 'Concepto',
      controller: item.description,
      onChanged: (_) => _descriptionChanged(),
    ),
    ..._catalogBelowDescription,
    if (item.showsQuantity) _quantity,
    ContingencyMoneyField(
      key: Key('contingency_item_price_$index'),
      label: 'Monto sin IVA',
      helperText: index == 0 ? 'Los decimales se ponen solos.' : null,
      controller: item.price,
      onChanged: (_) => onChanged(),
    ),
    _vatChoice,
    if (suggestVat)
      VatSuggestionBox(item: item, index: index, onChanged: onChanged),
  ];

  Widget get _vatChoice => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.xs,
    children: [
      const Text('IVA', style: AppTypography.fieldLabel),
      SegmentedChoice<VatRate>(
        options: [for (final r in rates) (r, r.label)],
        selected: item.vat,
        keyOf: (r) => 'contingency_item_${index}_vat_${r.code}',
        onSelected: (r) {
          item.vat = r;
          onChanged();
        },
      ),
    ],
  );

  /// La cantidad de una linea fija (copiada del despacho): no se edita.
  Widget get _fixedQuantity => AppTextField(
    key: Key('contingency_item_quantity_$index'),
    label: 'Cantidad',
    controller: item.quantity,
    enabled: false,
  );

  List<Widget> get _documentFields => [
    AppTextField(
      key: Key('contingency_item_description_$index'),
      label: 'Descripción',
      hint: 'Por ejemplo, consultoría',
      controller: item.description,
      enabled: !fixedLines,
      errorText: showErrors && item.description.text.trim().isEmpty
          ? 'Describe el bien o servicio.'
          : null,
      onChanged: (_) => catalog == null ? onChanged() : _descriptionChanged(),
    ),
    ..._catalogBelowDescription,
    // 08/12: la cantidad (- y + dentro del campo) y el precio en la misma
    // fila, con las cajas a la misma altura. Con texto grande o pantalla
    // angosta, uno debajo del otro.
    SideBySide(
      crossAxisAlignment: CrossAxisAlignment.start,
      // Un telefono de 360 dp deja unos 290 px en la tarjeta: tiene que caber.
      minWidth: 260,
      children: [
        if (fixedLines)
          _fixedQuantity
        else
          QuantityStepper(
            keyOf: (name) => 'contingency_item_${name}_$index',
            controller: item.quantity,
            value: item.quantityValue,
            errorText: showErrors
                ? itemQuantityProblem(item.quantity.text)
                : null,
            onChanged: onChanged,
            onStep: (value) {
              item.quantity.text = formatQuantity(value);
              onChanged();
            },
          ),
        ContingencyMoneyField(
          key: Key('contingency_item_price_$index'),
          label: 'Precio de cada uno',
          helperText: 'Sin IVA: se suma al cobrar.',
          controller: item.price,
          errorText: showErrors && item.priceCents <= 0
              ? 'Indica el precio.'
              : null,
          onChanged: (_) => onChanged(),
        ),
      ],
    ),
    // Segmentado y no lista (30/11): las cuatro alicuotas a la vista, como
    // en «Facturar con QR».
    _vatChoice,
    if (suggestVat)
      VatSuggestionBox(item: item, index: index, onChanged: onChanged),
    const Divider(height: 1, color: AppColors.border),
    Row(
      children: [
        const Text('Monto', style: AppTypography.dataLabel),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: BolivaresAmount(
            key: Key('contingency_item_amount_$index'),
            cents: amountCentsOf(item.quantityValue, item.priceCents),
            style: AppTypography.dataValue,
          ),
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: AppTypography.cardTitle),
            ),
            if (canRemove)
              IconButton(
                key: Key('contingency_item_remove_$index'),
                tooltip: 'Quitar el ítem ${index + 1}',
                onPressed: onRemove,
                icon: const AppIcon(
                  LucideIcons.trash2,
                  size: 18,
                  color: AppColors.error,
                ),
              ),
          ],
        ),
        if (quickStyle)
          ..._quickFields
        else if (documentStyle)
          ..._documentFields
        else ...[
          AppTextField(
            key: Key('contingency_item_description_$index'),
            label: 'Descripción',
            hint: 'Producto o servicio',
            controller: item.description,
            errorText: showErrors && item.description.text.trim().isEmpty
                ? 'Escribe la descripción.'
                : null,
            onChanged: (_) => onChanged(),
          ),
          _quantity,
          _price('Precio unitario'),
          SegmentedChoice<VatRate>(
            options: [for (final r in rates) (r, r.label)],
            selected: item.vat,
            keyOf: (r) => 'contingency_item_${index}_vat_${r.code}',
            onSelected: (r) {
              item.vat = r;
              onChanged();
            },
          ),
        ],
        if (doubtful)
          const Align(
            alignment: Alignment.centerLeft,
            child: StatusTag(
              key: Key('contingency_mark_item'),
              label: 'Revisa la descripción y el precio',
              tone: StatusTone.warning,
              dot: false,
            ),
          ),
      ],
    ),
  );
}
