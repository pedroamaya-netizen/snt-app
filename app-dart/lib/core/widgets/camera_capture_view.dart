import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Forma del encuadre que se dibuja sobre la vista previa.
enum CameraFrameShape {
  /// Circulo. Rostro: prueba de vida y fotografia facial.
  circle,

  /// Rectangulo apaisado. Documentos.
  card,
}

/// Pantalla de captura con vista previa en vivo y encuadre.
///
/// Es dueña del ciclo de vida de la camara: la inicializa al montarse y la
/// libera al desmontarse. Eso esta aca y no en cada pantalla porque una camara
/// que queda abierta consume bateria y bloquea a las demas apps, y es
/// exactamente el tipo de `dispose` que se olvida cuando hay que repetirlo en
/// tres lugares.
///
/// Con [autoCapture] la foto se toma sola apenas la camara esta lista y se
/// muestra [processingLabel]: es lo que necesita la prueba de vida, donde el
/// usuario no aprieta nada. Sin el, se muestra el boton de captura.
class CameraCaptureView extends StatefulWidget {
  /// Crea la vista.
  const CameraCaptureView({
    required this.facade,
    required this.lens,
    required this.shape,
    required this.onCaptured,
    super.key,
    this.onBack,
    this.onFailure,
    this.captureLabel = 'Capturar',
    this.caption,
    this.hint,
    this.autoCapture = false,
    this.processingLabel,
    this.extraActions = const [],
  });

  /// Camara a usar. La crea la pantalla, normalmente desde el provider.
  final CameraFacade facade;

  /// Camara frontal o trasera.
  final CameraLens lens;

  /// Forma del encuadre.
  final CameraFrameShape shape;

  /// Se llama con los bytes de la foto tomada.
  final ValueChanged<Uint8List> onCaptured;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Se llama si la camara no pudo arrancar.
  final ValueChanged<CameraFailure>? onFailure;

  /// Texto del boton de captura.
  final String captureLabel;

  /// Linea principal debajo del encuadre.
  final String? caption;

  /// Linea secundaria, mas apagada.
  final String? hint;

  /// Dispara la captura sola apenas la camara esta lista.
  final bool autoCapture;

  /// Texto mientras se procesa, con [autoCapture].
  final String? processingLabel;

  /// Acciones extra debajo del texto. Las usan los botones de simulacion.
  final List<Widget> extraActions;

  @override
  State<CameraCaptureView> createState() => _CameraCaptureViewState();
}

class _CameraCaptureViewState extends State<CameraCaptureView> {
  bool _isReady = false;
  bool _isBusy = false;
  CameraFailure? _failure;

  @override
  void initState() {
    super.initState();
    // unawaited y no await: initState no puede ser asincronico. El estado
    // intermedio ya esta cubierto por _isReady, que arranca en false.
    unawaited(_start());
  }

  @override
  void dispose() {
    // Sin await: dispose() no puede ser asincronico, y esperar aca no aportaria
    // nada porque el widget ya se esta yendo.
    unawaited(widget.facade.dispose());
    super.dispose();
  }

  Future<void> _start() async {
    try {
      await widget.facade.initialize(widget.lens);
      if (!mounted) return;
      setState(() => _isReady = true);
      if (widget.autoCapture) await _capture();
    } on CameraFailureException catch (e) {
      if (!mounted) return;
      setState(() => _failure = e.failure);
      widget.onFailure?.call(e.failure);
    }
  }

  Future<void> _capture() async {
    if (_isBusy || !widget.facade.isReady) return;
    setState(() => _isBusy = true);
    try {
      final bytes = await widget.facade.takePicture();
      if (!mounted) return;
      widget.onCaptured(bytes);
    } on CameraFailureException catch (e) {
      if (!mounted) return;
      setState(() => _failure = e.failure);
      widget.onFailure?.call(e.failure);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ColoredBox(
      color: AppColors.overlayDark,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: IconButton(
                  onPressed: widget.onBack,
                  icon: const AppIcon(LucideIcons.chevronLeft),
                  color: AppColors.textOnDark,
                  tooltip: 'Volver',
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: _failure != null
                    ? _FailureMessage(failure: _failure!)
                    : _Frame(
                        shape: widget.shape,
                        isReady: _isReady,
                        preview: _isReady
                            ? widget.facade.buildPreview()
                            : const SizedBox.shrink(),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                children: [
                  if (_caption != null)
                    Text(
                      _caption!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                  if (widget.hint != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      widget.hint!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textOnDarkMuted,
                      ),
                    ),
                  ],
                  if (!widget.autoCapture && _failure == null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    AppButton.onDark(
                      label: widget.captureLabel,
                      icon: LucideIcons.camera,
                      isLoading: _isBusy,
                      onPressed: _isReady ? _capture : null,
                    ),
                  ],
                  if (widget.extraActions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: widget.extraActions,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Con autoCapture, el texto de proceso reemplaza al caption mientras corre.
  String? get _caption {
    if (widget.autoCapture && _failure == null) {
      return widget.processingLabel ?? widget.caption;
    }
    return widget.caption;
  }
}

/// Encuadre sobre la vista previa.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.shape,
    required this.isReady,
    required this.preview,
  });

  final CameraFrameShape shape;
  final bool isReady;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final borderRadius = shape == CameraFrameShape.circle
        ? BorderRadius.circular(AppRadius.pill)
        : BorderRadius.circular(AppRadius.xl);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * 0.78;
        final height = shape == CameraFrameShape.circle ? width : width * 0.63;

        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: AppColors.yellow, width: 2),
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: isReady
                ? SizedBox.expand(
                    // CameraPreview conserva la relacion de aspecto del
                    // sensor cuando recibe una sola dimension finita.
                    // FittedBox luego la escala y recorta para llenar el
                    // encuadre sin deformarla.
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(width: width, child: preview),
                    ),
                  )
                : const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.textOnDarkMuted,
                    ),
                  ),
          ),
        );
      },
    );
  }
}

/// Mensaje cuando la camara no pudo arrancar.
class _FailureMessage extends StatelessWidget {
  const _FailureMessage({required this.failure});

  final CameraFailure failure;

  @override
  Widget build(BuildContext context) {
    final message = switch (failure) {
      CameraFailure.permissionDenied =>
        'No tenemos permiso para usar la cámara. Puedes habilitarlo desde '
            'los Ajustes del dispositivo.',
      CameraFailure.noCamera =>
        'Este dispositivo no tiene una cámara disponible.',
      CameraFailure.unknown => 'No pudimos abrir la cámara. Intenta de nuevo.',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(
            LucideIcons.cameraOff,
            color: AppColors.textOnDarkMuted,
            size: 44,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textOnDarkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
