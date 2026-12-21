import 'package:flutter/material.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_card.dart';

/// Urgencia de un compromiso, como `urgencia` del kit v3: vencido, pronto
/// (siete dias o menos) o normal.
enum DueUrgency {
  /// Ya vencio.
  overdue,

  /// Vence en siete dias o menos.
  soon,

  /// Falta mas.
  normal;

  /// La urgencia a [days] dias del vencimiento.
  static DueUrgency of(int days) => days < 0
      ? overdue
      : days <= 7
      ? soon
      : normal;

  /// Fondo del bloque de la fecha.
  Color get surface => switch (this) {
    overdue => AppColors.red50,
    soon => AppColors.warningSurface,
    normal => AppColors.brand50,
  };

  /// Color del texto: el del bloque y el de la linea de debajo del titulo.
  Color get foreground => switch (this) {
    overdue => AppColors.red600,
    soon => AppColors.warningIcon,
    normal => AppColors.brand900,
  };
}

/// Dias de [today] a [date], contando dias de calendario.
int daysUntil(DateTime date, DateTime today) => DateTime.utc(
  date.year,
  date.month,
  date.day,
).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

/// «Venció hace 3 días», «Vence hoy», «Vence mañana» o «Vence en 12 días»
/// (`textoVence` del kit).
String dueText(int days) => switch (days) {
  -1 => 'Venció hace 1 día',
  < 0 => 'Venció hace ${-days} días',
  0 => 'Vence hoy',
  1 => 'Vence mañana',
  _ => 'Vence en $days días',
};

/// Fecha `dd/MM/yyyy`.
String shortDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

const _shortMonths = [
  'ENE',
  'FEB',
  'MAR',
  'ABR',
  'MAY',
  'JUN',
  'JUL',
  'AGO',
  'SEP',
  'OCT',
  'NOV',
  'DIC',
];

/// El monto sin «Bs.» («126.341,76»), para pintar la moneda aparte.
String amountDigits(num amount) =>
    formatBolivaresAmount(amount).replaceFirst('Bs. ', '');

/// Monto con «Bs.» chico y gris delante, como el diseño. Los negativos van en
/// rojo.
class StatementAmount extends StatelessWidget {
  /// Crea el monto.
  const StatementAmount(this.amount, {super.key, this.large = false});

  /// El monto, o `null` si el backend no lo trae.
  final num? amount;

  /// La cifra grande del resumen (24) en vez de la de una fila (15).
  final bool large;

  @override
  Widget build(BuildContext context) {
    final amount = this.amount;
    final figure = large
        ? AppTypography.summaryFigure.copyWith(color: AppColors.textPrimary)
        : AppTypography.cardTitle;
    final currency = large
        ? AppTypography.summaryFigureUnit
        : AppTypography.tagLabel.copyWith(color: AppColors.textSecondary);
    if (amount == null) return Text('—', style: figure);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'Bs. ', style: currency),
          TextSpan(
            text: amountDigits(amount),
            style: amount < 0
                ? figure.copyWith(color: AppColors.red600)
                : figure,
          ),
        ],
      ),
      semanticsLabel: formatBolivaresAmount(amount),
    );
  }
}

/// Bloque de la fecha de un compromiso: el dia grande y el mes en tres
/// letras, con el color de su urgencia.
class DueDateBlock extends StatelessWidget {
  /// Crea el bloque.
  const DueDateBlock({required this.date, required this.urgency, super.key});

  /// El vencimiento.
  final DateTime date;

  /// Su urgencia.
  final DueUrgency urgency;

  @override
  Widget build(BuildContext context) {
    // Alto minimo y no fijo: con la letra grande el bloque crece.
    return Container(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxs,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: urgency.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${date.day}',
            style: AppTypography.tabSectionTitle.copyWith(
              color: urgency.foreground,
              height: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            _shortMonths[date.month - 1],
            style: AppTypography.tagLabel.copyWith(
              color: urgency.foreground,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila del estado de cuenta (`FilaCuenta` del diseño): el titulo con todo
/// el ancho y, debajo, la fecha a la izquierda y el monto a la derecha.
class StatementRow extends StatelessWidget {
  /// Crea la fila.
  const StatementRow({
    required this.leading,
    required this.title,
    required this.meta,
    required this.amount,
    required this.onTap,
    super.key,
    this.metaColor,
  });

  /// El icono del tipo o el bloque de la fecha.
  final Widget leading;

  /// Que es; nunca se corta.
  final String title;

  /// La linea de debajo, a la izquierda.
  final String meta;

  /// Color de [meta]; sin el, gris. Con color va en semibold.
  final Color? metaColor;

  /// Monto de la derecha.
  final num? amount;

  /// Abre el detalle.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.cardTitle),
                  const SizedBox(height: 2),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: AppSpacing.sm,
                    children: [
                      Text(
                        meta,
                        style: metaColor == null
                            ? AppTypography.cardDescription
                            : AppTypography.cardDescription.copyWith(
                                color: metaColor,
                                fontWeight: FontWeight.w600,
                              ),
                      ),
                      StatementAmount(amount),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resumen de la vista: etiqueta, el monto a todo el ancho y una linea de
/// detalle, con la alerta en rojo (`Resumen` del diseño).
class StatementSummary extends StatelessWidget {
  /// Crea el resumen.
  const StatementSummary({
    required this.label,
    required this.amount,
    required this.detail,
    super.key,
    this.alert,
  });

  /// «Últimos 12 meses», «Por pagar», «Por conciliar».
  final String label;

  /// La suma de la vista.
  final num amount;

  /// «3 transacciones».
  final String detail;

  /// «1 vencido», en rojo.
  final String? alert;

  @override
  Widget build(BuildContext context) {
    final alert = this.alert;
    return AppCard(
      key: const Key('statement_summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.cardDescription),
          const SizedBox(height: AppSpacing.xxs),
          StatementAmount(amount, large: true),
          const SizedBox(height: AppSpacing.xxs),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: detail),
                if (alert != null) ...[
                  const TextSpan(text: ', '),
                  TextSpan(
                    text: alert,
                    style: const TextStyle(
                      color: AppColors.red600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
            style: AppTypography.cardDescription,
          ),
        ],
      ),
    );
  }
}
