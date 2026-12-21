import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';
import 'package:seniat/features/invoicing/domain/forma99030_layout.dart';

/// «Planilla de IVA, forma 99030»: las casillas de la declaracion del mes,
/// solo para consultar. El core las calcula con los libros; la app muestra
/// cada concepto con su numero de casilla, en tres partes (debitos,
/// creditos y total a pagar). Presentarla es de `VatDeclarationCard`.
class Forma99030Card extends StatefulWidget {
  /// Crea la tarjeta.
  const Forma99030Card({required this.form, super.key});

  /// Las casillas del mes.
  final Forma99030 form;

  @override
  State<Forma99030Card> createState() => _Forma99030CardState();
}

class _Forma99030CardState extends State<Forma99030Card> {
  bool _open = false;
  Forma99030Section _section = Forma99030Section.debits;

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    return Column(
      key: const Key('forma99030_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Planilla de IVA · forma 99030 · ${periodName(form.period)}',
          style: AppTypography.tabSectionTitle,
        ),
        const SizedBox(height: AppSpacing.xxs),
        const Text(
          'Las casillas de la declaración de IVA de este mes, calculadas con '
          'tus libros.',
          style: AppTypography.cardDescription,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: EdgeInsets.zero,
          showBorder: true,
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.sm,
                  children: [
                    const Text(
                      'Total a pagar (casilla 90)',
                      style: AppTypography.dataLabel,
                    ),
                    Text(
                      formatCents(form.totalToPay),
                      key: const Key('forma99030_total'),
                      style: AppTypography.dataValue,
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.neutral100,
              ),
              InkWell(
                key: const Key('forma99030_toggle'),
                onTap: () => setState(() => _open = !_open),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _open ? 'Ocultar las casillas' : 'Ver las casillas',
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
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.neutral100,
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: SegmentedChoice<Forma99030Section>(
                    options: [
                      for (final section in Forma99030Section.values)
                        (section, section.label),
                    ],
                    selected: _section,
                    onSelected: (section) => setState(() => _section = section),
                    keyOf: (section) => 'forma99030_section_${section.name}',
                  ),
                ),
                for (final line in forma99030Lines[_section]!)
                  _LineRow(
                    form: form,
                    line: line,
                    single: _section == Forma99030Section.settlement,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({
    required this.form,
    required this.line,
    required this.single,
  });

  final Forma99030 form;
  final Forma99030Line line;

  /// La tercera parte trae un solo monto por concepto.
  final bool single;

  @override
  Widget build(BuildContext context) {
    final muted = line.kind == Forma99030Kind.notApplicable;
    final strong = line.kind == Forma99030Kind.calculated;
    final note = switch (line.kind) {
      Forma99030Kind.carriedOver => 'Viene de la declaración anterior.',
      Forma99030Kind.notApplicable => 'No aplica en esta declaración.',
      _ => null,
    };
    return DecoratedBox(
      key: Key('forma99030_line_${line.item}'),
      decoration: BoxDecoration(
        color: line.highlight ? AppColors.neutral50 : null,
        border: const Border(top: BorderSide(color: AppColors.neutral100)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xxs,
          children: [
            Text(
              '${line.item}. ${line.concept}',
              style: AppTypography.dataLabel.copyWith(
                color: muted ? AppColors.textSecondary : AppColors.textPrimary,
                fontWeight: strong || line.highlight ? FontWeight.w700 : null,
              ),
            ),
            if (note != null) Text(note, style: AppTypography.cardDescription),
            if (line.baseBox case final box?)
              _BoxAmount(
                box: box,
                label: 'Base imponible',
                cents: form.amountOf(box),
                strong: strong,
                muted: muted,
              ),
            if (line.taxBox case final box?)
              _BoxAmount(
                box: box,
                label: single ? 'Monto' : 'Impuesto',
                cents: form.amountOf(box),
                strong: strong,
                muted: muted,
              ),
          ],
        ),
      ),
    );
  }
}

class _BoxAmount extends StatelessWidget {
  const _BoxAmount({
    required this.box,
    required this.label,
    required this.cents,
    required this.strong,
    required this.muted,
  });

  final int box;
  final String label;
  final int cents;
  final bool strong;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpacing.sm,
      children: [
        Text('Casilla $box · $label', style: AppTypography.cardDescription),
        Text(
          formatCents(cents),
          key: Key('forma99030_box_$box'),
          style: AppTypography.dataValue.copyWith(
            color: muted ? AppColors.textSecondary : null,
            fontWeight: strong ? FontWeight.w700 : null,
          ),
        ),
      ],
    );
  }
}
