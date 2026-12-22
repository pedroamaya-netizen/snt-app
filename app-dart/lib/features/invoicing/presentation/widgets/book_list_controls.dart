import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Los chips del filtro por tipo.
class BookTypeChips extends StatelessWidget {
  /// Crea los chips.
  const BookTypeChips({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// El filtro puesto.
  final BookTypeFilter selected;

  /// Avisa el elegido.
  final ValueChanged<BookTypeFilter> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.xxs,
    runSpacing: AppSpacing.xxs,
    children: [
      for (final type in BookTypeFilter.values)
        ChoiceChip(
          key: Key('books_filter_${type.name}'),
          label: Text(type.label),
          selected: type == selected,
          onSelected: (_) => onSelected(type),
        ),
    ],
  );
}

/// Resumen fijo al pie, plegable: siempre el 100 % del periodo.
class BookSummaryBar extends StatefulWidget {
  /// Crea la barra.
  const BookSummaryBar({required this.book, super.key});

  /// El libro completo, sin filtros.
  final Book book;

  @override
  State<BookSummaryBar> createState() => _BookSummaryBarState();
}

class _BookSummaryBarState extends State<BookSummaryBar> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final totals = sumBookAmounts(book.entries);
    final annulled = book.entries.where((e) => e.annulled).length;
    final tax = book.kind == BookKind.sales
        ? 'Débito fiscal'
        : 'Crédito fiscal';
    String money(int cents) => 'Bs. ${formatCentsDigits(cents)}';
    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.cardDescription)),
          Text(value, style: AppTypography.cardTitle),
        ],
      ),
    );
    return Material(
      color: AppColors.brand50,
      child: InkWell(
        key: const Key('books_summary'),
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _open
                          ? 'Resumen del período · 100 %'
                          : 'Resumen · ${book.count} doc. · '
                                '${money(totals.total)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardDescription.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.brand700,
                      ),
                    ),
                  ),
                  AppIcon(
                    _open ? LucideIcons.chevronDown : LucideIcons.chevronRight,
                    size: 18,
                  ),
                ],
              ),
              if (_open) ...[
                line(
                  'Documentos',
                  annulled == 0
                      ? '${book.count}'
                      : '${book.count} ($annulled '
                            '${annulled == 1 ? 'anulado' : 'anulados'})',
                ),
                line('Total con IVA', money(totals.total)),
                line(tax, money(totals.vat)),
                line('IVA retenido', money(totals.withheld)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra de paginas, fija al pie: Anterior, selector y Siguiente.
class BookPager extends StatelessWidget {
  /// Crea la barra.
  const BookPager({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.onChanged,
    super.key,
  });

  /// Pagina que se ve, desde 0.
  final int page;

  /// Asientos por pagina.
  final int pageSize;

  /// Asientos que hay (con el filtro puesto).
  final int total;

  /// Avisa la pagina y el tamaño elegidos.
  final void Function(int page, int pageSize) onChanged;

  /// Cuantas paginas salen.
  int get pages => total == 0 ? 1 : (total + pageSize - 1) ~/ pageSize;

  Future<void> _pick(BuildContext context) async {
    final picked = await showAppBottomSheet<(int, int)>(
      context,
      title: 'Ir a otra página',
      child: _PagePicker(page: page, pageSize: pageSize, total: total),
    );
    if (picked != null) onChanged(picked.$1, picked.$2);
  }

  @override
  Widget build(BuildContext context) {
    final from = page * pageSize + 1;
    final to = from + pageSize - 1 > total ? total : from + pageSize - 1;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(top: BorderSide(color: AppColors.neutral100)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.xs,
          AppSpacing.screenHorizontal,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Mostrando $from–$to de $total',
                  style: AppTypography.cardDescription,
                ),
                TextButton(
                  key: const Key('books_page_picker'),
                  onPressed: () => _pick(context),
                  child: Text(
                    'Página ${page + 1} de $pages · Filas $pageSize',
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    key: const Key('books_page_previous'),
                    label: 'Anterior',
                    size: AppButtonSize.md,
                    onPressed: page == 0
                        ? null
                        : () => onChanged(page - 1, pageSize),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: AppButton.secondary(
                    key: const Key('books_page_next'),
                    label: 'Siguiente',
                    size: AppButtonSize.md,
                    onPressed: page >= pages - 1
                        ? null
                        : () => onChanged(page + 1, pageSize),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PagePicker extends StatefulWidget {
  const _PagePicker({
    required this.page,
    required this.pageSize,
    required this.total,
  });

  final int page;
  final int pageSize;
  final int total;

  @override
  State<_PagePicker> createState() => _PagePickerState();
}

class _PagePickerState extends State<_PagePicker> {
  late final _page = TextEditingController(text: '${widget.page + 1}');
  late int _size = widget.pageSize;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  int get _pages => widget.total == 0 ? 1 : (widget.total + _size - 1) ~/ _size;

  void _go(int page) =>
      Navigator.of(context).pop((page.clamp(0, _pages - 1), _size));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: 'Primera',
                onPressed: () => _go(0),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: AppButton.secondary(
                label: 'Última ($_pages)',
                onPressed: () => _go(_pages - 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Número de página (1 a $_pages)',
          controller: _page,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: AppSpacing.md),
        const Text('Filas', style: AppTypography.cardTitle),
        const SizedBox(height: AppSpacing.xs),
        SegmentedChoice<int>(
          options: const [(20, '20'), (50, '50'), (100, '100')],
          selected: _size,
          onSelected: (size) => setState(() => _size = size),
          keyOf: (size) => 'books_page_size_$size',
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton.primary(
          key: const Key('books_page_go'),
          label: 'Ir a la página',
          onPressed: () => _go((int.tryParse(_page.text) ?? 1) - 1),
        ),
      ],
    );
  }
}
