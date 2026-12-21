import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/withholding_notifier.dart';

/// Comprobantes de retencion pendientes: los documentos recibidos que
/// esperan su comprobante.
///
/// El core no emite en lote (un `POST` por documento, cada uno firmado), asi
/// que cada fila abre su [WithholdingScreen] con [onWithholding]; al volver
/// la lista ya se recargo. Las notas que esperan su factura se listan sin
/// accion.
class WithholdingBatchScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const WithholdingBatchScreen({super.key, this.onBack, this.onWithholding});

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre el comprobante del documento recibido, con su id.
  final ValueChanged<String>? onWithholding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(withholdingBatchProvider);
    const title = 'Comprobantes de retención';
    return switch (async) {
      AsyncData(:final value) when value == null => withholdingFrame(
        onBack: onBack,
        title: title,
        children: [
          const InfoBanner.info(
            key: Key('withholding_batch_not_agent'),
            message: notWithholdingAgentMessage,
          ),
        ],
      ),
      AsyncData(:final value?) => withholdingFrame(
        onBack: onBack,
        title: title,
        subtitle: value.isEmpty
            ? null
            : '${value.where((p) => p.ready).length} por emitir',
        children: [
          if (value.isEmpty)
            const EmptyStateView(
              key: Key('withholding_batch_empty'),
              icon: LucideIcons.circleCheck,
              title: 'Sin retenciones pendientes',
              message:
                  'Los documentos que recibas con IVA aparecen aquí hasta '
                  'que emitas su comprobante.',
            )
          else ...[
            const Text(
              'El comprobante se emite y se firma uno por uno.',
              style: AppTypography.cardDescription,
            ),
            for (final item in value)
              _PendingRow(
                key: Key('withholding_batch_${item.document.id}'),
                item: item,
                onOpen: item.ready && onWithholding != null
                    ? () => onWithholding!(item.document.id)
                    : null,
              ),
          ],
        ],
      ),
      AsyncError(:final error) => withholdingFrame(
        onBack: onBack,
        title: title,
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar las retenciones',
            message: withholdingFailureMessage(failureOf(error)),
          ),
          AppButton.primary(
            key: const Key('withholding_batch_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(withholdingBatchProvider),
          ),
        ],
      ),
      _ => withholdingFrame(
        onBack: onBack,
        title: title,
        children: const [
          Center(
            key: Key('withholding_batch_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }
}

class _PendingRow extends StatelessWidget {
  const _PendingRow({required this.item, required this.onOpen, super.key});

  final PendingWithholding item;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final d = item.document;
    return AppCard(
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Text(nameForSentence(d.issuer.name), style: AppTypography.cardTitle),
          Text(
            '${documentKindName(d.type)} Nº ${d.number}, '
            '${formatShortDate(d.issuedAt)}',
            style: AppTypography.cardDescription,
          ),
          Text(
            'IVA ${formatCents(d.totals.totalVat)}',
            style: AppTypography.cardDescription,
          ),
          if (item.status == WithholdingStatus.awaitingInvoice)
            Text(
              withholdingBlockedMessage(item.status)!,
              style: AppTypography.cardDescription,
            )
          else
            AppButton.secondary(
              label: 'Emitir comprobante',
              icon: LucideIcons.receipt,
              size: AppButtonSize.md,
              onPressed: onOpen,
            ),
        ],
      ),
    );
  }
}
