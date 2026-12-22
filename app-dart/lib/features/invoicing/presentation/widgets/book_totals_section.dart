import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// «Totales del mes»: los de todo el periodo, no solo los de la pagina.
class BookTotalsSection extends StatelessWidget {
  /// Crea la seccion.
  const BookTotalsSection({required this.book, super.key});

  /// El libro, con sus totales.
  final Book book;

  @override
  Widget build(BuildContext context) {
    final totals = book.totals;
    final sales = book.kind == BookKind.sales;
    final tax = sales ? 'Débito fiscal' : 'Crédito fiscal';
    final imports = sumBookAmounts(
      book.entries.where((e) => e.type == BookEntryType.importForm),
    );
    String money(int cents) => formatCents(cents);
    (String, String) rate(String label, int base, int vat) =>
        (label, 'Base ${money(base)} · IVA ${money(vat)}');
    (String, String) buyer(String label, bool taxpayer) {
      final sum = sumBookAmounts(
        book.entries.where((e) => e.taxpayer == taxpayer),
      );
      return rate(label, sum.taxableBase, sum.vat);
    }

    return Column(
      key: const Key('books_totals'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            const Text('Totales del mes', style: AppTypography.tabSectionTitle),
            Text(
              entriesLabelCapitalized(book.count),
              style: AppTypography.cardDescription.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        DataList(
          rows: [
            ('Base imponible', money(totals.taxableBase)),
            (tax, money(totals.vat)),
            if (totals.base16 != 0 || totals.vat16 != 0)
              rate('Alícuota 16 %', totals.base16, totals.vat16),
            if (totals.base8 != 0 || totals.vat8 != 0)
              rate('Alícuota 8 %', totals.base8, totals.vat8),
            // La adicional como en el documento: la base una vez y el IVA en
            // dos partes.
            if (totals.base31 != 0 || totals.vat31 != 0) ...[
              ('Base 16 % + 15 % adic.', money(totals.base31)),
              ('IVA 16 % (base adic.)', money(totals.vat31General)),
              ('IVA 15 % adic.', money(totals.vat31Additional)),
            ],
            if (imports.taxableBase != 0)
              rate('De ello, importaciones', imports.taxableBase, imports.vat),
            if (totals.untaxed != 0)
              ('Exento, exonerado y no sujeto', money(totals.untaxed)),
            if (totals.exported != 0) ('Exportación', money(totals.exported)),
            if (totals.withheld != 0) ('IVA retenido', money(totals.withheld)),
            ('Total con IVA', money(totals.total)),
            if (sales && book.entries.isNotEmpty) ...[
              buyer('Contribuyentes', true),
              buyer('No contribuyentes', false),
            ],
          ],
        ),
      ],
    );
  }
}
