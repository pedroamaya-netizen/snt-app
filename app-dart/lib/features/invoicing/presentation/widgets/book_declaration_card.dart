import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

/// «Lo que declaras en noviembre»: el saldo a pagar arriba y el calculo al
/// desplegar.
class BookDeclarationCard extends StatefulWidget {
  /// Crea la tarjeta.
  const BookDeclarationCard({
    required this.detail,
    this.fromBooks = false,
    super.key,
  });

  /// El mes y lo que declara.
  final BookPeriod detail;

  /// El saldo lo armo la app con los dos libros del core: no hay credito
  /// ni retenciones de meses anteriores, y el calculo no los lista.
  final bool fromBooks;

  @override
  State<BookDeclarationCard> createState() => _BookDeclarationCardState();
}

class _BookDeclarationCardState extends State<BookDeclarationCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final summary = detail.summary;
    final toPay = summary.balanceToPay > 0;
    final differs = booksDifferFromDeclared(detail);
    final closedAt = detail.closedAt;
    final date = closedAt == null ? '' : formatShortDate(closedAt);
    final status = detail.state == PeriodState.closed
        ? (differs
              ? 'No coincide con lo declarado el $date.'
              : 'Coincide con lo declarado el $date.')
        : 'Aún no lo declaras. Así queda con lo que hay hoy en los libros.';

    return AppCard(
      padding: EdgeInsets.zero,
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lo que declaras en ${periodMonthName(detail.period)}',
                      style: AppTypography.cardDescription,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    BolivaresAmount(
                      key: const Key('books_declared_amount'),
                      cents: summary.balanceToPay,
                      alignment: Alignment.centerLeft,
                      // summaryFigure es verde (la cifra de la Cartelera): el
                      // monto a declarar va en el color del texto, 26 px.
                      style: AppTypography.summaryFigure.copyWith(
                        fontSize: 26,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                StatusTag(
                  key: const Key('books_declared_tag'),
                  label: toPay ? 'A pagar' : 'Nada que pagar',
                  tone: toPay ? StatusTone.warning : StatusTone.success,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Text(
              status,
              key: const Key('books_declared_status'),
              style: AppTypography.cardDescription.copyWith(
                color: differs ? AppColors.error : AppColors.textSecondary,
                fontWeight: differs ? FontWeight.w600 : null,
              ),
            ),
          ),
          if (hasCarryOver(summary)) _CarryOver(detail: detail),
          const _Rule(),
          InkWell(
            key: const Key('books_calc_toggle'),
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _open ? 'Ocultar el cálculo' : 'Ver el cálculo',
                        style: AppTypography.link,
                      ),
                    ),
                    AppIcon(
                      _open
                          ? LucideIcons.chevronDown
                          : LucideIcons.chevronRight,
                      size: 18,
                      color: AppColors.brand700,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open) ...[
            const _Rule(),
            _Calculation(
              summary: summary,
              toPay: toPay,
              fromBooks: widget.fromBooks,
            ),
          ],
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.neutral100);
}

/// Lo que pasa al mes siguiente: el credito a favor y las retenciones.
class _CarryOver extends StatelessWidget {
  const _CarryOver({required this.detail});

  final BookPeriod detail;

  @override
  Widget build(BuildContext context) {
    final summary = detail.summary;
    final strong = AppTypography.cardDescription.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w600,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rule(),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text.rich(
            key: const Key('books_carry_over'),
            TextSpan(
              style: AppTypography.cardDescription,
              children: [
                TextSpan(
                  text: 'Pasa a ${periodMonthName(nextPeriod(detail.period))}:',
                ),
                if (summary.excessCredit > 0) ...[
                  const TextSpan(text: ' crédito a tu favor de '),
                  TextSpan(
                    text: formatCents(summary.excessCredit),
                    style: strong,
                  ),
                ],
                if (summary.excessCredit > 0 && summary.excessWithholdings > 0)
                  const TextSpan(text: ' y'),
                if (summary.excessWithholdings > 0) ...[
                  const TextSpan(text: ' retenciones por descontar de '),
                  TextSpan(
                    text: formatCents(summary.excessWithholdings),
                    style: strong,
                  ),
                ],
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Las lineas del calculo, como las lista el prototipo.
class _Calculation extends StatelessWidget {
  const _Calculation({
    required this.summary,
    required this.toPay,
    required this.fromBooks,
  });

  final PeriodSummary summary;
  final bool toPay;
  final bool fromBooks;

  @override
  Widget build(BuildContext context) {
    final lines = <_CalcLine>[
      _CalcLine(
        label: 'IVA de tus ventas',
        detail: 'Débito fiscal, ${entriesLabel(summary.salesCount)}',
        cents: summary.fiscalDebit,
      ),
      _CalcLine(
        sign: '−',
        label: 'IVA de tus compras',
        detail: 'Crédito fiscal, ${entriesLabel(summary.purchasesCount)}',
        cents: summary.fiscalCredit,
      ),
      if (!fromBooks)
        _CalcLine(
          sign: '−',
          label: 'Crédito del mes anterior',
          detail: 'Ley del IVA, art. 38',
          cents: summary.previousCredit,
        ),
      _CalcLine(
        sign: '=',
        label: 'Cuota del mes',
        cents: summary.quota,
        strong: true,
      ),
      _CalcLine(
        sign: '−',
        label: 'Retenciones que te hicieron',
        detail: 'Comprobantes del mes',
        cents: summary.monthWithholdings,
      ),
      if (!fromBooks)
        _CalcLine(
          sign: '−',
          label: 'Retenciones de meses anteriores',
          detail: 'Las que superaron la cuota',
          cents: summary.previousWithholdings,
        ),
      _CalcLine(
        sign: '=',
        label: toPay ? 'Saldo a pagar' : 'Nada que pagar',
        cents: summary.balanceToPay,
        strong: true,
      ),
    ];
    return Column(
      key: const Key('books_calculation'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, line) in lines.indexed) ...[
          if (index > 0) const _Rule(),
          line,
        ],
        const _Rule(),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            fromBooks
                ? 'Sale de tus dos libros: el IVA de tus ventas menos el de '
                      'tus compras y las retenciones que te hicieron. Aún no '
                      'incluye lo que te haya quedado a favor de meses '
                      'anteriores.'
                : 'Sale de tus dos libros y del crédito del mes anterior '
                      '(Reglamento de la Ley del IVA, art. 72).',
            key: const Key('books_calculation_note'),
            style: AppTypography.cardDescription,
          ),
        ),
      ],
    );
  }
}

class _CalcLine extends StatelessWidget {
  const _CalcLine({
    required this.label,
    required this.cents,
    this.sign = '',
    this.detail,
    this.strong = false,
  });

  final String sign;
  final String label;
  final String? detail;
  final int cents;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final labelStyle = AppTypography.dataLabel.copyWith(
      color: AppColors.textPrimary,
      fontWeight: strong ? FontWeight.w700 : null,
    );
    return ColoredBox(
      color: strong ? AppColors.neutral50 : AppColors.surfaceWhite,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xxs,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sign.isEmpty ? label : '$sign $label',
                  style: labelStyle,
                ),
                if (detail != null)
                  Text(detail!, style: AppTypography.cardDescription),
              ],
            ),
            BolivaresAmount(
              cents: cents,
              style: AppTypography.dataValue.copyWith(
                fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
