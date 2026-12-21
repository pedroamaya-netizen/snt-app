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
            ('Base imponible', formatCents(totals.taxableBase)),
            ('IVA', formatCents(totals.vat)),
            // La adicional como en el documento: la base una vez y el IVA en
            // dos partes.
            if (totals.base31 != 0 || totals.vat31 != 0) ...[
              ('Base 16 % + 15 % adic.', formatCents(totals.base31)),
              ('IVA 16 % (base adic.)', formatCents(totals.vat31General)),
              ('IVA 15 % adic.', formatCents(totals.vat31Additional)),
            ],
            if (totals.untaxed != 0)
              (
                'Exento, exonerado y no sujeto',
                formatCents(totals.untaxed),
              ),
            if (totals.withheld != 0)
              ('IVA retenido', formatCents(totals.withheld)),
            ('Total con IVA', formatCents(totals.total)),
          ],
        ),
      ],
    );
  }
}
