import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

/// El desglose del talonario: el `ResumenTotales` del prototipo.
///
/// Una tarjeta titulada «Resumen» con cada item, las promociones y regalos
/// como lineas en negativo (18/12), el exento, la base y el IVA de cada
/// alicuota (la adicional como «16 % + 15 %», con el IVA partido en sus dos
/// partes), lo que rebajan las promociones, el IGTF (si se paga en divisas)
/// y, en una banda destacada, el total a pagar.
/// Los montos salen de [computeDraftTotals], el mismo calculo del core.
/// Sirve de pie de la lista de items y de la revision.
///
/// Con [reference], debajo del total va «Equivalente en EUR: € x» y, en una
/// sola linea, la tasa BCV de esa moneda con su fecha valor; debajo,
/// [referenceControl] (el selector de la moneda, 14/12).
class DocumentSummaryCard extends StatelessWidget {
  /// Crea el resumen de [items] pagados en [form].
  const DocumentSummaryCard({
    required this.items,
    required this.form,
    this.bcvRate,
    this.foreignPaidCents,
    this.reference,
    this.referenceControl,
    this.promotions = const [],
    super.key,
  });

  /// Los items del documento.
  final List<ContingencyItem> items;

  /// Las promociones y regalos, como lineas en negativo: rebajan el total,
  /// no la base ni el IVA.
  final List<DocumentPromotion> promotions;

  /// Moneda en que se paga: con divisas se suma el IGTF.
  final PaymentForm form;

  /// La tasa BCV vigente (bolivares por dolar), para el equivalente en
  /// dolares. Sin ella no se muestra el equivalente.
  final double? bcvRate;

  /// Solo en el pago mixto: lo pagado en divisas, en centimos de dolar. El
  /// IGTF es el 3 % de esa parte en bolivares.
  final int? foreignPaidCents;

  /// La moneda de referencia elegida con su tasa (11/12), el dolar
  /// incluido. Con ella, el equivalente del total a pagar sale en esa moneda
  /// en vez del de dolares.
  final ExchangeRate? reference;

  /// Lo que va debajo del equivalente, dentro de la banda del total: el
  /// selector de la moneda de referencia, para ver al momento lo que cambia.
  final Widget? referenceControl;

  static String _lineName(ContingencyItem item, int index) =>
      item.description.isEmpty ? 'Ítem ${index + 1}' : item.description;

  @override
  Widget build(BuildContext context) {
    final draft = computeDraftTotals(items, promotions: promotions);
    final totals = computeTotals(items, promotions: promotions);
    final paid = foreignPaidCents;
    final rate = bcvRate;
    final igtf = igtfCents(
      totals.totalCents,
      form,
      foreignBolivarCents: paid != null && rate != null
          ? bolivarCentsOfUsd(paid, rate)
          : 0,
    );
    final foreign = igtf > 0;
    final taxed = [
      for (final rate in [VatRate.general, VatRate.reduced, VatRate.additional])
        if (draft.baseOf(rate) > 0) rate,
    ];
    final exempt = draft.baseOf(VatRate.exempt);
    final rows = <(String, String)>[
      if (exempt > 0) (baseRowLabel(VatRate.exempt), formatCents(exempt)),
      if (taxed.isEmpty) ...[
        ('Base imponible', formatCents(0)),
        ('IVA', formatCents(0)),
      ],
      for (final rate in taxed)
        (
          taxed.length > 1 || rate == VatRate.additional
              ? baseRowLabel(rate)
              : 'Base imponible',
          formatCents(draft.baseOf(rate)),
        ),
      for (final rate in taxed)
        for (final (label, cents) in vatRowsOf(
          rate,
          draft.baseOf(rate),
          draft.vatOf(rate),
        ))
          (label, formatCents(cents)),
      if (draft.promotions > 0)
        ('Promociones y regalos', formatCents(-draft.promotions)),
      if (foreign)
        (
          form == PaymentForm.mixed
              ? 'IGTF 3 % (parte en divisas)'
              : 'IGTF 3 %',
          formatCents(igtf),
        ),
    ];
    return Semantics(
      container: true,
      label: 'Resumen',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  0,
                ),
                child: Text('Resumen', style: AppTypography.cardTitle),
              ),
              _lines(),
              _rows(rows),
              _TotalBand(
                totals: totals,
                igtf: igtf,
                hasExempt: exempt > 0,
                hasDiscount: draft.promotions > 0,
                foreign: foreign,
                bcvRate: bcvRate,
                reference: reference,
                referenceControl: referenceControl,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lines() => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => _lineList(constraints.maxWidth),
    ),
  );

  Widget _lineList(double width) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.xs,
    children: [
      for (final (i, item) in items.indexed) ...[
        _line(item, i, width),
      ],
      for (final (i, promotion) in promotions.indexed)
        _promotionLine(promotion, i, width),
    ],
  );

  /// La linea de un item: cantidad, descripcion y monto sin rebajar.
  Widget _line(ContingencyItem item, int i, double width) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${formatQuantity(item.quantity)} ×',
                style: AppTypography.dataLabel,
              ),
              TextSpan(text: ' ${_lineName(item, i)}'),
              if (item.vat == VatRate.exempt)
                const TextSpan(
                  text: ' (E)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
            ],
          ),
          style: AppTypography.dataLabel.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
      ),
      // El monto no pasa de la mitad de la fila: si es enorme se
      // encoge antes de comerse la descripcion.
      ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width / 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            formatCentsDigits(item.amountCents),
            style: AppTypography.dataValue,
          ),
        ),
      ),
    ],
  );

  /// Una promocion o regalo, despues de los items: su texto y el monto que
  /// rebaja (con IVA), en negativo.
  Widget _promotionLine(DocumentPromotion promotion, int i, double width) =>
      Row(
        key: Key('summary_promotion_$i'),
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: Text(
              promotion.description.trim().isEmpty
                  ? 'Promoción / Regalo'
                  : promotion.description.trim(),
              style: AppTypography.cardDescription,
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width / 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '-${formatCentsDigits(promotion.amountCents)}',
                style: AppTypography.cardDescription,
              ),
            ),
          ),
        ],
      );

  Widget _rows(List<(String, String)> rows) => Container(
    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.neutral100)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        for (final (label, value) in rows)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text(label, style: AppTypography.dataLabel),
              Text(value, style: AppTypography.dataValue),
            ],
          ),
      ],
    ),
  );
}

/// La banda del total a pagar, con el reparto entre base e IVA.
class _TotalBand extends StatelessWidget {
  const _TotalBand({
    required this.totals,
    required this.igtf,
    required this.hasExempt,
    required this.foreign,
    required this.hasDiscount,
    this.bcvRate,
    this.reference,
    this.referenceControl,
  });

  final ContingencyTotals totals;
  final int igtf;
  final bool hasExempt;
  final bool hasDiscount;
  final bool foreign;
  final double? bcvRate;
  final ExchangeRate? reference;
  final Widget? referenceControl;

  String get _subtitle {
    final parts = [
      'Base imponible',
      if (hasExempt) 'montos sin IVA',
      'IVA',
      if (foreign) 'IGTF',
    ].join(' + ');
    return hasDiscount ? '$parts, menos las promociones y regalos' : parts;
  }

  @override
  Widget build(BuildContext context) {
    final vat = totals.vatCents;
    final total = totals.totalCents;
    return ColoredBox(
      color: AppColors.brand50,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // La etiqueta toma lo que sobra y el monto va pegado a la
            // derecha, sin pasar de la mitad de la banda (si no, se encoge).
            LayoutBuilder(
              builder: (context, constraints) => Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: Text(
                      'Total a pagar',
                      style: AppTypography.cardTitle.copyWith(
                        color: AppColors.brand900,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.6,
                    ),
                    child: BolivaresAmount(
                      key: const Key('summary_total'),
                      cents: total + igtf,
                      style: AppTypography.sectionTitle,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text(_subtitle, style: AppTypography.cardDescription),
            if (vat > 0 && total > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              _split(vat, total),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xxs,
                children: [
                  _legend(
                    AppColors.brand900,
                    'Base ${formatCents(totals.baseCents)}',
                  ),
                  _legend(AppColors.yellow, 'IVA ${formatCents(vat)}'),
                ],
              ),
            ],
            if (draftCurrencyEquivalent(total, total + igtf, reference)
                case final equivalent?) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                referenceEquivalentText(equivalent),
                key: const Key('summary_reference'),
                style: AppTypography.dataValue.copyWith(
                  color: AppColors.brand900,
                ),
              ),
              // La unica mencion de la tasa en el resumen.
              Text(
                referenceRateLabel(reference!),
                key: const Key('summary_reference_rate'),
                style: AppTypography.cardDescription,
              ),
            ] else if (bcvRate case final rate? when foreign) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Equivale a '
                '${formatForeignCents(foreignEquivalentOf(total + igtf, rate))}'
                ' (tasa BCV ${formatExchangeRate(rate)}).',
                style: AppTypography.cardDescription,
              ),
            ],
            if (referenceControl case final control?) ...[
              const SizedBox(height: AppSpacing.sm),
              control,
            ],
          ],
        ),
      ),
    );
  }

  /// La barra: la base en azul y el IVA en amarillo, a su proporcion.
  Widget _split(int vat, int total) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: SizedBox(
      height: 6,
      child: ColoredBox(
        color: AppColors.surfaceWhite,
        child: Row(
          children: [
            Expanded(
              flex: total - vat,
              child: const ColoredBox(color: AppColors.brand900),
            ),
            Expanded(
              flex: vat,
              child: const ColoredBox(color: AppColors.yellow),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _legend(Color color, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: 8),
      ),
      Flexible(child: Text(text, style: AppTypography.cardDescription)),
    ],
  );
}
