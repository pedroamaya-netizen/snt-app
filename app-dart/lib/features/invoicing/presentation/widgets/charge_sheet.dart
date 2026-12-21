import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_summary_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/payment_terms_fields.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// «Cobrar» (07/12): en una sola hoja, la forma de pago (Bolivares, Divisas
/// o Mixto), la condicion, el resumen de la factura y la firma con la huella.
///
/// No llama a nadie: [onSign] recibe la forma de pago elegida y la clave
/// (vacia si se firma con el telefono) y devuelve el resultado. La forma de
/// pago empieza en [initial].
class ChargeSheet extends StatefulWidget {
  /// Crea la hoja.
  const ChargeSheet({
    required this.items,
    required this.receiverName,
    required this.onBiometrics,
    required this.onSign,
    super.key,
    this.rate,
    this.reference,
    this.initial = const PaymentChoice(
      form: PaymentForm.bolivares,
      condition: PaymentCondition.cash,
    ),
    this.requiresKey = true,
    this.promotions = const [],
  });

  /// Los items de la factura.
  final List<ContingencyItem> items;

  /// Las promociones y regalos: lineas en negativo que rebajan el total.
  final List<DocumentPromotion> promotions;

  /// A quien se le factura, para el resumen.
  final String receiverName;

  /// La tasa BCV del dia, o `null` si hoy no hay.
  final ExchangeRate? rate;

  /// La moneda de referencia elegida en el asistente, con su tasa: el
  /// resumen muestra el equivalente en ella. `null`, el de dolares.
  final ExchangeRate? reference;

  /// La forma de pago con que abre.
  final PaymentChoice initial;

  /// Confirma la biometria: `null` si se confirmo, o el problema a mostrar.
  final Future<String?> Function() onBiometrics;

  /// Firma con la forma de pago elegida y la clave.
  final Future<SignResult> Function(PaymentChoice choice, String key) onSign;

  /// Si pide la clave del certificado. `false` cuando se firma con el
  /// telefono.
  final bool requiresKey;

  /// Abre la hoja. Devuelve la factura emitida, o `null` si se cerro sin
  /// firmar.
  static Future<FiscalDocument?> show(
    BuildContext context, {
    required List<ContingencyItem> items,
    required String receiverName,
    required Future<String?> Function() onBiometrics,
    required Future<SignResult> Function(PaymentChoice choice, String key)
    onSign,
    List<DocumentPromotion> promotions = const [],
    ExchangeRate? rate,
    ExchangeRate? reference,
    PaymentChoice initial = const PaymentChoice(
      form: PaymentForm.bolivares,
      condition: PaymentCondition.cash,
    ),
    bool requiresKey = true,
  }) => showAppBottomSheet<FiscalDocument>(
    context,
    title: 'Cobrar y firmar',
    child: ChargeSheet(
      items: items,
      promotions: promotions,
      receiverName: receiverName,
      rate: rate,
      reference: reference,
      initial: initial,
      onBiometrics: onBiometrics,
      onSign: onSign,
      requiresKey: requiresKey,
    ),
  );

  @override
  State<ChargeSheet> createState() => _ChargeSheetState();
}

class _ChargeSheetState extends State<ChargeSheet> {
  late PaymentForm _form = widget.initial.form;
  late PaymentCondition _condition = widget.initial.condition;
  late int _days = widget.initial.creditDays ?? defaultCreditDays;
  late final _foreignPaid = TextEditingController(
    text: switch (widget.initial.foreignPaidCents) {
      final cents? => formatCentsDigits(cents),
      null => '',
    },
  );

  @override
  void dispose() {
    _foreignPaid.dispose();
    super.dispose();
  }

  PaymentChoice get _choice => PaymentChoice(
    form: _form,
    condition: _condition,
    creditDays: _condition == PaymentCondition.credit ? _days : null,
    foreignPaidCents: _form == PaymentForm.mixed
        ? usdCentsOf(_foreignPaid.text)
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final totals = computeTotals(
      widget.items,
      promotions: widget.promotions,
    );
    final rate = widget.rate;
    final choice = _choice;
    final paid = choice.foreignPaidCents;
    final igtf = igtfCents(
      totals.totalCents,
      _form,
      foreignBolivarCents: paid != null && rate != null
          ? bolivarCentsOfUsd(paid, rate.rate)
          : 0,
    );
    final toPay = totals.totalCents + igtf;
    final blocked = PaymentTermsFields.blocked(
      form: _form,
      rate: rate,
      foreignPaidText: _foreignPaid.text,
      totalCents: totals.totalCents,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        PaymentTermsFields(
          keyPrefix: 'charge',
          form: _form,
          condition: _condition,
          creditDays: _days,
          toPayCents: toPay,
          totalCents: totals.totalCents,
          rate: rate,
          foreignPaid: _foreignPaid,
          onForeignPaid: () => setState(() {}),
          onForm: (v) => setState(() => _form = v),
          onCondition: (v) => setState(() => _condition = v),
          onCreditDays: (v) => setState(() => _days = v),
        ),
        DocumentSummaryCard(
          items: widget.items,
          promotions: widget.promotions,
          form: _form,
          bcvRate: rate?.rate,
          foreignPaidCents: paid,
          reference: widget.reference,
        ),
        // Sin pantalla de revision, el aviso va justo antes de firmar.
        const InfoBanner.warning(
          key: Key('charge_warning'),
          message:
              'Firmada ya no se puede cambiar. Los errores se corrigen con '
              'una nota de crédito o de débito.',
        ),
        SignSheet(
          key: const Key('charge_sign'),
          rows: [
            ('Para', nameForSentence(widget.receiverName)),
            (igtf > 0 ? 'Total con IGTF' : 'Total a pagar', formatCents(toPay)),
          ],
          enabled: !blocked,
          startLabel: 'Firmar la factura',
          requiresKey: widget.requiresKey,
          onBiometrics: widget.onBiometrics,
          onSign: (key) => widget.onSign(_choice, key),
        ),
      ],
    );
  }
}
