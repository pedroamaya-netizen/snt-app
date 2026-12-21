import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/issuer_condition.dart';
import 'package:seniat/features/invoicing/presentation/widgets/option_select_field.dart';

/// Como se paga una factura o una proforma: **Forma de pago** Bolivares |
/// Divisas | Mixto, **Condición de pago** Contado | Credito y, a credito, el
/// plazo.
///
/// En el pago mixto (07/12) se escribe cuanto se paga en divisas, en
/// dolares: el IGTF del 3 % se calcula solo sobre esa parte. Sin medio de
/// pago ni banco: el core pone el medio por defecto de la forma. Sin tasa
/// BCV del dia se puede tocar «Divisas» o «Mixto», pero dice que no se puede
/// y la pantalla no sigue ([foreignBlocked]).
class PaymentTermsFields extends StatelessWidget {
  /// Crea los campos.
  const PaymentTermsFields({
    required this.form,
    required this.condition,
    required this.creditDays,
    required this.toPayCents,
    required this.onForm,
    required this.onCondition,
    required this.onCreditDays,
    required this.keyPrefix,
    super.key,
    this.rate,
    this.foreignPaid,
    this.totalCents,
    this.onForeignPaid,
    this.showForeignError = false,
  });

  /// Moneda elegida.
  final PaymentForm form;

  /// Contado o credito.
  final PaymentCondition condition;

  /// Plazo del credito, en dias.
  final int creditDays;

  /// Total a pagar con el IGTF, para el equivalente en divisas.
  final int toPayCents;

  /// La tasa BCV del dia, o `null` si hoy no hay.
  final ExchangeRate? rate;

  /// Cambia la moneda.
  final ValueChanged<PaymentForm> onForm;

  /// Cambia la condicion.
  final ValueChanged<PaymentCondition> onCondition;

  /// Cambia el plazo.
  final ValueChanged<int> onCreditDays;

  /// Prefijo de las claves (`draft`, `qc`, `charge`): cada pantalla conserva
  /// las suyas.
  final String keyPrefix;

  /// El campo de lo pagado en divisas del pago mixto. Sin el, no se ofrece
  /// «Mixto».
  final TextEditingController? foreignPaid;

  /// El total sin IGTF, para validar que lo pagado en divisas no lo cubra.
  final int? totalCents;

  /// Cambio lo escrito en divisas.
  final VoidCallback? onForeignPaid;

  /// Muestra el error del monto en divisas aunque no se haya tocado.
  final bool showForeignError;

  /// `true` si se eligio Divisas o Mixto sin tasa BCV: no se puede seguir.
  static bool foreignBlocked(PaymentForm form, ExchangeRate? rate) =>
      form.needsRate && rate == null;

  /// `true` si con esta eleccion no se puede cobrar: sin tasa para divisas, o
  /// un pago mixto sin un monto en divisas valido.
  static bool blocked({
    required PaymentForm form,
    required ExchangeRate? rate,
    required String foreignPaidText,
    required int totalCents,
  }) =>
      foreignBlocked(form, rate) ||
      (form == PaymentForm.mixed &&
          mixedAmountProblem(
                usdCents: usdCentsOf(foreignPaidText),
                totalCents: totalCents,
                rate: rate?.rate,
              ) !=
              null);

  @override
  Widget build(BuildContext context) {
    final rate = this.rate;
    final equivalent = rate == null
        ? ''
        : formatForeignCents(foreignEquivalentOf(toPayCents, rate.rate));
    final mixedOffered = foreignPaid != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            const Text('Forma de pago', style: AppTypography.fieldLabel),
            SegmentedChoice<PaymentForm>(
              options: [
                (PaymentForm.bolivares, 'Bolívares'),
                (PaymentForm.foreign, 'Divisas'),
                if (mixedOffered) (PaymentForm.mixed, 'Mixto'),
              ],
              selected: form,
              onSelected: onForm,
              keyOf: (v) => '${keyPrefix}_form_${v.name}',
            ),
          ],
        ),
        if (foreignBlocked(form, rate))
          InfoBanner.error(
            key: Key('${keyPrefix}_no_rate'),
            message:
                'Hoy no hay tasa BCV publicada: elige bolívares para seguir.',
          )
        else if (rate != null && form == PaymentForm.foreign)
          InfoBanner.info(
            key: Key('${keyPrefix}_igtf'),
            title: 'Se suma el IGTF del 3 %',
            message:
                '$foreignCurrencyIgtfNotice El documento va en bolívares y '
                'muestra su equivalente: $equivalent.',
          )
        else if (rate != null && form == PaymentForm.mixed && mixedOffered)
          ..._mixed(rate),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            const Text('Condición de pago', style: AppTypography.fieldLabel),
            SegmentedChoice<PaymentCondition>(
              options: const [
                (PaymentCondition.cash, 'Contado'),
                (PaymentCondition.credit, 'Crédito'),
              ],
              selected: condition,
              onSelected: onCondition,
              keyOf: (v) => '${keyPrefix}_condition_${v.name}',
            ),
          ],
        ),
        if (condition == PaymentCondition.credit)
          OptionSelectField(
            fieldKey: '${keyPrefix}_days',
            label: 'Plazo del crédito',
            placeholder: 'Selecciona el plazo',
            options: [for (final d in creditTerms) '$d días'],
            value: '$creditDays días',
            onChanged: (v) => onCreditDays(int.parse(v.split(' ')[0])),
          ),
      ],
    );
  }

  /// El monto en divisas y lo que significa: su equivalente en bolivares y
  /// el IGTF que paga.
  List<Widget> _mixed(ExchangeRate rate) {
    final controller = foreignPaid!;
    final usd = usdCentsOf(controller.text);
    final problem = mixedAmountProblem(
      usdCents: usd,
      totalCents: totalCents ?? 0,
      rate: rate.rate,
    );
    final touched = controller.text.isNotEmpty || showForeignError;
    final bolivars = usd == null ? null : bolivarCentsOfUsd(usd, rate.rate);
    final igtf = igtfCents(
      0,
      PaymentForm.mixed,
      foreignBolivarCents: bolivars ?? 0,
    );
    return [
      AppTextField(
        key: Key('${keyPrefix}_foreign_paid'),
        label: r'¿Cuánto paga en divisas? (US$)',
        hint: '0,00',
        prefixIcon: LucideIcons.banknote,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        helperText: 'El resto lo paga en bolívares.',
        errorText: touched ? problem : null,
        onChanged: (_) => onForeignPaid?.call(),
      ),
      if (problem == null && bolivars != null)
        InfoBanner.info(
          key: Key('${keyPrefix}_mixed_igtf'),
          title: 'IGTF del 3 % solo sobre lo pagado en divisas',
          message:
              '${formatForeignCents(usd!)} equivalen a '
              '${formatCents(bolivars)}: el IGTF es ${formatCents(igtf)}. '
              'En bolívares paga '
              '${formatCents((totalCents ?? 0) - bolivars)}.',
        ),
    ];
  }
}
