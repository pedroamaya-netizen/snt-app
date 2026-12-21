import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

/// Resumen del mes: cuantos documentos y lo facturado, y el **Reporte X**
/// (18/12, como la web y V2): el IVA del periodo desglosado por alicuota, no
/// en un solo numero, con la base de cada una. Es una lectura del periodo: no
/// cierra ni reinicia contadores. Va plegado detras de «Ver el IVA por
/// alícuota» para no alargar la pantalla.
///
/// Un monto por fila: las cifras completas nunca se parten ni se salen de la
/// tarjeta. Con [MonthSummary.isFallback] avisa que el mes en curso aun no
/// tiene facturas y que se muestra el ultimo que si.
class MonthSummaryCard extends StatefulWidget {
  /// Crea la tarjeta.
  const MonthSummaryCard({required this.summary, super.key});

  /// Lo que se resume.
  final MonthSummary summary;

  @override
  State<MonthSummaryCard> createState() => _MonthSummaryCardState();
}

class _MonthSummaryCardState extends State<MonthSummaryCard> {
  bool _open = false;

  MonthSummary get summary => widget.summary;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return Semantics(
      container: true,
      label: 'Resumen del mes',
      child: AppCard(
        padding: EdgeInsets.zero,
        showBorder: true,
        showShadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Line(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              start: Text(
                summary.label,
                style: titleStyle?.copyWith(color: AppColors.textPrimary),
              ),
              end: Text(
                countLabel(summary.documentCount),
                style: AppTypography.cardDescription,
              ),
            ),
            const _Divider(),
            _Line(
              start: const Text('Facturado', style: AppTypography.dataLabel),
              end: BolivaresAmount(
                cents: summary.billedCents,
                style: AppTypography.sectionTitle,
              ),
            ),
            if (summary.rateRows.isNotEmpty) ...[
              const _Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppTextLink(
                    key: const Key('report_x_toggle'),
                    label: _open
                        ? 'Ocultar el IVA por alícuota'
                        : 'Ver el IVA por alícuota',
                    icon: LucideIcons.chevronDown,
                    onPressed: () => setState(() => _open = !_open),
                  ),
                ),
              ),
              if (_open) _ReportX(summary: summary),
            ],
            if (summary.isFallback) ...[
              const _Divider(),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  'Este mes aún no has emitido facturas.',
                  style: AppTypography.cardDescription,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// El Reporte X: por alicuota, la base y el IVA; luego el IVA del periodo,
/// los documentos y el IGTF percibido.
class _ReportX extends StatelessWidget {
  const _ReportX({required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('report_x'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Text(
            'Lectura del período: no cierra ni reinicia contadores. El IVA '
            'va separado por alícuota.',
            style: AppTypography.cardDescription,
          ),
        ),
        for (final row in summary.rateRows) ...[
          const _Divider(),
          _Line(
            start: Text(row.label, style: AppTypography.dataValue),
            end: const SizedBox.shrink(),
          ),
          _Line(
            padding: _rowPadding,
            start: const Text('Base', style: AppTypography.dataLabel),
            end: BolivaresAmount(
              cents: row.baseCents,
              style: AppTypography.dataValue,
            ),
          ),
          if (row.rate != VatRate.exempt)
            _Line(
              key: Key('report_x_vat_${row.rate.code}'),
              padding: _rowPadding,
              start: const Text('IVA', style: AppTypography.dataLabel),
              end: BolivaresAmount(
                cents: row.vatCents,
                style: AppTypography.dataValue,
              ),
            ),
          if (row.rate == VatRate.additional) ...[
            _Line(
              padding: _rowPadding,
              start: const Text(
                'del 16 %',
                style: AppTypography.cardDescription,
              ),
              end: BolivaresAmount(
                cents: row.generalVatCents,
                style: AppTypography.cardDescription,
              ),
            ),
            _Line(
              padding: _rowPadding,
              start: const Text(
                'del 15 % adicional',
                style: AppTypography.cardDescription,
              ),
              end: BolivaresAmount(
                cents: row.extraVatCents,
                style: AppTypography.cardDescription,
              ),
            ),
          ],
        ],
        const _Divider(),
        _Line(
          start: const Text('IVA del período', style: AppTypography.dataValue),
          end: BolivaresAmount(
            key: const Key('report_x_vat_total'),
            cents: summary.vatCents,
            style: AppTypography.sectionTitle,
          ),
        ),
        _Line(
          padding: _rowPadding,
          start: const Text(
            'Facturas · NC · ND',
            style: AppTypography.dataLabel,
          ),
          end: Text(
            '${summary.invoiceCount} · ${summary.creditNoteCount} · '
            '${summary.debitNoteCount}',
            key: const Key('report_x_counts'),
            style: AppTypography.dataValue,
          ),
        ),
        if (summary.igtfCents != 0)
          _Line(
            padding: _rowPadding,
            start: const Text('IGTF percibido', style: AppTypography.dataLabel),
            end: BolivaresAmount(
              cents: summary.igtfCents,
              style: AppTypography.dataValue,
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
      ],
    );
  }

  static const _rowPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
    vertical: AppSpacing.xxs,
  );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.neutral100);
}

/// Una fila con algo a cada lado. Con tipografia grande, el lado derecho baja
/// a la linea de abajo en vez de apretar al izquierdo.
class _Line extends StatelessWidget {
  const _Line({
    required this.start,
    required this.end,
    super.key,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
  });

  final Widget start;
  final Widget end;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xxs,
        children: [start, end],
      ),
    );
  }
}
