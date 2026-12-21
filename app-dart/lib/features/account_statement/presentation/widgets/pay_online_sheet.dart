import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';
import 'package:seniat/features/account_statement/presentation/account_statement_providers.dart';

/// El compromiso que «Pagar por internet» ofrece pagar.
@immutable
final class CommitmentPayment {
  /// Crea el pago.
  const CommitmentPayment({
    required this.commitmentId,
    required this.concept,
    this.amount,
  });

  /// `idCompromiso` del backend.
  final int commitmentId;

  /// Que es («IVA de octubre 2026»).
  final String concept;

  /// Monto de la lista, por si la planilla no lo trae.
  final num? amount;
}

/// **Pagar por internet** del detalle de un compromiso (T6, diseño del
/// 21/11): abre la hoja con la planilla y los bancos recaudadores.
///
/// Es la opcion «Electrónica» de Compromisos de pagos del portal. La app no
/// paga: lleva a la pagina del banco, y la persona paga en su banca en linea
/// con el numero de planilla. Backend da el inicio del banco, no un enlace
/// con la planilla, asi que la app la copia al portapapeles al abrirlo.
class PayOnlineButton extends StatelessWidget {
  /// Crea el boton.
  const PayOnlineButton({required this.payment, super.key});

  /// El compromiso.
  final CommitmentPayment payment;

  @override
  Widget build(BuildContext context) {
    return AppButton.primary(
      key: const Key('pay_online'),
      label: 'Pagar por internet',
      icon: LucideIcons.globe,
      onPressed: () => unawaited(
        showAppBottomSheet<void>(
          context,
          title: 'Pagar por internet',
          scrollable: true,
          child: PayOnlineSheet(payment: payment),
        ),
      ),
    );
  }
}

/// Contenido de la hoja «Pagar por internet»: pide la planilla al abrirse.
class PayOnlineSheet extends ConsumerWidget {
  /// Crea la hoja.
  const PayOnlineSheet({required this.payment, super.key});

  /// El compromiso.
  final CommitmentPayment payment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = paymentSlipProvider(payment.commitmentId);
    return switch (ref.watch(provider)) {
      AsyncData(:final value) => _Slip(payment: payment, slip: value),
      AsyncError(:final error) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          InfoBanner.error(
            key: const Key('pay_online_error'),
            title: 'No pudimos cargar los bancos',
            message: failureOf(error).message,
          ),
          AppButton.secondary(
            key: const Key('pay_online_retry'),
            label: 'Reintentar',
            icon: LucideIcons.refreshCw,
            onPressed: () => ref.invalidate(provider),
          ),
        ],
      ),
      _ => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: SeniatLoader(width: 72)),
      ),
    };
  }
}

class _Slip extends ConsumerWidget {
  const _Slip({required this.payment, required this.slip});

  final CommitmentPayment payment;
  final PaymentSlip slip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final number = slip.slipNumber;
    final amount = slip.amount ?? payment.amount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        DataList(
          rows: [
            ('Compromiso', payment.concept),
            if (number != null) ('Planilla', number),
            if (amount != null) ('Monto', formatBolivaresAmount(amount)),
          ],
        ),
        Text(
          number == null
              ? 'Elige tu banco y paga en su banca en línea.'
              : 'Elige tu banco y paga en su banca en línea con el número '
                    'de planilla. Al abrirlo, lo copiamos para que lo pegues.',
          style: AppTypography.paragraph,
        ),
        if (slip.banks.isEmpty)
          const InfoBanner.info(
            key: Key('pay_online_no_banks'),
            message:
                'Por ahora no hay bancos para pagar por internet. Intenta '
                'más tarde.',
          )
        else
          GroupedList(
            rows: [
              for (final (index, bank) in slip.banks.indexed)
                ListRow(
                  key: Key('pay_online_bank_$index'),
                  icon: LucideIcons.landmark,
                  title: bank.name,
                  onTap: () => unawaited(_open(context, ref, bank, number)),
                ),
            ],
          ),
      ],
    );
  }

  /// Copia la planilla, cierra la hoja y abre la pagina del banco.
  ///
  /// El aviso se pinta antes de cerrar: vive en el `Overlay` raiz y
  /// sobrevive a la hoja, pero despues de cerrarla este `context` ya no
  /// sirve.
  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    CollectingBank bank,
    String? number,
  ) async {
    final links = ref.read(externalLinkServiceProvider);
    final navigator = Navigator.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);
    if (number != null) {
      await Clipboard.setData(ClipboardData(text: number));
    }
    navigator.pop();
    final opened = await links.open(bank.site);
    showAppToastIn(
      overlay,
      opened
          ? 'Te llevamos a ${bank.name}'
          : 'No pudimos abrir la página de ${bank.name}',
      text: [
        if (number != null && opened)
          'Copiamos la planilla $number: pégala en su banca en línea.'
        else if (number != null)
          'Entra a su banca en línea con la planilla $number, que ya copiamos.',
        'Cuando el banco reporte el pago, aparecerá en Transacciones.',
      ].join(' '),
      tone: opened ? AppToastTone.info : AppToastTone.error,
    );
  }
}
