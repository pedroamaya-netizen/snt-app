import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

int _cents(BookEntry entry) => entry.type == BookEntryType.withholdingVoucher
    ? entry.amounts.withheld
    : entry.amounts.total;

Color _amountColor(BookEntry entry) => entry.annulled
    ? AppColors.textSecondary
    : entry.type == BookEntryType.creditNote || entry.isAnnulmentNote
    ? AppColors.error
    : AppColors.textPrimary;

List<Widget> _tags(BookEntry entry) => [
  StatusTag(
    label: bookEntryTypeLabel(entry.type),
    tone: switch (entry.type) {
      BookEntryType.debitNote => StatusTone.warning,
      BookEntryType.invoice || BookEntryType.creditNote => StatusTone.info,
      _ => StatusTone.neutral,
    },
    dot: false,
  ),
  for (final mark in bookEntryMarks(entry))
    StatusTag(
      label: entry.annulled && mark == 'Anulada' ? 'ANULADA' : mark,
      tone: StatusTone.error,
      dot: false,
    ),
];

/// Un asiento del libro: numero de operacion, fecha, tipo, numero, la otra
/// parte con su RIF y el total. El resto va en [showBookEntrySheet].
class BookEntryRow extends StatelessWidget {
  /// Crea la fila.
  const BookEntryRow({required this.entry, required this.onTap, super.key});

  /// El asiento.
  final BookEntry entry;

  /// Al tocar la fila.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reference = bookEntryReference(entry);
    return Semantics(
      button: onTap != null,
      label:
          '${bookEntryTypeLabel(entry.type)} Nº ${entry.number}, '
          '${entry.counterpartyName}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: entry.annulled ? AppColors.neutral100 : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          highlightColor: AppColors.brand50,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.xxs,
                  runSpacing: AppSpacing.xxs,
                  children: _tags(entry),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${entry.position}. Nº ${entry.number}, '
                  '${formatShortDate(entry.date)}',
                  style: AppTypography.cardDescription,
                ),
                Text(
                  entry.counterpartyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle,
                ),
                Text(
                  formatBookTaxId(entry.counterpartyTaxId),
                  style: AppTypography.cardDescription,
                ),
                if (entry.invoiceRange case final range?)
                  Text(range, style: AppTypography.cardDescription),
                if (reference != null)
                  Text(
                    entry.entryClass == BookEntryClass.withholdingVoucher
                        ? reference
                        : 'N° doc. afectado: ${entry.affectsNumber}',
                    style: AppTypography.cardDescription.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: BolivaresAmount(
                    cents: _cents(entry),
                    style: AppTypography.cardTitle.copyWith(
                      color: _amountColor(entry),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El detalle de un asiento. Devuelve `true` si se pide ver el documento.
Future<bool?> showBookEntrySheet(
  BuildContext context,
  BookEntry entry, {
  required bool canOpen,
}) {
  final a = entry.amounts;
  String money(int cents) => 'Bs. ${formatCentsDigits(cents)}';
  final additional = bookAdditionalRateText(entry);
  return showAppBottomSheet<bool>(
    context,
    title: '${bookEntryTypeLabel(entry.type)} Nº ${entry.number}',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xxs,
          runSpacing: AppSpacing.xxs,
          children: _tags(entry),
        ),
        const SizedBox(height: AppSpacing.sm),
        DataList(
          rows: [
            ('N° de operación', '${entry.position}'),
            ('Fecha', formatShortDate(entry.date)),
            ('Razón social', entry.counterpartyName),
            ('RIF', formatBookTaxId(entry.counterpartyTaxId)),
            ('N° de control', entry.controlNumber ?? '—'),
            if (entry.affectsNumber case final number?)
              ('N° doc. afectado', number),
            if (entry.invoiceRange case final range?) ('Reporte Z', range),
            ('Exento y no gravado', money(a.untaxed)),
            if (a.exported != 0) ('Exportación', money(a.exported)),
            ('Base 16 %', money(a.base16)),
            ('IVA 16 %', money(a.vat16)),
            ('Base 8 %', money(a.base8)),
            ('IVA 8 %', money(a.vat8)),
            ('Base 16 % + 15 %', money(a.base31)),
            ('IVA 16 % + 15 %', money(a.vat31)),
            ('IVA retenido', money(a.withheld)),
            ('Total con IVA', money(a.total)),
          ],
        ),
        if (additional != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            additional,
            key: const Key('book_entry_additional'),
            style: AppTypography.cardDescription,
          ),
        ],
        if (entry.withholdingNumber case final number?) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            key: const Key('book_entry_withholding'),
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.brand50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.withholdingDate == null
                      ? 'Comprobante de retención'
                      : 'Comprobante de retención del '
                            '${formatShortDate(entry.withholdingDate!)}',
                  style: AppTypography.cardDescription,
                ),
                // Los 14 digitos en una sola linea y de ancho parejo.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    number,
                    maxLines: 1,
                    style: AppTypography.cardTitle.copyWith(
                      fontFamily: 'monospace',
                      fontFamilyFallback: const ['Courier'],
                      fontFeatures: const [FontFeature.tabularFigures()],
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (canOpen) ...[
          const SizedBox(height: AppSpacing.md),
          Builder(
            builder: (context) => AppButton.primary(
              key: const Key('book_entry_open'),
              label: 'Ver documento',
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ],
    ),
  );
}
