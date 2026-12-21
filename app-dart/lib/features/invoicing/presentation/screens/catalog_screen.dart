import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/skeleton.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';
import 'package:seniat/features/invoicing/presentation/catalog_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/catalog_import_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_combo_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/catalog_product_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_search_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';
import 'package:seniat/features/invoicing/presentation/widgets/show_more_button.dart';

/// Codigo del filtro «Todas».
const _all = '__all';

/// Codigo del filtro «Combos».
const _combos = '__combos';

const _comboDeleteNote =
    'Sus productos siguen en tu catálogo. Las facturas ya emitidas no '
    'cambian.';

/// «Mi catálogo»: lo que el contribuyente vende o los servicios que presta,
/// para facturar mas rapido. Es la vista de celular del prototipo
/// (`Catalogo.tsx`, 375 px): la seccion se elige en un selector, la lista va
/// en tarjetas y abajo queda fija una barra con «Agregar producto» y «Más
/// acciones» (nuevo combo, nueva seccion, renombrar o eliminar la seccion).
///
/// «Importar desde Excel» no esta: la app no tiene como elegir un archivo
/// sin un paquete nuevo (ver la doc de la feature).
///
/// No navega: solo recibe [onBack].
class CatalogScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CatalogScreen({super.key, this.onBack});

  /// Volver. Sin callback no hay flecha.
  final VoidCallback? onBack;

  /// Cuantos elementos se agregan con cada «Ver más».
  static const pageSize = 30;

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _search = TextEditingController();
  String _filter = _all;
  int _shown = CatalogScreen.pageSize;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  CatalogNotifier get _notifier => ref.read(catalogProvider.notifier);

  void _setFilter(String filter) => setState(() {
    _filter = filter;
    _shown = CatalogScreen.pageSize;
  });

  void _showAll() {
    _search.clear();
    _setFilter(_all);
  }

  // ─── acciones ────────────────────────────────────────────────────────────

  Future<void> _addProduct() async {
    final section = switch (_filter) {
      _all || _combos || catalogNoSection => null,
      final id => id,
    };
    final saved = await showCatalogProductSheet(
      context,
      initialSectionId: section,
    );
    if (saved != null && mounted) showAppToast(context, 'Producto guardado');
  }

  Future<void> _editProduct(CatalogProduct product) async {
    final saved = await showCatalogProductSheet(context, product: product);
    if (saved != null && mounted) showAppToast(context, 'Producto guardado');
  }

  Future<void> _editCombo([CatalogCombo? combo]) async {
    final saved = await showCatalogComboSheet(context, combo: combo);
    if (saved != null && mounted) showAppToast(context, 'Combo guardado');
  }

  Future<void> _deleteProduct(Catalog catalog, CatalogProduct product) async {
    final combos = catalog.combosWith(product.id);
    final gone = [
      for (final c in combos)
        if (catalog.componentsOf(c).length <= 2) c.name,
    ];
    await _confirmDelete(
      title: '¿Eliminar ${product.name}?',
      lines: [
        'Las facturas ya emitidas conservan este ítem tal como salió.',
        if (combos.isNotEmpty)
          'También sale de: ${combos.map((c) => c.name).join(', ')}.',
        if (gone.isNotEmpty)
          'Queda con un solo producto y se elimina: ${gone.join(', ')}.',
      ],
      onConfirm: () => _notifier.deleteProduct(product.id),
      done: 'Producto eliminado',
    );
  }

  Future<void> _deleteCombo(CatalogCombo combo) => _confirmDelete(
    title: '¿Eliminar ${combo.name}?',
    lines: const [_comboDeleteNote],
    onConfirm: () => _notifier.deleteCombo(combo.id),
    done: 'Combo eliminado',
  );

  Future<void> _deleteSection(Catalog catalog, CatalogSection section) {
    final n = catalog.products.where((p) => p.sectionId == section.id).length;
    return _confirmDelete(
      title: '¿Eliminar la sección ${section.name}?',
      lines: [
        if (n > 0)
          'Sus $n ${n == 1 ? 'producto pasa' : 'productos pasan'} a Sin '
              'sección.'
        else
          'La sección está vacía.',
      ],
      onConfirm: () async {
        final result = await _notifier.deleteSection(section.id);
        if (result is Success<void> && mounted) _setFilter(_all);
        return result;
      },
      done: 'Sección eliminada',
    );
  }

  Future<void> _confirmDelete({
    required String title,
    required List<String> lines,
    required Future<Result<void>> Function() onConfirm,
    required String done,
  }) async {
    final deleted = await showAppBottomSheet<bool>(
      context,
      title: title,
      child: _ConfirmDelete(lines: lines, onConfirm: onConfirm),
    );
    if ((deleted ?? false) && mounted) showAppToast(context, done);
  }

  Future<void> _nameSection([CatalogSection? section]) async {
    final saved = await showAppBottomSheet<bool>(
      context,
      title: section == null ? 'Nueva sección' : 'Renombrar la sección',
      child: _SectionNameForm(
        initial: section?.name ?? '',
        onSave: (name) async {
          final result = section == null
              ? await _notifier.createSection(name)
              : await _notifier.renameSection(section.id, name);
          return switch (result) {
            Success() => null,
            Error(:final failure) => failure.message,
          };
        },
      ),
    );
    if ((saved ?? false) && mounted) showAppToast(context, 'Sección guardada');
  }

  Future<void> _importFromFile() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CatalogImportScreen()),
    );
  }

  Future<void> _moreActions(Catalog catalog) async {
    final section = catalog.sections.where((s) => s.id == _filter).firstOrNull;
    final action = await showAppBottomSheet<String>(
      context,
      title: 'Más acciones',
      child: Builder(
        builder: (context) {
          Widget option(String key, String label, AppIconData icon) =>
              AppButton.secondary(
                key: Key('catalog_more_$key'),
                label: label,
                icon: icon,
                onPressed: () => Navigator.of(context).pop(key),
              );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              option('combo', 'Nuevo combo', LucideIcons.layoutGrid),
              option('import', 'Importar desde Excel', LucideIcons.upload),
              option('section', 'Nueva sección', LucideIcons.folderOpen),
              if (section != null) ...[
                option('rename', 'Renombrar esta sección', LucideIcons.pencil),
                option('delete', 'Eliminar esta sección', LucideIcons.trash2),
              ],
            ],
          );
        },
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'combo':
        await _editCombo();
      case 'import':
        await _importFromFile();
      case 'section':
        await _nameSection();
      case 'rename' when section != null:
        await _nameSection(section);
      case 'delete' when section != null:
        await _deleteSection(catalog, section);
    }
  }

  // ─── armado ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(catalogProvider);
    final catalog = async.value;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: 'Mi catálogo',
            onBack: widget.onBack,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              // Con la barra de acciones, ella ya deja libre el borde.
              bottom: catalog == null,
              child: ListView(
                key: const Key('catalog_list'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xl,
                ),
                children: [
                  const Text('Mi catálogo', style: AppTypography.taskTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  const Text(
                    'Lo que vendes o los servicios que prestas. Úsalo para '
                    'facturar más rápido.',
                    style: AppTypography.tabSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ...switch ((catalog, async)) {
                    (final Catalog c, _) => _content(c),
                    (_, AsyncError(:final error)) => [
                      InfoBanner.error(
                        key: const Key('catalog_error'),
                        message: failureOf(error).message,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton.secondary(
                        key: const Key('catalog_retry'),
                        label: 'Reintentar',
                        onPressed: _notifier.reload,
                      ),
                    ],
                    _ => const [
                      Skeleton(
                        label: 'Cargando tu catálogo',
                        child: DocumentRowsSkeleton(),
                      ),
                    ],
                  },
                ],
              ),
            ),
          ),
          if (catalog != null)
            BottomActionBar(
              layout: BottomActionLayout.side,
              children: [
                AppButton.secondary(
                  key: const Key('catalog_more'),
                  label: 'Más acciones',
                  icon: LucideIcons.ellipsis,
                  onPressed: () => unawaited(_moreActions(catalog)),
                ),
                AppButton.primary(
                  key: const Key('catalog_add_product'),
                  label: 'Agregar producto',
                  icon: LucideIcons.plus,
                  onPressed: () => unawaited(_addProduct()),
                ),
              ],
            ),
        ],
      ),
    );
  }

  List<CatalogOption> _filters(Catalog catalog) {
    final none = catalog.products.where((p) => p.sectionId == null).length;
    return [
      CatalogOption(
        code: _all,
        label: 'Todas (${catalog.products.length + catalog.combos.length})',
      ),
      for (final s in catalog.sections)
        CatalogOption(
          code: s.id,
          label:
              '${s.name} '
              '(${catalog.products.where((p) => p.sectionId == s.id).length})',
        ),
      if (catalog.combos.isNotEmpty)
        CatalogOption(
          code: _combos,
          label: 'Combos (${catalog.combos.length})',
        ),
      if (none > 0)
        CatalogOption(code: catalogNoSection, label: 'Sin sección ($none)'),
    ];
  }

  List<Widget> _content(Catalog catalog) {
    if (catalog.isEmpty && catalog.sections.isEmpty) {
      return const [
        AppCard(
          child: EmptyStateView(
            key: Key('catalog_empty'),
            icon: LucideIcons.store,
            iconColor: AppColors.neutral500,
            title: 'Arma tu catálogo',
            message:
                'Agrega lo que vendes o los servicios que prestas. Al '
                'facturar, lo eliges en vez de escribirlo.',
          ),
        ),
      ];
    }
    final filters = _filters(catalog);
    // Una seccion que ya no esta (se elimino) vuelve a «Todas».
    final filter = filters.any((o) => o.code == _filter) ? _filter : _all;
    final query = foldText(_search.text.trim());
    bool matches(String name, [String? code]) =>
        query.isEmpty ||
        foldText(name).contains(query) ||
        foldText(code ?? '').contains(query);
    final combos = [
      if (filter == _all || filter == _combos)
        for (final c in catalog.combos)
          if (matches(c.name)) c,
    ];
    final products = [
      if (filter != _combos)
        for (final p in catalog.products)
          if ((filter == _all ||
                  p.sectionId ==
                      (filter == catalogNoSection ? null : filter)) &&
              matches(p.name, p.code))
            p,
    ];
    final total = combos.length + products.length;
    final visibleCombos = combos.take(_shown).toList();
    final visibleProducts = products
        .take(_shown - visibleCombos.length)
        .toList();
    final remaining = total - visibleCombos.length - visibleProducts.length;
    return [
      CatalogSelectField(
        fieldKey: 'catalog_filter',
        label: 'Sección',
        placeholder: 'Elige la sección',
        options: filters,
        value: filters.firstWhere((o) => o.code == filter),
        onChanged: (option) => _setFilter(option.code),
        onRetry: () {},
      ),
      const SizedBox(height: AppSpacing.sm),
      DocumentSearchField(
        fieldKey: 'catalog_search',
        hint: 'Busca por nombre o código',
        controller: _search,
        onChanged: (_) => setState(() => _shown = CatalogScreen.pageSize),
      ),
      const SizedBox(height: AppSpacing.md),
      if (total == 0) ...[
        const AppCard(
          child: EmptyStateView(
            key: Key('catalog_no_results'),
            icon: LucideIcons.search,
            iconColor: AppColors.neutral500,
            title: 'Sin resultados',
            message: 'Prueba con otra palabra o revisa otra sección.',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton.secondary(
          key: const Key('catalog_show_all'),
          label: 'Ver todo',
          onPressed: _showAll,
        ),
      ] else
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, c) in visibleCombos.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _CatalogRow(
                  key: Key('catalog_combo_${c.id}'),
                  name: c.name,
                  detail: comboDetail(c),
                  onTap: () => unawaited(_editCombo(c)),
                  onDelete: () => unawaited(_deleteCombo(c)),
                ),
              ],
              for (final (i, p) in visibleProducts.indexed) ...[
                if (i > 0 || visibleCombos.isNotEmpty) const Divider(height: 1),
                _CatalogRow(
                  key: Key('catalog_product_${p.id}'),
                  name: p.name,
                  detail: productDetail(catalog, p),
                  onTap: () => unawaited(_editProduct(p)),
                  onDelete: () => unawaited(_deleteProduct(catalog, p)),
                ),
              ],
            ],
          ),
        ),
      if (remaining > 0) ...[
        const SizedBox(height: AppSpacing.sm),
        ShowMoreButton(
          key: const Key('catalog_show_more'),
          remaining: remaining,
          pageSize: CatalogScreen.pageSize,
          onPressed: () => setState(() => _shown += CatalogScreen.pageSize),
        ),
      ],
    ];
  }
}

/// Una tarjeta de la lista: el nombre en dos lineas como maximo, «Sección,
/// 16 %» debajo y el boton de eliminar. Tocarla la edita.
class _CatalogRow extends StatelessWidget {
  const _CatalogRow({
    required this.name,
    required this.detail,
    required this.onTap,
    required this.onDelete,
    super.key,
  });

  final String name;
  final String detail;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xxs,
        AppSpacing.xs,
      ),
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Editar $name. $detail',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.dataValue,
                  ),
                  Text(detail, style: AppTypography.cardDescription),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Eliminar $name',
            onPressed: onDelete,
            icon: const AppIcon(
              LucideIcons.trash2,
              size: 18,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    ),
  );
}

/// La confirmacion de eliminar: lo que pasa, el error en linea si el core lo
/// rechaza, «Eliminar» y «Cancelar». Cierra con `true` si se elimino.
class _ConfirmDelete extends StatefulWidget {
  const _ConfirmDelete({required this.lines, required this.onConfirm});

  final List<String> lines;
  final Future<Result<void>> Function() onConfirm;

  @override
  State<_ConfirmDelete> createState() => _ConfirmDeleteState();
}

class _ConfirmDeleteState extends State<_ConfirmDelete> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onConfirm();
    if (!mounted) return;
    switch (result) {
      case Success():
        Navigator.of(context).pop(true);
      case Error(:final failure):
        setState(() {
          _busy = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      for (final line in widget.lines)
        Text(line, style: AppTypography.cardDescription),
      if (_error case final error?)
        InfoBanner.error(
          key: const Key('catalog_delete_error'),
          message: error,
        ),
      AppButton.error(
        key: const Key('catalog_delete_confirm'),
        label: 'Eliminar',
        isLoading: _busy,
        onPressed: () => unawaited(_confirm()),
      ),
      AppButton.ghost(
        key: const Key('catalog_delete_cancel'),
        label: 'Cancelar',
        expanded: true,
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
  );
}

/// El nombre de una seccion nueva o renombrada. [onSave] devuelve el error
/// a mostrar, o `null` si se guardo (y la hoja cierra con `true`).
class _SectionNameForm extends StatefulWidget {
  const _SectionNameForm({required this.initial, required this.onSave});

  final String initial;
  final Future<String?> Function(String name) onSave;

  @override
  State<_SectionNameForm> createState() => _SectionNameFormState();
}

class _SectionNameFormState extends State<_SectionNameForm> {
  late final _name = TextEditingController(text: widget.initial);
  bool _busy = false;
  bool _showErrors = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _showErrors = true);
    if (_name.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onSave(_name.text.trim());
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      AppTextField(
        key: const Key('catalog_section_name'),
        label: 'Nombre de la sección',
        hint: 'Por ejemplo, Víveres',
        controller: _name,
        inputFormatters: [LengthLimitingTextInputFormatter(60)],
        errorText:
            _error ??
            (_showErrors && _name.text.trim().isEmpty
                ? 'Escribe el nombre de la sección.'
                : null),
        onChanged: (_) => setState(() => _error = null),
      ),
      AppButton.primary(
        key: const Key('catalog_section_save'),
        label: 'Guardar',
        isLoading: _busy,
        onPressed: () => unawaited(_save()),
      ),
      AppButton.ghost(
        key: const Key('catalog_section_cancel'),
        label: 'Cancelar',
        expanded: true,
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
  );
}
