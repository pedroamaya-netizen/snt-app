import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/presentation/catalog_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';

/// Codigo de la opcion «Sin sección» de los selectores de seccion.
const catalogNoSection = '__none';

/// Codigo de la opcion «Crear una sección nueva».
const catalogNewSection = '__new';

/// Las opciones de seccion de un formulario del catalogo: «Sin sección»,
/// cada seccion y, con [allowNew], «Crear una sección nueva».
List<CatalogOption> catalogSectionOptions(
  Catalog catalog, {
  bool allowNew = false,
}) => [
  const CatalogOption(code: catalogNoSection, label: 'Sin sección'),
  for (final s in catalog.sections) CatalogOption(code: s.id, label: s.name),
  if (allowNew)
    const CatalogOption(
      code: catalogNewSection,
      label: 'Crear una sección nueva',
    ),
];

/// Abre el formulario de un producto del catalogo: agregar ([product]
/// `null`) o editar. Devuelve el producto guardado, o `null` si se cerro.
///
/// [initialName], [initialVat] e [initialPriceCents] (en bolivares) lo
/// llenan al guardar un item escrito a mano («Guardar en mi catálogo»). Es una
/// hoja inferior, como los formularios cortos del resto de la app; el panel
/// lateral del prototipo no existe en el telefono.
Future<CatalogProduct?> showCatalogProductSheet(
  BuildContext context, {
  CatalogProduct? product,
  String? initialName,
  VatRate? initialVat,
  String? initialSectionId,
  int? initialPriceCents,
}) => showAppBottomSheet<CatalogProduct>(
  context,
  title: product == null ? 'Agregar producto' : 'Editar producto',
  child: CatalogProductForm(
    product: product,
    initialName: initialName,
    initialVat: initialVat,
    initialSectionId: initialSectionId,
    initialPriceCents: initialPriceCents,
  ),
);

/// El cuerpo de [showCatalogProductSheet]: nombre en la factura, alicuota,
/// precio sin IVA con su moneda (opcional), seccion (con «Crear una sección
/// nueva») y codigo opcional.
///
/// Si ya hay un producto con ese nombre en la misma seccion avisa y ofrece
/// «Guardar igual» o «Ver el existente» (el core lo permite). Al guardar
/// cierra la hoja con el producto.
class CatalogProductForm extends ConsumerStatefulWidget {
  /// Crea el formulario.
  const CatalogProductForm({
    super.key,
    this.product,
    this.initialName,
    this.initialVat,
    this.initialSectionId,
    this.initialPriceCents,
  });

  /// El producto que se edita, o `null` para uno nuevo.
  final CatalogProduct? product;

  /// Nombre con que arranca uno nuevo.
  final String? initialName;

  /// Alicuota con que arranca uno nuevo.
  final VatRate? initialVat;

  /// Seccion con que arranca uno nuevo.
  final String? initialSectionId;

  /// Precio (en bolivares) con que arranca uno nuevo.
  final int? initialPriceCents;

  @override
  ConsumerState<CatalogProductForm> createState() => _CatalogProductFormState();
}

class _CatalogProductFormState extends ConsumerState<CatalogProductForm> {
  late CatalogProduct? _editing = widget.product;
  late final _name = TextEditingController(
    text: widget.product?.name ?? widget.initialName ?? '',
  );
  late final _code = TextEditingController(text: widget.product?.code ?? '');
  late final _price = TextEditingController(
    text: textOfCents(
      widget.product?.priceCents ?? widget.initialPriceCents ?? 0,
    ),
  );
  late CatalogCurrency _currency =
      widget.product?.currency ?? CatalogCurrency.bolivares;
  final _newSection = TextEditingController();
  late VatRate _vat =
      widget.product?.vat ?? widget.initialVat ?? VatRate.general;
  late String _section =
      widget.product?.sectionId ?? widget.initialSectionId ?? catalogNoSection;

  bool _showErrors = false;
  bool _saving = false;
  CatalogProduct? _duplicate;
  bool _acceptDuplicate = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _price.dispose();
    _newSection.dispose();
    super.dispose();
  }

  String? get _nameError {
    final n = _name.text.trim().length;
    return n < 2 || n > 120
        ? 'Escribe el nombre, de 2 a 120 caracteres.'
        : null;
  }

  String? get _newSectionError =>
      _section == catalogNewSection && _newSection.text.trim().isEmpty
      ? 'Escribe el nombre de la sección.'
      : null;

  String? get _sectionId => switch (_section) {
    catalogNoSection || catalogNewSection => null,
    final id => id,
  };

  static CatalogOption _vatOption(VatRate rate) =>
      CatalogOption(code: rate.code, label: rate.optionLabel);

  void _edited() => setState(() {
    _duplicate = null;
    _acceptDuplicate = false;
    _error = null;
  });

  /// «Ver el existente»: el formulario pasa a editar el otro producto.
  void _openDuplicate(CatalogProduct existing) => setState(() {
    _editing = existing;
    _name.text = existing.name;
    _code.text = existing.code ?? '';
    _price.text = textOfCents(existing.priceCents ?? 0);
    _currency = existing.currency;
    _vat = existing.vat;
    _section = existing.sectionId ?? catalogNoSection;
    _duplicate = null;
    _acceptDuplicate = false;
    _showErrors = false;
  });

  Future<void> _save(Catalog? catalog) async {
    if (_saving) return;
    setState(() => _showErrors = true);
    if (_nameError != null || _newSectionError != null) return;
    final name = _name.text.trim();
    if (catalog != null && !_acceptDuplicate) {
      final sectionId = _section == catalogNewSection
          ? sectionNamed(catalog, _newSection.text)?.id
          : _sectionId;
      final existing = duplicateProduct(
        catalog,
        name,
        sectionId,
        exceptId: _editing?.id,
      );
      if (existing != null) {
        setState(() => _duplicate = existing);
        return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final code = _code.text.trim();
    final result = await ref
        .read(catalogProvider.notifier)
        .saveProduct(
          CatalogProductDraft(
            name: name,
            vat: _vat,
            sectionId: _sectionId,
            code: code.isEmpty ? null : code,
            priceCents: centsOfText(_price.text) > 0
                ? centsOfText(_price.text)
                : null,
            currency: _currency,
          ),
          id: _editing?.id,
          newSectionName: _section == catalogNewSection
              ? _newSection.text
              : null,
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
    final catalog = ref.watch(catalogProvider).value;
    final duplicate = _duplicate;
    final sectionOptions = catalogSectionOptions(
      catalog ?? Catalog.empty,
      allowNew: true,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        AppTextField(
          key: const Key('catalog_product_name'),
          label: 'Nombre en la factura',
          hint: 'Por ejemplo, Café molido 500 g',
          helperText: 'Así saldrá en tus facturas.',
          controller: _name,
          inputFormatters: [LengthLimitingTextInputFormatter(120)],
          errorText: _showErrors ? _nameError : null,
          onChanged: (_) => _edited(),
        ),
        CatalogSelectField(
          fieldKey: 'catalog_product_vat',
          label: 'Alícuota del IVA',
          placeholder: 'Elige la alícuota',
          options: [for (final r in VatRate.documentRates) _vatOption(r)],
          value: _vatOption(_vat),
          onChanged: (option) {
            _vat = VatRate.fromCode(option.code) ?? VatRate.general;
            _edited();
          },
          onRetry: () {},
        ),
        CatalogSelectField(
          fieldKey: 'catalog_product_currency',
          label: 'Moneda del precio',
          placeholder: 'Elige la moneda',
          options: [
            for (final c in CatalogCurrency.values)
              CatalogOption(code: c.code, label: c.label),
          ],
          value: CatalogOption(code: _currency.code, label: _currency.label),
          onChanged: (option) {
            _currency =
                CatalogCurrency.fromCode(option.code) ??
                CatalogCurrency.bolivares;
            _edited();
          },
          onRetry: () {},
        ),
        AppTextField(
          key: const Key('catalog_product_price'),
          label: 'Precio sin IVA, en ${_currency.symbol} (opcional)',
          hint: '0,00',
          helperText: _currency == CatalogCurrency.bolivares
              ? 'Así sale listo en tus facturas.'
              : 'Se pasa a bolívares con la tasa BCV del día al facturar.',
          keyboardType: TextInputType.number,
          inputFormatters: const [CentsInputFormatter()],
          controller: _price,
          onChanged: (_) => _edited(),
        ),
        CatalogSelectField(
          fieldKey: 'catalog_product_section',
          label: 'Sección',
          placeholder: 'Elige la sección',
          options: sectionOptions,
          value: sectionOptions.where((o) => o.code == _section).firstOrNull,
          onChanged: (option) {
            _section = option.code;
            _edited();
          },
          onRetry: () {},
        ),
        if (_section == catalogNewSection)
          AppTextField(
            key: const Key('catalog_product_new_section'),
            label: 'Nombre de la sección nueva',
            hint: 'Por ejemplo, Víveres',
            controller: _newSection,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            errorText: _showErrors ? _newSectionError : null,
            onChanged: (_) => _edited(),
          ),
        AppTextField(
          key: const Key('catalog_product_code'),
          label: 'Código (opcional)',
          hint: 'Por ejemplo, VIV-CAF',
          controller: _code,
          inputFormatters: [LengthLimitingTextInputFormatter(40)],
          onChanged: (_) => _edited(),
        ),
        if (duplicate != null) ...[
          InfoBanner.warning(
            key: const Key('catalog_product_duplicate'),
            message:
                'Ya tienes ${duplicate.name} en esta sección. Puedes '
                'guardarlo igual o revisar el que ya está.',
          ),
          AppButton.secondary(
            key: const Key('catalog_product_save_anyway'),
            label: 'Guardar igual',
            onPressed: () {
              _acceptDuplicate = true;
              setState(() => _duplicate = null);
              unawaited(_save(catalog));
            },
          ),
          AppButton.ghost(
            key: const Key('catalog_product_open_duplicate'),
            label: 'Ver el existente',
            expanded: true,
            onPressed: () => _openDuplicate(duplicate),
          ),
        ],
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('catalog_product_error'),
            message: error,
          ),
        AppButton.primary(
          key: const Key('catalog_product_save'),
          label: 'Guardar',
          isLoading: _saving,
          onPressed: () => unawaited(_save(catalog)),
        ),
        AppButton.ghost(
          key: const Key('catalog_product_cancel'),
          label: 'Cancelar',
          expanded: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
