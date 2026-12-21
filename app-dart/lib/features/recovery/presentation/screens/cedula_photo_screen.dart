import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/dashed_border.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/core/widgets/verified_seal.dart';
import 'package:seniat/features/recovery/domain/cedula_photo.dart';
import 'package:seniat/features/recovery/domain/cedula_reader.dart';

/// «Sube una foto de tu cédula» (`FotoCedula` del diseno 14/12): el camino
/// de «Activa tu cuenta» cuando el SAIME no responde.
///
/// La camara arranca sola. La foto se toma cuando el OCR confirma, en varios
/// cuadros seguidos (ver [StableCedulaReading]), la cedula que la persona
/// escribio: esa es la «mejor toma» del diseno, y evita subir la cedula de
/// otra persona por descuido. Si lee otra, avisa y sigue buscando. Tambien
/// se puede subir una foto de la galeria, JPG o PNG hasta 5 MB
/// ([CedulaPhoto.check]); esa no pasa por el OCR y la revisa el SENIAT.
///
/// Todavia no tiene ruta: espera el endpoint de la foto (Plane
/// APLICACION-84). Ver `docs/features/saime-down.md`.
class CedulaPhotoScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CedulaPhotoScreen({
    required this.process,
    required this.expectedLetter,
    required this.expectedNumber,
    required this.onContinue,
    super.key,
    this.onBack,
    this.timeout = defaultTimeout,
  });

  /// Cuanto se busca la cedula antes de apagar la camara.
  static const defaultTimeout = Duration(seconds: 30);

  /// Punto del proceso.
  final ProcessStep process;

  /// Letra de la cedula que la persona escribio: `V` o `E`.
  final String expectedLetter;

  /// Digitos de la cedula que la persona escribio.
  final String expectedNumber;

  /// Envia la foto. Devuelve `null` si avanzo o el mensaje para mostrar.
  final Future<String?> Function(CedulaPhoto photo) onContinue;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Cuanto se busca la cedula antes de apagar la camara.
  final Duration timeout;

  @override
  ConsumerState<CedulaPhotoScreen> createState() => _CedulaPhotoScreenState();
}

class _CedulaPhotoScreenState extends ConsumerState<CedulaPhotoScreen> {
  StableCedulaReading _stable = StableCedulaReading();
  CameraFacade? _camera;
  Timer? _timeout;
  CedulaPhoto? _photo;

  /// La camara ve una cedula y espera que la lectura se repita.
  bool _steady = false;

  /// La camara se apago sin foto (permiso, falla o tiempo): se ofrece
  /// intentar de nuevo.
  bool _stopped = false;
  bool _recognizing = false;
  bool _capturing = false;
  bool _picking = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_startCamera());
    });
  }

  @override
  void dispose() {
    _timeout?.cancel();
    unawaited(_closeCamera());
    super.dispose();
  }

  Future<void> _closeCamera() async {
    _timeout?.cancel();
    final camera = _camera;
    _camera = null;
    if (camera == null) return;
    await camera.stopFrames();
    await camera.dispose();
  }

  Future<void> _startCamera() async {
    _stable = StableCedulaReading();
    setState(() {
      _stopped = false;
      _steady = false;
    });

    final permission = await ref
        .read(permissionServiceProvider)
        .requestCamera();
    if (!mounted) return;
    if (permission != PermissionOutcome.granted) {
      _stop(
        'Sin permiso de cámara no podemos tomar la foto. '
        'Súbela desde la galería.',
      );
      return;
    }

    final camera = ref.read(cameraFacadeFactoryProvider)();
    try {
      await camera.initialize(CameraLens.back, forFrames: true);
      if (!mounted || _photo != null || _picking) {
        await camera.dispose();
        return;
      }
      _camera = camera;
      setState(() {});
      await camera.startFrames(_onFrame);
      _timeout = Timer(
        widget.timeout,
        () => _stop(
          'No logramos tomar la foto. Intenta de nuevo o súbela desde la '
          'galería.',
        ),
      );
    } on CameraFailureException {
      await camera.dispose();
      _stop('No pudimos abrir la cámara. Sube la foto desde la galería.');
    }
  }

  void _stop(String message) {
    unawaited(_closeCamera());
    if (!mounted) return;
    setState(() {
      _stopped = true;
      _steady = false;
      _error = message;
    });
  }

  void _onFrame(CameraFrame frame) {
    if (_recognizing || _capturing) return;
    _recognizing = true;
    unawaited(_read(frame));
  }

  Future<void> _read(CameraFrame frame) async {
    try {
      final text = await ref
          .read(textRecognitionServiceProvider)
          .recognize(frame);
      if (!mounted || _capturing) return;
      final steady = _stable.reader.validate(text).isValid;
      if (steady != _steady) setState(() => _steady = steady);
      final reading = _stable.feed(text);
      if (reading == null) return;
      if (_isExpected(reading)) {
        await _capture();
      } else {
        // Otra cedula en el recuadro: se avisa y se sigue buscando la suya.
        _stable = StableCedulaReading();
        setState(
          () => _error =
              'La cédula del recuadro no es la que escribiste. '
              'Usa la tuya.',
        );
      }
    } on PlatformException {
      // Un cuadro que falla no detiene la busqueda: sigue con el siguiente.
    } finally {
      _recognizing = false;
    }
  }

  bool _isExpected(CedulaReading reading) =>
      reading.letter == widget.expectedLetter &&
      _withoutLeadingZeros(reading.digits ?? '') ==
          _withoutLeadingZeros(widget.expectedNumber);

  static String _withoutLeadingZeros(String digits) =>
      digits.replaceFirst(RegExp('^0+'), '');

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null) return;
    _capturing = true;
    _timeout?.cancel();
    try {
      await camera.stopFrames();
      final bytes = await camera.takePicture();
      await _closeCamera();
      if (!mounted) return;
      _accept(bytes, fromCamera: true);
    } on CameraFailureException {
      _stop('No pudimos tomar la foto. Intenta de nuevo.');
    } finally {
      _capturing = false;
    }
  }

  /// Valida [bytes] y, si sirven, los deja como la foto.
  void _accept(Uint8List bytes, {required bool fromCamera}) {
    switch (CedulaPhoto.check(bytes)) {
      case AcceptedCedulaPhoto(:final photo):
        if (fromCamera) unawaited(HapticFeedback.mediumImpact());
        setState(() {
          _photo = photo;
          _stopped = false;
          _steady = false;
          _error = null;
        });
      case RejectedCedulaPhoto(:final problem):
        setState(() => _error = _problemMessage(problem));
        if (_photo == null && _camera == null && !_stopped) {
          unawaited(_startCamera());
        }
    }
  }

  static String _problemMessage(CedulaPhotoProblem problem) =>
      switch (problem) {
        CedulaPhotoProblem.empty || CedulaPhotoProblem.unsupportedFormat =>
          'Usa una foto en formato JPG o PNG.',
        CedulaPhotoProblem.tooLarge =>
          'La foto pesa más de 5 MB. Elige una más liviana.',
      };

  /// La foto tiene la cabecera de un JPG o un PNG pero no se puede abrir
  /// (archivo danado o cortado): no se envia.
  void _rejectUnreadable() {
    if (!mounted || _photo == null) return;
    setState(() {
      _photo = null;
      _error = 'No pudimos abrir esa foto. Elige otra o tómala con la cámara.';
      _stopped = true;
    });
  }

  void _retake() {
    setState(() {
      _photo = null;
      _error = null;
    });
    unawaited(_startCamera());
  }

  Future<void> _pickFromGallery() async {
    setState(() => _picking = true);
    await _closeCamera();
    final picked = await ref.read(imagePickerServiceProvider).pickImage();
    if (!mounted) return;
    setState(() => _picking = false);
    if (picked != null) {
      _accept(picked.bytes, fromCamera: false);
    } else if (_photo == null && !_stopped) {
      // Cerro el selector sin elegir: la camara vuelve a buscar.
      unawaited(_startCamera());
    }
  }

  Future<void> _continue() async {
    final photo = _photo;
    if (photo == null || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onContinue(photo);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    final busy = _submitting || _picking;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Sube una foto de tu cédula',
      subtitle:
          'Coloca el frente de tu cédula dentro del recuadro para activar '
          'tu cuenta.',
      footer: AppButton.primary(
        key: const Key('cedula_photo_continue'),
        label: 'Continuar',
        showArrow: true,
        isLoading: _submitting,
        onPressed: photo == null || busy ? null : _continue,
      ),
      children: [
        _Viewport(
          photo: photo,
          steady: _steady,
          preview: _camera?.buildPreview(),
          onUnreadable: _rejectUnreadable,
        ),
        if (photo != null)
          const VerifiedText(
            key: Key('cedula_photo_received'),
            title: 'Foto recibida',
            message: 'Revisa que se lean tus datos y continúa.',
          )
        else
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusTag(
                label: 'Solo el frente',
                tone: StatusTone.neutral,
                dot: false,
              ),
              StatusTag(
                label: 'Sin reflejos',
                tone: StatusTone.neutral,
                dot: false,
              ),
              StatusTag(
                label: 'Buena luz',
                tone: StatusTone.neutral,
                dot: false,
              ),
            ],
          ),
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('cedula_photo_error'),
            message: error,
          ),
        if (photo != null || _stopped)
          AppButton.secondary(
            key: const Key('cedula_photo_retake'),
            label: photo != null ? 'Tomar otra foto' : 'Intentar de nuevo',
            icon: LucideIcons.camera,
            onPressed: busy ? null : _retake,
          ),
        AppButton.secondary(
          key: const Key('cedula_photo_gallery'),
          label: 'Subir desde la galería',
          icon: LucideIcons.imageUp,
          onPressed: busy ? null : _pickFromGallery,
        ),
        Text(
          'JPG o PNG, hasta 5 MB.',
          textAlign: TextAlign.center,
          style: AppTypography.cardDescription.copyWith(
            color: AppColors.neutral500,
          ),
        ),
      ],
    );
  }
}

/// Vista oscura de la camara con el recuadro de la cedula, o la foto ya
/// tomada con el sello encima.
class _Viewport extends StatelessWidget {
  const _Viewport({
    required this.photo,
    required this.steady,
    required this.preview,
    required this.onUnreadable,
  });

  static const _height = 220.0;

  /// Proporcion de una cedula (ID-1, 85,6 x 54 mm).
  static const double _cardRatio = 85.6 / 54;

  /// Ancho del recuadro respecto de la vista.
  static const _frameWidth = 0.72;

  static const _sealSize = 80.0;

  final CedulaPhoto? photo;
  final bool steady;
  final Widget? preview;

  /// La foto no se pudo decodificar.
  final VoidCallback onUnreadable;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    final preview = this.preview;
    return Container(
      key: const Key('cedula_photo_viewport'),
      height: _height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.neutral900,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photo != null) ...[
            Image.memory(
              photo.bytes,
              key: const Key('cedula_photo_image'),
              fit: BoxFit.contain,
              semanticLabel: 'Foto de tu cédula',
              errorBuilder: (context, error, stackTrace) {
                // Fuera del build: el aviso cambia el estado de la pantalla.
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onUnreadable(),
                );
                return const SizedBox.shrink();
              },
            ),
            const ColoredBox(
              color: AppColors.scrim,
              child: Center(child: VerifiedSeal(size: _sealSize)),
            ),
          ] else ...[
            if (preview != null)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(width: 360, height: 640, child: preview),
              ),
            Align(
              alignment: const Alignment(0, -0.2),
              child: FractionallySizedBox(
                widthFactor: _frameWidth,
                child: AspectRatio(
                  aspectRatio: _cardRatio,
                  child: _CardFrame(steady: steady),
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              bottom: AppSpacing.sm,
              child: Center(
                child: _StatusPill(
                  steady
                      ? 'Quédate quieto, buscando la mejor toma…'
                      : 'Ubica tu cédula en el recuadro',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Recuadro de la cedula: punteado mientras busca, continuo cuando la ve.
class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.steady});

  final bool steady;

  @override
  Widget build(BuildContext context) {
    if (!steady) {
      return const CustomPaint(
        key: Key('cedula_photo_frame'),
        painter: DashedBorderPainter(
          color: AppColors.textOnDarkMuted,
          radius: AppRadius.md,
          strokeWidth: 2,
        ),
      );
    }
    return DecoratedBox(
      key: const Key('cedula_photo_frame'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.textOnDarkMuted, width: 2),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      key: const Key('cedula_photo_status'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: AppColors.scrim,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTypography.credentialLabel.copyWith(
          color: AppColors.textOnDark,
        ),
      ),
    ),
  );
}
