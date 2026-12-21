import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

/// Un asiento del libro: la otra parte, su lugar, numero y fecha, el monto,
/// la base y el IVA, y las marcas que pide la atencion.
///
/// La factura es lo normal y no lleva marca: se marcan las notas, las
/// anuladas y lo que entro despues del cierre. La nota de credito resta, y
/// la factura anulada conserva su monto en rojo.
class BookEntryRow extends StatelessWidget {
  /// Crea la fila.
  const BookEntryRow({required this.entry, required this.onTap, super.key});

  /// El asiento.
  final BookEntry entry;

  /// Al tocar la fila. `null` si el asiento no se abre (un comprobante).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final voucher = entry.type == BookEntryType.withholdingVoucher;
    final red = entry.annulled || entry.isAnnulmentNote;
    final cents = voucher ? entry.amounts.withheld : entry.amounts.total;
    final amounts = entry.amounts;
    final reference = entry.affectsNumber;
    final untaxed = amounts.untaxed == 0
        ? ''
        : ', sin IVA ${formatCentsDigits(amounts.untaxed)}';
    final marks = bookEntryMarks(entry);
    final additional = voucher ? null : bookAdditionalRateText(entry);
    final withholding = voucher ? null : bookWithholdingText(entry);

    return Semantics(
      button: onTap != null,
      label:
          '${bookEntryTypeLabel(entry.type)} Nº ${entry.number}, '
          '${entry.counterpartyName}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        highlightColor: AppColors.brand50,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.counterpartyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.cardTitle,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      '${entry.position}. Nº ${entry.number}, '
                      '${formatShortDate(entry.date)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardDescription,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: BolivaresAmount(
                      cents: cents,
                      style: AppTypography.cardTitle.copyWith(
                        color: red ? AppColors.error : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                voucher
                    ? 'IVA retenido de la factura Nº ${reference ?? ''}'
                    : 'Base ${formatCentsDigits(amounts.taxableBase)}, '
                          'IVA ${formatCentsDigits(amounts.vat)}$untaxed',
                style: AppTypography.cardDescription,
              ),
              if (additional != null)
                Text(
                  additional,
                  key: const Key('book_entry_additional'),
                  style: AppTypography.cardDescription,
                ),
              if (withholding != null)
                Text(
                  withholding,
                  key: const Key('book_entry_withholding'),
                  style: AppTypography.cardDescription,
                ),
              if (!voucher && reference != null && !entry.isAnnulmentNote)
                Text(
                  'Afecta la factura Nº $reference',
                  style: AppTypography.cardDescription,
                ),
              if (entry.type != BookEntryType.invoice || marks.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xxs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    if (entry.type != BookEntryType.invoice)
                      StatusTag(
                        label: bookEntryTypeLabel(entry.type),
                        tone: switch (entry.type) {
                          BookEntryType.debitNote => StatusTone.warning,
                          BookEntryType.withholdingVoucher =>
                            StatusTone.neutral,
                          _ => StatusTone.info,
                        },
                        dot: false,
                      ),
                    for (final mark in marks)
                      StatusTag(
                        label: mark,
                        tone: StatusTone.error,
                        dot: false,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
