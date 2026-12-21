import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/search_filters.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/widgets/dispatch_widgets.dart';

/// Ordenes de entrega y guias de despacho emitidas por la cuenta, con
/// filtros por tipo y por estado, y los accesos a una orden y a una guia
/// nuevas (flujo unico: las dos con o sin factura y con cualquier motivo).
///
/// No navega: [onDispatch] abre un despacho, [onNewOrder] la orden nueva y
/// [onNewGuide] la guia nueva.
class DispatchesScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const DispatchesScreen({
    super.key,
    this.onBack,
    this.onDispatch,
    this.onNewOrder,
    this.onNewGuide,
  });

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un despacho, con su id.
  final ValueChanged<String>? onDispatch;

  /// Abre el asistente de una orden de entrega.
  final VoidCallback? onNewOrder;

  /// Abre el asistente de una guia de despacho.
  final VoidCallback? onNewGuide;

  @override
  ConsumerState<DispatchesScreen> createState() => _DispatchesScreenState();
}

class _DispatchesScreenState extends ConsumerState<DispatchesScreen> {
  DispatchType? _type;
  DispatchStatus? _status;

  static const _all = 'todos';

  @override
  Widget build(BuildContext context) {
    final provider = dispatchListProvider(type: _type, status: _status);
    final async = ref.watch(provider);
    return dispatchFrame(
      onBack: widget.onBack,
      children: [
        const Text(
          'Amparan el traslado de la mercancía: sin IVA (el precio, si lo '
          'llevan, es referencial) y fuera del libro de ventas.',
          style: AppTypography.cardDescription,
        ),
        AppButton.primary(
          key: const Key('dispatches_new_order'),
          label: 'Nueva orden de entrega',
          icon: LucideIcons.filePlus2,
          onPressed: widget.onNewOrder,
        ),
        AppButton.secondary(
          key: const Key('dispatches_new_guide'),
          label: 'Nueva guía de despacho',
          icon: LucideIcons.navigation,
          onPressed: widget.onNewGuide,
        ),
        SegmentedChoice<DispatchType?>(
          key: const Key('dispatches_type'),
          options: [
            (null, 'Todos'),
            for (final t in DispatchType.values)
              (
                t,
                t == DispatchType.deliveryOrder ? 'Órdenes' : 'Guías',
              ),
          ],
          selected: _type,
          onSelected: (value) => setState(() => _type = value),
          keyOf: (value) => 'dispatches_type_${value?.code ?? _all}',
        ),
        QuickFilterRow(
          keyPrefix: 'dispatches_status_',
          label: 'Estado',
          options: [
            (key: _all, label: 'Todos', selected: _status == null),
            for (final s in DispatchStatus.values)
              (key: s.code, label: s.label, selected: _status == s),
          ],
          onTap: (key) =>
              setState(() => _status = DispatchStatus.fromCode(key)),
        ),
        ...switch (async) {
          AsyncData(:final value) when value.isEmpty => [
            const EmptyStateView(
              key: Key('dispatches_empty'),
              icon: LucideIcons.fileText,
              iconColor: AppColors.neutral500,
              title: 'Sin despachos',
              message:
                  'Las órdenes de entrega y guías que emitas aparecen '
                  'aquí.',
            ),
          ],
          AsyncData(:final value) => [
            for (final d in value)
              DispatchRow(
                key: Key('dispatches_row_${d.id}'),
                dispatch: d,
                onTap: widget.onDispatch == null
                    ? null
                    : () => widget.onDispatch!(d.id),
              ),
          ],
          AsyncError(:final error) => [
            EmptyStateView(
              icon: LucideIcons.cloudOff,
              iconColor: AppColors.error,
              title: 'No pudimos cargar los despachos',
              message: failureOf(error).message,
            ),
            AppButton.primary(
              key: const Key('dispatches_retry'),
              label: 'Reintentar',
              onPressed: () => ref.invalidate(provider),
            ),
          ],
          _ => [
            const Center(
              key: Key('dispatches_loading'),
              child: CircularProgressIndicator(),
            ),
          ],
        },
      ],
    );
  }
}
