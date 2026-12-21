import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/widgets/dispatch_widgets.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';

/// El tono de la etiqueta de cuanto se entrego de una factura.
StatusTone deliveryStatusTone(DeliveryStatus status) => switch (status) {
  DeliveryStatus.none => StatusTone.warning,
  DeliveryStatus.partial => StatusTone.info,
  DeliveryStatus.complete => StatusTone.success,
};

/// «Despacho de la mercancía» en el detalle de una factura emitida: cuanto
/// se entrego, lo pendiente de cada linea, sus ordenes y guias juntas
/// (flujo unico: las que nacieron de la factura y la que la factura cita)
/// y, mientras quede algo por entregar, «Crear orden de entrega» y «Crear
/// guía de despacho».
///
/// Es una columna para ir dentro del scroll de la pantalla. No navega:
/// [onNewDispatch] abre el asistente con el tipo y [onDispatch] un
/// despacho.
class InvoiceDeliveriesSection extends ConsumerWidget {
  /// Crea la seccion.
  const InvoiceDeliveriesSection({
    required this.invoiceId,
    super.key,
    this.onNewDispatch,
    this.onDispatch,
  });

  /// Id de la factura.
  final String invoiceId;

  /// Abre el asistente del despacho de esta factura, con el tipo elegido.
  final ValueChanged<DispatchType>? onNewDispatch;

  /// Abre una orden o guia, con su id.
  final ValueChanged<String>? onDispatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = invoiceDeliveriesProvider(invoiceId);
    final async = ref.watch(provider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Despacho de la mercancía',
              style: AppTypography.tabSectionTitle,
            ),
            if (async.asData?.value case final value?)
              StatusTag(
                key: const Key('deliveries_status'),
                label: value.status.label,
                tone: deliveryStatusTone(value.status),
              ),
          ],
        ),
        ...switch (async) {
          AsyncData(:final value) => _content(value),
          AsyncError(:final error) => [
            InfoBanner.error(
              key: const Key('deliveries_error'),
              title: 'No pudimos cargar el despacho de la mercancía',
              message: failureOf(error).message,
            ),
            AppButton.secondary(
              key: const Key('deliveries_retry'),
              label: 'Reintentar',
              icon: LucideIcons.refreshCw,
              onPressed: () => ref.invalidate(provider),
            ),
          ],
          _ => [
            const Center(
              key: Key('deliveries_loading'),
              child: CircularProgressIndicator(),
            ),
          ],
        },
      ],
    );
  }

  List<Widget> _content(InvoiceDeliveries value) => [
    NoteFacts(key: const Key('deliveries_lines'), [
      for (final line in value.lines)
        (
          line.description,
          line.pending <= 0
              ? 'Entregado'
              : 'Pendiente ${formatDispatchQuantity(line.pending)} de '
                    '${formatDispatchQuantity(line.invoiced)}',
        ),
    ]),
    if (value.status != DeliveryStatus.complete && onNewDispatch != null) ...[
      AppButton.secondary(
        key: const Key('deliveries_new_order'),
        label: 'Crear orden de entrega',
        icon: LucideIcons.navigation,
        onPressed: () => onNewDispatch!(DispatchType.deliveryOrder),
      ),
      AppButton.secondary(
        key: const Key('deliveries_new_guide'),
        label: 'Crear guía de despacho',
        icon: LucideIcons.navigation,
        onPressed: () => onNewDispatch!(DispatchType.dispatchGuide),
      ),
    ],
    if (value.orders.isEmpty)
      const Text(
        'Todavía no hay órdenes ni guías de esta factura.',
        style: AppTypography.cardDescription,
      )
    else
      for (final order in value.orders)
        DispatchRow(
          key: Key('deliveries_order_${order.id}'),
          dispatch: order,
          onTap: onDispatch == null ? null : () => onDispatch!(order.id),
        ),
  ];
}
