import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/skeleton.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_logo.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/presentation/invoice_logo_notifier.dart';
import 'package:seniat/features/invoicing/presentation/logo_lightness_probe.dart';

/// «Personalización de la factura» (11/12): el logo que sale en todos los
/// documentos de la cuenta (facturas, notas y proformas), debajo del logo
/// del SENIAT. Se carga una vez; no se pide al facturar.
///
/// Muestra la vista previa y deja elegir una imagen de la galeria o de los
/// archivos, reemplazarla o quitarla (con confirmacion). La revision del
/// archivo y la subida las hace `InvoiceLogoNotifier`.
///
/// La vista previa pone el logo sobre blanco (como sale en la factura) y
/// sobre fondo oscuro, sin alterarlo. Si el logo es muy claro
/// ([isLogoTooLight]) avisa, al elegirlo y al abrir la pantalla con uno ya
/// guardado, pero no impide subirlo.
///
/// No navega: [onBack] vuelve.
class InvoiceCustomizationScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const InvoiceCustomizationScreen({
    super.key,
    this.onBack,
    this.lightnessProbe = probeLogoLightness,
  });

  /// Volver. Sin callback no hay flecha.
  final VoidCallback? onBack;

  /// Revisa si un logo es muy claro. Los tests la reemplazan para no
  /// decodificar imagenes.
  final LogoLightnessProbe lightnessProbe;

  @override
  ConsumerState<InvoiceCustomizationScreen> createState() =>
      _InvoiceCustomizationScreenState();
}

class _InvoiceCustomizationScreenState
    extends ConsumerState<InvoiceCustomizationScreen> {
  bool _busy = false;
  String? _error;

  /// Los bytes del ultimo logo revisado: una revision que termina tarde,
  /// sobre otro logo, no pisa el aviso del actual.
  Uint8List? _checked;

  /// Si el logo revisado es muy claro.
  bool _tooLight = false;

  InvoiceLogoNotifier get _notifier => ref.read(invoiceLogoProvider.notifier);

  @override
  void initState() {
    super.initState();
    // El logo guardado se revisa al llegar (al abrir la pantalla o tras
    // subir uno nuevo).
    ref.listenManual(invoiceLogoProvider, (_, next) {
      if (next case AsyncData(:final value)) unawaited(_check(value?.bytes));
    }, fireImmediately: true);
  }

  /// Revisa si [bytes] es un logo muy claro; sin logo no hay aviso.
  Future<void> _check(Uint8List? bytes) async {
    _checked = bytes;
    if (bytes == null) {
      if (_tooLight && mounted) setState(() => _tooLight = false);
      return;
    }
    final tooLight = await widget.lightnessProbe(bytes);
    if (!mounted || !identical(_checked, bytes)) return;
    if (tooLight != _tooLight) setState(() => _tooLight = tooLight);
  }

  Future<void> _pick({required bool replacing}) async {
    if (_busy) return;
    setState(() => _error = null);
    final picked = await ref.read(imagePickerServiceProvider).pickImage();
    if (picked == null || !mounted) return;
    // El aviso sale apenas se elige, mientras se sube: no la bloquea.
    if (logoFileProblem(picked.bytes) == null) {
      unawaited(_check(picked.bytes));
    }
    setState(() => _busy = true);
    final result = await _notifier.upload(picked.bytes);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result case Error(:final failure)) _error = failure.message;
    });
    if (result is Error<InvoiceLogo>) {
      // No se guardo: el aviso vuelve a ser el del logo que sigue.
      unawaited(_check(ref.read(invoiceLogoProvider).value?.bytes));
    }
    if (result is Success<InvoiceLogo>) {
      showAppToast(context, replacing ? 'Logo reemplazado' : 'Logo guardado');
    }
  }

  Future<void> _confirmRemove() async {
    if (_busy) return;
    setState(() => _error = null);
    final removed = await showAppBottomSheet<bool>(
      context,
      title: '¿Quitar tu logo?',
      child: _ConfirmRemove(onConfirm: _notifier.remove),
    );
    if ((removed ?? false) && mounted) showAppToast(context, 'Logo quitado');
  }

  @override
  Widget build(BuildContext context) {
    final logo = ref.watch(invoiceLogoProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: 'Personalización',
            onBack: widget.onBack,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                key: const Key('customization_list'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xl,
                ),
                children: [
                  const Text(
                    'Personalización de la factura',
                    style: AppTypography.taskTitle,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  const Text(
                    'Tu logo sale en todas tus facturas, notas y proformas, '
                    'debajo del logo del SENIAT.',
                    style: AppTypography.tabSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ...switch (logo) {
                    AsyncData(:final value) => _content(value),
                    AsyncError(:final error) => [
                      InfoBanner.error(
                        key: const Key('customization_load_error'),
                        message: failureOf(error).message,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton.secondary(
                        key: const Key('customization_retry'),
                        label: 'Reintentar',
                        onPressed: _notifier.reload,
                      ),
                    ],
                    _ => const [
                      Skeleton(
                        label: 'Cargando tu logo',
                        child: SizedBox(height: 160),
                      ),
                    ],
                  },
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(InvoiceLogo? logo) => [
    _Preview(logo: logo),
    if (_tooLight && logo != null) ...[
      const SizedBox(height: AppSpacing.sm),
      const InfoBanner.warning(
        key: Key('customization_too_light'),
        message: logoTooLightMessage,
      ),
    ],
    const SizedBox(height: AppSpacing.sm),
    const Text(
      'PNG, JPG o WebP, hasta 2 MB y 4096 × 4096 píxeles. Se usa el logo '
      'actual al ver o descargar cualquier documento, también los ya '
      'emitidos.',
      key: Key('customization_rules'),
      style: AppTypography.cardDescription,
    ),
    if (_error case final error?) ...[
      const SizedBox(height: AppSpacing.sm),
      InfoBanner.error(key: const Key('customization_error'), message: error),
    ],
    const SizedBox(height: AppSpacing.lg),
    AppButton.primary(
      key: const Key('customization_pick'),
      label: logo == null ? 'Elegir imagen' : 'Reemplazar el logo',
      icon: LucideIcons.upload,
      isLoading: _busy,
      onPressed: _busy ? null : () => unawaited(_pick(replacing: logo != null)),
    ),
    if (logo != null) ...[
      const SizedBox(height: AppSpacing.sm),
      AppButton.destructiveGhost(
        key: const Key('customization_remove'),
        label: 'Quitar el logo',
        icon: LucideIcons.trash2,
        onPressed: _busy ? null : () => unawaited(_confirmRemove()),
      ),
    ],
  ];
}

/// La vista previa: el logo como saldra, o el aviso de que no hay.
class _Preview extends StatelessWidget {
  const _Preview({required this.logo});

  final InvoiceLogo? logo;

  @override
  Widget build(BuildContext context) {
    final current = logo;
    if (current == null) {
      return const AppCard(
        key: Key('customization_empty'),
        showBorder: true,
        showShadow: false,
        padding: EdgeInsets.zero,
        child: EmptyStateView(
          icon: LucideIcons.palette,
          iconColor: AppColors.textSecondary,
          title: 'Aún no tienes logo',
          message: 'Tus documentos salen solo con el logo del SENIAT.',
        ),
      );
    }
    final backdrops = [
      _Backdrop(
        key: const Key('customization_preview_light'),
        label: 'Así sale en tu factura',
        background: AppColors.surfaceWhite,
        labelColor: AppColors.textSecondary,
        bordered: true,
        child: _LogoImage(bytes: current.bytes),
      ),
      _Backdrop(
        key: const Key('customization_preview_dark'),
        label: 'Sobre fondo oscuro',
        background: AppColors.brand900,
        labelColor: AppColors.textOnDarkMuted,
        child: _LogoImage(bytes: current.bytes, onDark: true),
      ),
    ];
    return AppCard(
      key: const Key('customization_preview'),
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          const Text('Vista previa', style: AppTypography.dataLabel),
          // Lado a lado si caben; en un telefono angosto (o con letra
          // grande), uno debajo del otro.
          LayoutBuilder(
            builder: (context, constraints) =>
                constraints.maxWidth >= _sideBySideMinWidth
                ? IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: [
                        for (final backdrop in backdrops)
                          Expanded(child: backdrop),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.sm,
                    children: backdrops,
                  ),
          ),
        ],
      ),
    );
  }

  /// Ancho desde el que los dos fondos van lado a lado.
  static const _sideBySideMinWidth = 320.0;
}

/// El logo sobre un fondo, con su rotulo. El logo no se altera.
class _Backdrop extends StatelessWidget {
  const _Backdrop({
    required this.label,
    required this.background,
    required this.labelColor,
    required this.child,
    this.bordered = false,
    super.key,
  });

  final String label;
  final Color background;
  final Color labelColor;
  final Widget child;

  /// Borde para que el blanco se distinga de la tarjeta.
  final bool bordered;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: bordered ? Border.all(color: AppColors.border) : null,
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Text(
            label,
            style: AppTypography.cardDescription.copyWith(color: labelColor),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 96),
            child: child,
          ),
        ],
      ),
    ),
  );
}

/// El logo; si el telefono no lo sabe dibujar (un WebP dañado), lo dice.
class _LogoImage extends StatelessWidget {
  const _LogoImage({required this.bytes, this.onDark = false});

  final Uint8List bytes;

  /// La copia sobre fondo oscuro: otra clave, y el error en texto claro.
  final bool onDark;

  @override
  Widget build(BuildContext context) => Image.memory(
    bytes,
    key: Key(onDark ? 'customization_image_dark' : 'customization_image'),
    fit: BoxFit.contain,
    alignment: Alignment.centerLeft,
    semanticLabel: onDark ? 'Tu logo sobre fondo oscuro' : 'Tu logo',
    errorBuilder: (context, error, stack) => Text(
      'No pudimos mostrar este logo. Si no sale en tus documentos, '
      'reemplázalo por otra imagen.',
      key: Key(
        onDark ? 'customization_image_error_dark' : 'customization_image_error',
      ),
      style: onDark
          ? AppTypography.cardDescription.copyWith(
              color: AppColors.textOnDarkMuted,
            )
          : AppTypography.cardDescription,
    ),
  );
}

/// La confirmacion de «Quitar el logo». [onConfirm] lo quita; si falla, el
/// error queda en la hoja.
class _ConfirmRemove extends StatefulWidget {
  const _ConfirmRemove({required this.onConfirm});

  final Future<Result<void>> Function() onConfirm;

  @override
  State<_ConfirmRemove> createState() => _ConfirmRemoveState();
}

class _ConfirmRemoveState extends State<_ConfirmRemove> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onConfirm();
    if (!mounted) return;
    switch (result) {
      case Success():
        Navigator.of(context).pop(true);
      case Error(:final failure):
        setState(() {
          _busy = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      const Text(
        'Tus documentos volverán a salir solo con el logo del SENIAT, también '
        'los ya emitidos. Puedes cargarlo de nuevo cuando quieras.',
        style: AppTypography.cardDescription,
      ),
      if (_error case final error?)
        InfoBanner.error(
          key: const Key('customization_remove_error'),
          message: error,
        ),
      AppButton.error(
        key: const Key('customization_remove_confirm'),
        label: 'Quitar el logo',
        isLoading: _busy,
        onPressed: () => unawaited(_confirm()),
      ),
      AppButton.ghost(
        key: const Key('customization_remove_cancel'),
        label: 'Cancelar',
        expanded: true,
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
  );
}
