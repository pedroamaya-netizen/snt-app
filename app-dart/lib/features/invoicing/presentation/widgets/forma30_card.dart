import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

/// «Resumen para la Forma 30»: las ventas del mes como las pide la
/// declaracion de IVA (guia del core §6.3), por tipo de comprador, alicuota
/// y documento, con el debito fiscal y lo que retuvieron los compradores.
///
/// En el telefono la tabla de la web no entra: cada alicuota es un bloque
/// con una fila por documento, la base a la derecha y su IVA debajo.
class Forma30Card extends StatefulWidget {
  /// Crea la tarjeta.
  const Forma30Card({required this.forma30, required this.period, super.key});

  /// El resumen que manda el core con el libro de ventas.
  final Forma30 forma30;

  /// El mes (`AAAAMM`), para el titulo.
  final String period;

  @override
  State<Forma30Card> createState() => _Forma30CardState();
}

class _Forma30CardState extends State<Forma30Card> {
  Forma30Buyer _buyer = Forma30Buyer.total;

  @override
  Widget build(BuildContext context) {
    final block = _buyer.of(widget.forma30);
    final rates = forma30VisibleRates(block);
    return Column(
      key: const Key('forma30_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Resumen para la Forma 30 · ${periodName(widget.period)}',
          style: AppTypography.tabSectionTitle,
        ),
        const SizedBox(height: AppSpacing.xxs),
        const Text(
          'Tus ventas del mes como las pide la declaración de IVA: base '
          'imponible y, debajo, su IVA. Las notas de crédito restan.',
          style: AppTypography.cardDescription,
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedChoice<Forma30Buyer>(
          options: [
            for (final buyer in Forma30Buyer.values) (buyer, buyer.label),
          ],
          selected: _buyer,
          onSelected: (buyer) => setState(() => _buyer = buyer),
          keyOf: (buyer) => 'forma30_buyer_${buyer.name}',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: EdgeInsets.zero,
          showBorder: true,
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final rate in rates) ...[
                _RateHeader(label: rate.label),
                for (final (label, line) in forma30Rows(rate.of(block)))
                  _Forma30Row(
                    key: Key('forma30_${rate.name}_$label'),
                    label: label,
                    cents: line.base,
                    detail: forma30VatText(line, rate),
                    strong: label == 'Neto',
                  ),
              ],
              const _Rule(),
              _Forma30Row(
                key: const Key('forma30_debit'),
                label: 'Débito fiscal',
                cents: block.fiscalDebit,
                strong: true,
                shaded: true,
              ),
              const _Rule(),
              _Forma30Row(
                key: const Key('forma30_withheld'),
                label: 'IVA retenido por tus compradores',
                cents: block.withheld,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'Contribuyentes: RIF J, G o C, o sujeto pasivo especial; los demás '
          '(V, E, P y el consumidor final) son no contribuyentes.',
          style: AppTypography.cardDescription,
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.neutral100);
}

class _RateHeader extends StatelessWidget {
  const _RateHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.neutral50,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Text(
        label,
        style: AppTypography.dataLabel.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _Forma30Row extends StatelessWidget {
  const _Forma30Row({
    required this.label,
    required this.cents,
    this.detail,
    this.strong = false,
    this.shaded = false,
    super.key,
  });

  final String label;
  final int cents;
  final String? detail;
  final bool strong;
  final bool shaded;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: shaded ? AppColors.neutral50 : AppColors.surfaceWhite,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xxs,
          children: [
            Text(
              label,
              style: AppTypography.dataLabel.copyWith(
                color: AppColors.textPrimary,
                fontWeight: strong ? FontWeight.w700 : null,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                BolivaresAmount(
                  cents: cents,
                  style: AppTypography.dataValue.copyWith(
                    fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                if (detail case final text?)
                  Text(text, style: AppTypography.cardDescription),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
