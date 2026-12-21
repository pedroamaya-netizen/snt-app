import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/features/invoicing/data/withholding_pdf.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/withholding_voucher_view.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

/// Un comprobante de retencion por su id: es lo que abre el proveedor desde
/// «Retención: comprobante Nº …» en el detalle de su factura o nota. El core
/// solo lo devuelve al agente o al proveedor del comprobante.
class WithholdingVoucherScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const WithholdingVoucherScreen({
    required this.voucherId,
    super.key,
    this.onBack,
    this.pdfBuilder = defaultWithholdingPdfBuilder,
  });

  /// Id del comprobante en el core.
  final String voucherId;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Arma el PDF del comprobante; los tests lo reemplazan.
  final WithholdingPdfBuilder pdfBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(withholdingVoucherProvider(voucherId));
    return switch (async) {
      AsyncData(:final value) => withholdingFrame(
        onBack: onBack,
        subtitle: 'Nº ${value.number}',
        children: [
          WithholdingVoucherView(voucher: value, pdfBuilder: pdfBuilder),
        ],
      ),
      AsyncError(:final error) => withholdingFrame(
        onBack: onBack,
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar el comprobante',
            message: withholdingFailureMessage(failureOf(error)),
          ),
          AppButton.primary(
            key: const Key('withholding_voucher_retry'),
            label: 'Reintentar',
            onPressed: () =>
                ref.invalidate(withholdingVoucherProvider(voucherId)),
          ),
        ],
      ),
      _ => withholdingFrame(
        onBack: onBack,
        children: const [
          Center(
            key: Key('withholding_voucher_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }
}
