import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/qr_scanner_service.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/header_round_button.dart';
import 'package:seniat/features/invoicing/domain/certificate_qr.dart';
import 'package:seniat/features/invoicing/domain/dispatch_qr.dart';
import 'package:seniat/features/invoicing/domain/invoice_qr.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';
import 'package:seniat/features/invoicing/domain/proforma_qr.dart';

/// Escanear un codigo: el lector de QR de la app.
///
/// Lee con la camara trasera dos codigos: los que muestra el portal
/// (`seniat://app/certificado?...` para pedir el certificado y
/// `seniat://app/factura?proforma=...` para firmar una proforma), cuya ruta
/// entrega a [onCode], y el
/// «Mi codigo para facturas» de un cliente (`SENIAT:RIF:<rif>`), cuyo RIF
/// entrega a [onClient]. Con [clientOnly] solo vale el del cliente: el QR del
/// certificado se rechaza como cualquier otro. No navega: quien lo usa decide
/// que hacer con lo leido.
///
/// Procesa un cuadro a la vez (los que llegan mientras se lee otro se
/// descartan) y entrega el primer codigo valido una sola vez. Libera la camara
/// al salir y al irse la app a segundo plano.
class QrReaderScreen extends StatefulWidget {
  /// Crea la pantalla.
  const QrReaderScreen({
    required this.cameraFactory,
    required this.scanner,
    required this.onClient,
    super.key,
    this.onCode,
    this.clientOnly = false,
    this.onTypeRif,
    this.onBack,
  }) : assert(
         clientOnly || onCode != null,
         'Sin clientOnly el lector necesita onCode para el QR del portal.',
       );

  /// Fabrica de la camara; la pantalla es dueña de la que crea y la libera.
  final CameraFacade Function() cameraFactory;

  /// Lector de codigos QR.
  final QrScannerService scanner;

  /// Se leyo el QR del portal: la ubicacion de la app a la que lleva. Solo
  /// se usa sin [clientOnly].
  final ValueChanged<Uri>? onCode;

  /// Se leyo el codigo de un cliente: su RIF, sin guiones y en mayusculas.
  final ValueChanged<String> onClient;

  /// Solo acepta el codigo del cliente (el paso 1 de la factura): el QR del
  /// certificado se rechaza.
  final bool clientOnly;

  /// «Escribir el RIF»: lleva a teclear el RIF en vez de escanear. Sin
  /// callback, no se dibuja el boton.
  final VoidCallback? onTypeRif;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  @override
  State<QrReaderScreen> createState() => _QrReaderScreenState();
}

class _QrReaderScreenState extends State<QrReaderScreen>
    with WidgetsBindingObserver {
  CameraFacade? _camera;
  CameraFailure? _failure;
  bool _ready = false;
  bool _unavailable = false;
  bool _rejected = false;
  bool _busy = false;
  bool _done = false;
  String? _lastRejected;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_release());
    super.dispose();
  }

  /// Segundo plano: se suelta la camara. Al volver se abre otra. `inactive`
  /// no cuenta: tambien es lo que pasa mientras sale el dialogo del permiso.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        if (_camera == null) return;
        unawaited(_release());
        setState(() => _ready = false);
      case AppLifecycleState.resumed:
        if (_camera != null || _done || _failure != null || _unavailable) {
          return;
        }
        unawaited(_start());
      case AppLifecycleState.inactive:
        break;
    }
  }

  Future<void> _release() async {
    final camera = _camera;
    _camera = null;
    if (camera == null) return;
    await camera.stopFrames();
    await camera.dispose();
  }

  Future<void> _start() async {
    final camera = widget.cameraFactory();
    _camera = camera;
    try {
      await camera.initialize(CameraLens.back, forFrames: true);
      // Se fue la pantalla o la app paso a segundo plano mientras abria.
      if (!mounted || _camera != camera) {
        await camera.dispose();
        return;
      }
      setState(() => _ready = true);
      await camera.startFrames((f) => unawaited(_onFrame(f)));
    } on CameraFailureException catch (e) {
      _camera = null;
      await camera.dispose();
      if (mounted) setState(() => _failure = e.failure);
    }
  }

  void _retry() {
    setState(() {
      _failure = null;
      _ready = false;
    });
    unawaited(_start());
  }

  Future<void> _onFrame(CameraFrame frame) async {
    // Un cuadro a la vez: los que llegan mientras se lee otro se descartan.
    if (_busy || _done) return;
    _busy = true;
    try {
      final codes = await widget.scanner.scan(frame);
      if (!mounted || _done) return;
      for (final raw in codes) {
        final target = widget.clientOnly
            ? null
            : certificateQrTarget(raw) ??
                  proformaQrTarget(raw) ??
                  noteQrTarget(raw) ??
                  dispatchQrTarget(raw);
        if (target != null) {
          await _accept(() => widget.onCode?.call(target));
          return;
        }
        final rif = rifFromInvoiceQr(raw);
        if (rif != null) {
          await _accept(() => widget.onClient(rif));
          return;
        }
      }
      final foreign = codes.where((c) => c.isNotEmpty).firstOrNull;
      // El mismo codigo ajeno cuadro tras cuadro no vuelve a avisar.
      if (foreign != null && foreign != _lastRejected) {
        _lastRejected = foreign;
        setState(() => _rejected = true);
      }
    } on MissingPluginException {
      // El canal nativo no esta registrado (una plataforma sin lector):
      // no hay nada que reintentar.
      if (!mounted) return;
      await _camera?.stopFrames();
      setState(() => _unavailable = true);
    } on Exception {
      // Un cuadro que falla no corta la lectura: llega otro enseguida.
    } finally {
      _busy = false;
    }
  }

  Future<void> _accept(VoidCallback deliver) async {
    // Antes de cualquier await: los cuadros que lleguen ya no cuentan.
    _done = true;
    await _camera?.stopFrames();
    unawaited(HapticFeedback.mediumImpact());
    if (mounted) deliver();
  }

  @override
  Widget build(BuildContext context) {
    if (_unavailable) {
      return _ErrorView(
        icon: LucideIcons.scanLine,
        title: 'Lector no disponible',
        message:
            'El lector de códigos todavía no está disponible en este '
            'teléfono.',
        onBack: widget.onBack,
        onTypeRif: widget.onTypeRif,
      );
    }
    if (_failure != null) {
      final (title, message) = switch (_failure!) {
        CameraFailure.permissionDenied => (
          'Sin permiso para la cámara',
          'Puedes habilitarlo desde los Ajustes del teléfono.',
        ),
        CameraFailure.noCamera => (
          'Sin cámara',
          'Este teléfono no tiene una cámara disponible.',
        ),
        CameraFailure.unknown => (
          'No pudimos abrir la cámara',
          'Intenta de nuevo.',
        ),
      };
      return _ErrorView(
        icon: LucideIcons.cameraOff,
        title: title,
        message: message,
        onBack: widget.onBack,
        onTypeRif: widget.onTypeRif,
        onRetry: _retry,
      );
    }

    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.overlayDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_ready && _camera != null)
            _FullPreview(preview: _camera!.buildPreview()),
          const _Viewfinder(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: [
                      if (widget.onBack != null)
                        HeaderRoundButton.back(onPressed: widget.onBack!),
                      Expanded(
                        child: Text(
                          'Escanear código',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppColors.textOnDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    spacing: AppSpacing.sm,
                    children: [
                      if (_rejected)
                        Container(
                          key: const Key('qr_reader_rejected'),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.errorSurface,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.errorBorder),
                          ),
                          child: Text(
                            invoiceQrRejection,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.errorText,
                            ),
                          ),
                        ),
                      Text(
                        'Apunta la cámara al código',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.textOnDark,
                        ),
                      ),
                      Text(
                        widget.clientOnly
                            ? 'Lo abre en su app, en «Mi código para '
                                  'facturas».'
                            : 'El que te muestra el portal web o tu cliente.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textOnDark,
                        ),
                      ),
                      if (widget.onTypeRif != null)
                        AppButton.onDarkSecondary(
                          key: const Key('qr_reader_type_rif'),
                          label: 'Escribir el RIF',
                          icon: LucideIcons.keyboard,
                          onPressed: widget.onTypeRif,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vista previa a pantalla completa, recortada sin deformarla.
class _FullPreview extends StatelessWidget {
  const _FullPreview({required this.preview});

  final Widget preview;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(width: constraints.maxWidth, child: preview),
      ),
    ),
  );
}

/// Velo oscuro con un cuadrado claro al centro: donde va el codigo.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder();

  @override
  Widget build(BuildContext context) =>
      const IgnorePointer(child: CustomPaint(painter: _ViewfinderPainter()));
}

class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.7;
    final hole = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: side,
        height: side,
      ),
      const Radius.circular(AppRadius.xl),
    );
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(hole),
        Paint()..color = AppColors.overlayDark.withValues(alpha: 0.6),
      )
      ..drawRRect(
        hole,
        Paint()
          ..color = AppColors.yellow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_ViewfinderPainter oldDelegate) => false;
}

/// La camara o el lector no estan disponibles.
class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.icon,
    required this.title,
    required this.message,
    required this.onBack,
    this.onTypeRif,
    this.onRetry,
  });

  final AppIconData icon;
  final String title;
  final String message;
  final VoidCallback? onBack;
  final VoidCallback? onTypeRif;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        child: Column(
          children: [
            const Spacer(),
            EmptyStateView(
              icon: icon,
              title: title,
              message: message,
              iconColor: AppColors.textSecondary,
            ),
            const Spacer(),
            Column(
              spacing: AppSpacing.sm,
              children: [
                if (onRetry != null)
                  AppButton.primary(label: 'Reintentar', onPressed: onRetry),
                if (onTypeRif != null)
                  AppButton.secondary(
                    key: const Key('qr_reader_type_rif'),
                    label: 'Escribir el RIF',
                    icon: LucideIcons.keyboard,
                    onPressed: onTypeRif,
                  ),
                if (onBack != null)
                  AppButton.secondary(label: 'Volver', onPressed: onBack),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
