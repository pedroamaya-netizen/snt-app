import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// La hoja de confirmacion de «Cerrar el mes». Devuelve `true` si el
/// usuario confirma.
Future<bool> showBookCloseSheet(BuildContext context, BookPeriod detail) async {
  final summary = detail.summary;
  final month = periodMonthName(detail.period);
  final confirmed = await showAppBottomSheet<bool>(
    context,
    title: 'Cerrar $month',
    footer: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Builder(
          builder: (context) => AppButton.primary(
            key: const Key('books_close_confirm'),
            label: 'Cerrar el mes',
            icon: LucideIcons.lock,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Builder(
          builder: (context) => AppButton.ghost(
            key: const Key('books_close_cancel'),
            label: 'Cancelar',
            expanded: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Se guarda lo que dicen hoy los libros, que es lo que declaras.',
          style: AppTypography.paragraph,
        ),
        const SizedBox(height: AppSpacing.sm),
        DataList(
          rows: [
            ('Débito fiscal', formatCents(summary.fiscalDebit)),
            ('Crédito fiscal', formatCents(summary.fiscalCredit)),
            ('Crédito del mes anterior', formatCents(summary.previousCredit)),
            (
              'Retenciones descontadas',
              formatCents(summary.deductedWithholdings),
            ),
            ('A pagar', formatCents(summary.balanceToPay)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Si después entra algo de $month, como una factura de '
          'contingencia, se marca y tendrás que presentar una sustitutiva.',
          style: AppTypography.cardDescription,
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
