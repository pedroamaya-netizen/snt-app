import 'package:flutter/material.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_logic.dart';

/// Pantalla completa para quien abre una pantalla de facturacion que su rol
/// no incluye (un enlace, una notificacion): la explica y vuelve.
class InvoicingPermissionDeniedView extends StatelessWidget {
  /// Crea la pantalla.
  const InvoicingPermissionDeniedView({
    required this.permission,
    this.onBack,
    super.key,
  });

  /// El permiso que falta.
  final InvoicingPermission permission;

  /// Volver. Sin callback no hay flecha.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    body: Column(
      children: [
        DetailHeader.compact(
          eyebrow: 'Facturación',
          title: 'Sin permiso',
          onBack: onBack,
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: EmptyStateView(
                key: const Key('invoicing_permission_denied'),
                icon: LucideIcons.lock,
                iconColor: AppColors.textSecondary,
                title: 'No tienes permiso para esta pantalla',
                message: missingPermissionMessage(permission),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// El inicio de la facturacion de quien todavia no tiene acceso activo
/// («modo limitado» de la web): solo explica y, tras un rechazo, deja volver
/// a pedirlo.
class InvoicingLimitedAccessView extends StatefulWidget {
  /// Crea la vista.
  const InvoicingLimitedAccessView({
    required this.access,
    required this.onRequestAgain,
    required this.onReload,
    super.key,
  });

  /// El acceso, que no esta activo.
  final InvoicingAccess access;

  /// Vuelve a pedir acceso; devuelve el fallo si no se pudo.
  final Future<Failure?> Function() onRequestAgain;

  /// Vuelve a leer el acceso.
  final VoidCallback onReload;

  @override
  State<InvoicingLimitedAccessView> createState() =>
      _InvoicingLimitedAccessViewState();
}

class _InvoicingLimitedAccessViewState
    extends State<InvoicingLimitedAccessView> {
  bool _busy = false;
  String? _error;

  Future<void> _requestAgain() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.onRequestAgain();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = failure?.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final access = widget.access;
    final rejected = access.status == InvoicingAccessStatus.rejected;
    final who = access.representativeName ?? 'el representante legal';
    final company = access.companyName ?? access.taxId;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      children: [
        const Text('Tu acceso está en espera', style: AppTypography.taskTitle),
        const SizedBox(height: AppSpacing.xxs),
        Text('$company · ${access.taxId}', style: AppTypography.tabSubtitle),
        const SizedBox(height: AppSpacing.lg),
        InfoBanner.warning(
          key: const Key('invoicing_limited_banner'),
          title: 'Todavía no puedes facturar por esta empresa',
          message: rejected
              ? '$who rechazó tu solicitud. Puedes volver a pedirle acceso; '
                    'mientras tanto, solo puedes ver el inicio y tus '
                    'notificaciones.'
              : 'Mientras $who no apruebe tu acceso, solo puedes ver el '
                    'inicio y tus notificaciones.',
        ),
        if (_error case final error?) ...[
          const SizedBox(height: AppSpacing.xs),
          InfoBanner.error(
            key: const Key('invoicing_limited_error'),
            message: error,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (rejected)
          AppButton.primary(
            key: const Key('invoicing_request_again'),
            label: 'Volver a pedir acceso',
            icon: LucideIcons.send,
            isLoading: _busy,
            onPressed: _busy ? null : _requestAgain,
          )
        else
          AppButton.secondary(
            key: const Key('invoicing_limited_reload'),
            label: 'Ya me aprobaron: revisar',
            icon: LucideIcons.refreshCw,
            onPressed: widget.onReload,
          ),
      ],
    );
  }
}
