import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/presentation/other_addresses_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';

/// Domicilios: el `Domicilios` del diseno (SeniatApp 3).
///
/// El domicilio fiscal es real (`GET /api/taxpayers/addresses/me`) y se cambia
/// desde Actualizar RIF. Sin domicilio fiscal, ofrece registrarlo con el
/// mismo asistente: desde backend `12887e1c` (2026-11-16) la escritura lo crea
/// si no existe.
///
/// «Otras direcciones» son las demas filas del padron (B-30, backend del
/// 2026-11-30): se agregan y editan en su formulario y se eliminan aca, tras
/// confirmar. Las de un tipo que la app no administra se ven sin botones.
class FiscalAddressScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const FiscalAddressScreen({
    super.key,
    this.onBack,
    this.onUpdateFiscal,
    this.onAddOther,
    this.onEditOther,
    this.otherBlockedMessage,
    this.onOtherBlockedRetry,
  });

  /// Vuelve a Perfil.
  final VoidCallback? onBack;

  /// Abre Actualizar RIF con el domicilio marcado. Lo decide el router.
  final VoidCallback? onUpdateFiscal;

  /// Abre el formulario para agregar otra direccion.
  final VoidCallback? onAddOther;

  /// Abre el formulario para editar la otra direccion con ese `id`.
  final ValueChanged<int>? onEditOther;

  /// Por que no se pueden cambiar las otras direcciones, o `null` si se
  /// puede. Con la sesion de una empresa piden `MANAGE_COMPANY_DATA`: sin el
  /// permiso se ven, pero sin botones.
  final String? otherBlockedMessage;

  /// Reintentar junto a [otherBlockedMessage], cuando no se pudieron leer
  /// los permisos.
  final VoidCallback? onOtherBlockedRetry;

  /// Texto bajo el titulo de la hoja de eliminar.
  static const removeSheetMessage =
      'Solo afecta la dirección adicional seleccionada.';

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    OtherAddress address,
  ) async {
    final proceed = await showAppBottomSheet<bool>(
      context,
      title: '¿Deseas eliminar esta dirección?',
      footer: Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.error(
              key: const Key('other_address_remove_confirm'),
              label: 'Eliminar',
              icon: LucideIcons.trash2,
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.ghost(
              label: 'Cancelar',
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      ),
      child: const Text(removeSheetMessage, style: AppTypography.paragraph),
    );
    if (!(proceed ?? false) || !context.mounted) return;

    final reply = await ref
        .read(otherAddressesProvider.notifier)
        .remove(address.id);
    if (!context.mounted) return;
    switch (reply) {
      case OtherAddressDone():
        showAppToast(context, 'Dirección eliminada');
      // Ya no estaba: la lista se recarga y el resultado es el mismo.
      case OtherAddressRejected(
        reason: OtherAddressRejection.notFound,
        :final message,
      ):
        showAppToast(context, message, tone: AppToastTone.info);
      case OtherAddressRejected(:final message):
        showAppToast(context, message, tone: AppToastTone.error);
      case OtherAddressFailed(:final failure):
        showAppToast(
          context,
          'No se pudo eliminar la dirección',
          text: failure.message,
          tone: AppToastTone.error,
        );
    }
  }

  Future<void> _confirmUpdate(
    BuildContext context, {
    bool registering = false,
  }) async {
    final proceed = await showAppBottomSheet<bool>(
      context,
      title: registering
          ? 'Registrar domicilio fiscal'
          : 'Actualizar domicilio fiscal',
      footer: Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.primary(
              key: const Key('fiscal_address_continue'),
              label: 'Continuar',
              showArrow: true,
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.secondary(
              label: 'Cancelar',
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIconBadge(
            icon: LucideIcons.triangleAlert,
            background: AppColors.warningSurface,
            foreground: AppColors.warningIcon,
            size: 48,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            registering
                ? 'Registrar tu domicilio fiscal actualiza el RIF y renueva '
                      'tu certificado electrónico.'
                : 'Cambiar tu domicilio fiscal actualiza el RIF y renueva '
                      'tu certificado electrónico.',
            style: AppTypography.paragraph,
          ),
        ],
      ),
    );
    if (proceed ?? false) onUpdateFiscal?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(profileProvider).value?.fullName;
    final address = ref.watch(fiscalAddressProvider);
    final others = ref.watch(otherAddressesProvider);

    return InternalScaffold(
      title: 'Domicilios',
      subtitle: name,
      onBack: onBack,
      children: [
        TabSection(
          title: 'Domicilio fiscal',
          child: switch (address) {
            AsyncLoading() => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: SeniatLoader(width: 72)),
            ),
            AsyncError(:final error) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EmptyStateView(
                  icon: LucideIcons.cloudOff,
                  iconColor: AppColors.error,
                  title: 'No pudimos cargar el domicilio',
                  message: failureOf(error).message,
                ),
                AppButton.primary(
                  key: const Key('fiscal_address_retry_button'),
                  label: 'Reintentar',
                  onPressed: () => ref.invalidate(fiscalAddressProvider),
                ),
              ],
            ),
            AsyncData(value: null) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const EmptyStateView(
                  icon: LucideIcons.mapPinOff,
                  iconColor: AppColors.textSecondary,
                  title: 'Domicilio no registrado',
                  message:
                      'Tu cuenta todavía no tiene un domicilio fiscal. '
                      'Regístralo para mantener tu RIF al día.',
                ),
                AppButton.primary(
                  key: const Key('fiscal_address_register_button'),
                  label: 'Registrar domicilio fiscal',
                  onPressed: () =>
                      unawaited(_confirmUpdate(context, registering: true)),
                ),
              ],
            ),
            AsyncData(:final value?) => _FiscalCard(
              address: value,
              onUpdate: () => unawaited(_confirmUpdate(context)),
            ),
          },
        ),
        TabSection(
          title: 'Otras direcciones',
          child: _OtherAddresses(
            others: others,
            blockedMessage: otherBlockedMessage,
            onBlockedRetry: onOtherBlockedRetry,
            onRetry: () => ref.invalidate(otherAddressesProvider),
            onAdd: onAddOther,
            onEdit: onEditOther,
            onRemove: (address) =>
                unawaited(_confirmRemove(context, ref, address)),
          ),
        ),
      ],
    );
  }
}

/// La seccion «Otras direcciones»: la lista, o su carga, su error o su
/// vacio, y al pie «Agregar dirección» o por que no se puede.
class _OtherAddresses extends StatelessWidget {
  const _OtherAddresses({
    required this.others,
    required this.blockedMessage,
    required this.onBlockedRetry,
    required this.onRetry,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  final AsyncValue<List<OtherAddress>> others;
  final String? blockedMessage;
  final VoidCallback? onBlockedRetry;
  final VoidCallback onRetry;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onEdit;
  final ValueChanged<OtherAddress> onRemove;

  @override
  Widget build(BuildContext context) {
    final blocked = blockedMessage;
    // Al recargar tras guardar se sigue viendo la lista anterior; un error
    // de esa recarga si se muestra (Riverpod 3 conserva el valor viejo).
    final list = others.hasError ? null : others.value;

    // Sin la lista no se ofrece agregar: no se sabria si se repite.
    if (others.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar tus direcciones',
            message: failureOf(others.error!).message,
          ),
          // Secundario: el primario de la pantalla es el del domicilio.
          AppButton.secondary(
            key: const Key('other_addresses_retry'),
            label: 'Reintentar',
            icon: LucideIcons.refreshCw,
            onPressed: onRetry,
          ),
        ],
      );
    }
    if (list == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: SeniatLoader(width: 72)),
      );
    }

    final Widget body;
    if (list.isEmpty) {
      body = const AppCard(
        child: EmptyStateView(
          key: Key('other_addresses_empty'),
          icon: LucideIcons.mapPin,
          iconColor: AppColors.textSecondary,
          title: 'No tienes otras direcciones registradas',
          message: 'Las direcciones no sustituyen tu domicilio fiscal.',
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, address) in list.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm),
            _OtherAddressCard(
              address: address,
              // La tarjeta decide si los muestra: no los tiene la de un
              // tipo que la app no administra.
              onEdit: blocked == null && onEdit != null
                  ? () => onEdit!(address.id)
                  : null,
              onRemove: blocked == null ? () => onRemove(address) : null,
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        const SizedBox(height: AppSpacing.md),
        if (blocked != null) ...[
          InfoBanner.info(
            key: const Key('other_addresses_blocked'),
            message: blocked,
          ),
          if (onBlockedRetry case final retry?) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              key: const Key('other_addresses_blocked_retry'),
              label: 'Reintentar',
              icon: LucideIcons.refreshCw,
              onPressed: retry,
            ),
          ],
        ] else
          AppButton.secondary(
            key: const Key('other_address_add'),
            label: 'Agregar dirección',
            icon: LucideIcons.plus,
            onPressed: onAdd,
          ),
      ],
    );
  }
}

/// Una de las otras direcciones: su tipo, la ubicacion en una linea, la
/// referencia y, si se administra, «Editar» y «Eliminar».
class _OtherAddressCard extends StatelessWidget {
  const _OtherAddressCard({
    required this.address,
    required this.onEdit,
    required this.onRemove,
  });

  final OtherAddress address;
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final reference = address.address.reference.trim();
    return AppCard(
      key: Key('other_address_${address.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(address.label, style: AppTypography.cardTitle),
          const SizedBox(height: AppSpacing.xxs),
          Text(address.address.oneLine, style: AppTypography.dataLabel),
          if (reference.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Referencia: $reference',
              style: AppTypography.cardDescription,
            ),
          ],
          if (!address.isManaged) ...[
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Esta dirección no se puede modificar desde la app.',
              style: AppTypography.cardDescription,
            ),
          ] else if (onEdit != null || onRemove != null) ...[
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1, color: AppColors.neutral100),
            const SizedBox(height: AppSpacing.sm),
            // De a dos por fila, y uno bajo el otro si no caben (letra
            // grande en un telefono chico).
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (onEdit != null)
                  AppButton.secondary(
                    key: Key('other_address_edit_${address.id}'),
                    label: 'Editar',
                    icon: LucideIcons.pencil,
                    size: AppButtonSize.sm,
                    expanded: false,
                    onPressed: onEdit,
                  ),
                if (onRemove != null)
                  AppButton.destructiveGhost(
                    key: Key('other_address_remove_${address.id}'),
                    label: 'Eliminar',
                    icon: LucideIcons.trash2,
                    size: AppButtonSize.sm,
                    expanded: false,
                    onPressed: onRemove,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FiscalCard extends StatelessWidget {
  const _FiscalCard({required this.address, required this.onUpdate});

  final FiscalAddress address;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: LucideIcons.mapPin),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  address.oneLine,
                  key: const Key('fiscal_address_summary'),
                  style: AppTypography.optionTitle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Flexible(
                child: StatusTag(label: 'Principal', dot: false),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.primary(
            key: const Key('fiscal_address_edit_button'),
            label: 'Actualizar domicilio fiscal',
            size: AppButtonSize.md,
            onPressed: onUpdate,
          ),
          const SizedBox(height: AppSpacing.md),
          const InfoBanner.info(
            message:
                'Cambiar tu domicilio fiscal actualiza el RIF y aparece en el '
                'comprobante.',
          ),
        ],
      ),
    );
  }
}
