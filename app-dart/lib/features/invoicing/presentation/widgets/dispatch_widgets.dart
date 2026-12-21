import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// El marco de las pantallas de despachos que no son un asistente: un solo
/// paso, sin rotulo de paso.
Widget dispatchFrame({
  required List<Widget> children,
  VoidCallback? onBack,
  String title = 'Órdenes y guías',
  String? subtitle,
}) => ProcessScaffold(
  processName: 'Despachos',
  step: 1,
  totalSteps: 1,
  showsStepLabel: false,
  title: title,
  subtitle: subtitle,
  onBack: onBack,
  children: children,
);

/// El tono de la etiqueta del estado de un despacho: el anulado en error,
/// lo que espera una factura en aviso y lo entregado en exito.
/// [assumeDelivered] es la entrega que espera «Deshacer».
StatusTone dispatchStatusTone(Dispatch d, {bool assumeDelivered = false}) {
  if (d.isVoided) return StatusTone.error;
  if (assumeDelivered || d.isDelivered) return StatusTone.success;
  return switch (d.billing) {
    DispatchBilling.pending => StatusTone.warning,
    DispatchBilling.invoiced => StatusTone.info,
    DispatchBilling.notApplicable => StatusTone.neutral,
  };
}

/// La etiqueta del estado de un despacho (flujo unico: anulado, entregado
/// o como va su facturacion).
class DispatchStatusTag extends StatelessWidget {
  /// Crea la etiqueta.
  const DispatchStatusTag(
    this.dispatch, {
    super.key,
    this.assumeDelivered = false,
  });

  /// El despacho.
  final Dispatch dispatch;

  /// Si se muestra entregado aunque el core todavia no lo sepa (la entrega
  /// que espera «Deshacer»).
  final bool assumeDelivered;

  @override
  Widget build(BuildContext context) => StatusTag(
    label: assumeDelivered && !dispatch.isVoided
        ? 'Entregada'
        : dispatchStateLabel(dispatch),
    tone: dispatchStatusTone(dispatch, assumeDelivered: assumeDelivered),
  );
}

/// Una fila de despacho: tipo y numero, destinatario, fecha y estado. Toca
/// para abrir el detalle.
class DispatchRow extends StatelessWidget {
  /// Crea la fila.
  const DispatchRow({required this.dispatch, super.key, this.onTap});

  /// El despacho.
  final Dispatch dispatch;

  /// Abre el detalle.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final d = dispatch;
    return AppCard(
      showBorder: true,
      showShadow: false,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          // Wrap y no Row: con texto grande en 320px la etiqueta baja.
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(dispatchTitle(d), style: AppTypography.cardTitle),
              DispatchStatusTag(d),
            ],
          ),
          Text(d.recipient.name, style: AppTypography.cardDescription),
          Text(
            [
              formatShortDate(d.issuedAt),
              if (d.controlNumber case final control?) 'Control $control',
              linesCountText(d.lines.length),
            ].join(' · '),
            style: AppTypography.cardDescription,
          ),
        ],
      ),
    );
  }
}

/// `1 línea`, `3 líneas`.
String linesCountText(int count) => count == 1 ? '1 línea' : '$count líneas';
