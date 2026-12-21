import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/capture_frame.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/core/widgets/verified_seal.dart';
import 'package:seniat/features/recovery/domain/cedula_reader.dart';

/// Paso 1 de "Recuperar mis datos" (`PasoFotoCedula`): escanear la cedula o
/// escribir el numero.
///
/// Lee los cuadros de la camara en memoria: el diseno promete que la imagen no
/// se guarda, asi que nunca se toma una foto. Con varios cuadros que coinciden
/// el numero queda confirmado (ver [StableCedulaReading]) y pasa a la vista
/// del numero, ya escrito: la persona comprueba que el OCR lo leyo bien.
///
/// El captcha va en la vista del numero porque por ahi se pasa siempre, se
/// escanee o no: es lo que evita tantear cedulas antes de llegar al SAIME.
/// Desde el acceso de una empresa ya identificada no se pide
/// ([requiresCaptcha]): lo reemplaza la sesion de la empresa. En «Soy nuevo»,
/// la reactivacion y «Recuperar mis datos» aparece solo cuando el backend lo
/// pide (captcha por riesgo, 2026-11-23 y 2026-11-24).
class CedulaScanScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CedulaScanScreen({
    required this.process,
    required this.onContinue,
    super.key,
    this.onBack,
    this.timeout = defaultTimeout,
    this.requiresCaptcha = true,
  });

  /// Cuanto se ve "Cédula capturada" antes de mostrar el numero leido.
  static const capturedFor = Duration(milliseconds: 1800);

  /// Cuanto se espera una lectura antes de ofrecer escribir el numero.
  static const defaultTimeout = Duration(seconds: 25);

  /// Punto del proceso.
  final ProcessStep process;

  /// Abre la recuperacion con la letra, los digitos y el codigo del captcha en
  /// mayusculas. Devuelve `null` si avanzo o el mensaje para mostrar.
  final Future<String?> Function(
    String letter,
    String number,
    String captchaCode,
  )
  onContinue;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Cuanto se espera una lectura.
  final Duration timeout;

  /// Si la vista del numero pide el captcha. Sin el, [onContinue] recibe un
  /// codigo vacio y su error se muestra como aviso sobre el boton.
  ///
  /// Puede encenderse con la pantalla abierta (el backend lo pidio en el
  /// ultimo intento): el campo aparece y se lleva el foco, y el error de ese
  /// intento sigue en el aviso.
  final bool requiresCaptcha;

  @override
  ConsumerState<CedulaScanScreen> createState() => _CedulaScanScreenState();
}

class _CedulaScanScreenState extends ConsumerState<CedulaScanScreen> {
  static const _simulatedLetter = 'V';
  static const _simulatedNumber = '12345678';

  final _number = TextEditingController();
  final _captcha = TextEditingController();

  /// Foco del captcha, para llevarlo ahi cuando aparece.
  final _captchaFocus = FocusNode();
  StableCedulaReading _stable = StableCedulaReading();
  String _letter = 'V';
  bool _manual = false;

  /// `true` si el numero de la vista manual lo leyo la camara.
  bool _readByCamera = false;
  bool _scanning = false;
  bool _captured = false;
  bool _recognizing = false;
  bool _submitting = false;
  String? _error;
  String? _captchaError;

  /// `true` si [_captchaError] llego de un intento sin captcha en pantalla:
  /// se queda en el aviso aunque el campo aparezca despues.
  bool _errorAboveButton = false;
  CameraFacade? _camera;
  Timer? _timeout;
  Timer? _advance;

  @override
  void initState() {
    super.initState();
    _number.addListener(_refresh);
    _captcha.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void didUpdateWidget(CedulaScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requiresCaptcha && !oldWidget.requiresCaptcha) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _captchaFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _advance?.cancel();
    _number.dispose();
    _captcha.dispose();
    _captchaFocus.dispose();
    unawaited(_closeCamera());
    super.dispose();
  }

  Future<void> _closeCamera() async {
    final camera = _camera;
    _camera = null;
    if (camera == null) return;
    await camera.stopFrames();
    await camera.dispose();
  }

  Future<void> _scan() async {
    _stable = StableCedulaReading();
    setState(() {
      _scanning = true;
      _error = null;
    });

    // Sin camara en el simulador: lee una cedula de demo, como el atajo de la
    // prueba de vida. Nunca en release ni fuera de dev. `kDebugMode` va
    // primero y es constante, asi el compilador saca la rama del binario de
    // release (hallazgo SENIAT-MOV-001 del pentest de 2026-11).
    if (kDebugMode &&
        ref.read(emulatorCedulaScanShortcutEnabledProvider) &&
        await ref.read(runtimeEnvironmentServiceProvider).isEmulator()) {
      _timeout = Timer(
        const Duration(milliseconds: 1500),
        () => _finish(_simulatedLetter, _simulatedNumber),
      );
      return;
    }

    final permission = await ref
        .read(permissionServiceProvider)
        .requestCamera();
    if (!mounted) return;
    if (permission != PermissionOutcome.granted) {
      _stop(
        'Sin permiso de cámara no podemos leer tu cédula. Escribe el número.',
      );
      return;
    }

    final camera = ref.read(cameraFacadeFactoryProvider)();
    try {
      await camera.initialize(CameraLens.back, forFrames: true);
      if (!mounted) {
        await camera.dispose();
        return;
      }
      _camera = camera;
      setState(() {});
      await camera.startFrames(_onFrame);
      _timeout = Timer(
        widget.timeout,
        () => _stop(
          'No pudimos leer tu cédula. Intenta de nuevo o escribe el número.',
        ),
      );
    } on CameraFailureException {
      await camera.dispose();
      _stop('No pudimos abrir la cámara. Escribe el número de tu cédula.');
    }
  }

  void _onFrame(CameraFrame frame) {
    if (_recognizing || _captured) return;
    _recognizing = true;
    unawaited(_read(frame));
  }

  Future<void> _read(CameraFrame frame) async {
    try {
      final text = await ref
          .read(textRecognitionServiceProvider)
          .recognize(frame);
      final reading = _stable.feed(text);
      if (reading != null && mounted && !_captured) {
        _finish(reading.letter!, reading.digits!);
      }
    } on PlatformException {
      // Un cuadro que falla no detiene la lectura: sigue con el siguiente.
    } finally {
      _recognizing = false;
    }
  }

  void _stop(String message) {
    _timeout?.cancel();
    unawaited(_closeCamera());
    if (!mounted) return;
    setState(() {
      _scanning = false;
      _error = message;
    });
  }

  void _finish(String letter, String number) {
    _timeout?.cancel();
    unawaited(_closeCamera());
    if (!mounted) return;
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _scanning = false;
      _captured = true;
    });
    _advance = Timer(CedulaScanScreen.capturedFor, () {
      _number.text = number;
      setState(() {
        _letter = letter;
        _captured = false;
        _readByCamera = true;
        _manual = true;
      });
    });
  }

  void _toManual({required bool manual}) => setState(() {
    _manual = manual;
    _readByCamera = false;
    _error = null;
    _captchaError = null;
  });

  bool get _canContinue =>
      !_submitting &&
      _number.text.length >= 6 &&
      (!widget.requiresCaptcha || _captcha.text.trim().length == 6);

  Future<void> _continue() async {
    if (!_canContinue) return;
    setState(() {
      _submitting = true;
      _captchaError = null;
    });
    // Antes del `await`: la respuesta puede encender el captcha.
    final withCaptcha = widget.requiresCaptcha;
    final error = await widget.onContinue(
      _letter,
      _number.text,
      _captcha.text.trim().toUpperCase(),
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _captchaError = error;
      _errorAboveButton = !withCaptcha;
      // Cada intento gasta el desafio: el codigo escrito ya no sirve.
      _captcha.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_manual) return _manualView();
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Escanea tu cédula',
      subtitle: 'Encuadra la cédula para validar la información al instante.',
      children: [
        _Viewfinder(
          scanning: _scanning,
          captured: _captured,
          preview: _camera?.buildPreview(),
        ),
        if (_captured)
          const VerifiedText(
            key: Key('cedula_captured'),
            title: 'Cédula capturada',
            message: 'Leímos tus datos. La imagen no se guarda.',
          )
        else ...[
          if (_error case final error?)
            InfoBanner.error(
              key: const Key('cedula_scan_error'),
              message: error,
            ),
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusTag(
                label: 'Sin reflejos',
                tone: StatusTone.neutral,
                dot: false,
              ),
              StatusTag(
                label: 'Fondo liso',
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
          AppButton.primary(
            key: const Key('cedula_scan_button'),
            label: 'Escanear mi cédula',
            icon: LucideIcons.camera,
            isLoading: _scanning,
            onPressed: _scanning ? null : _scan,
          ),
          AppButton.secondary(
            key: const Key('cedula_manual_button'),
            label: 'Escribir el número',
            icon: LucideIcons.keyboard,
            onPressed: _scanning ? null : () => _toManual(manual: true),
          ),
        ],
      ],
    );
  }

  Widget _manualView() => ProcessScaffold.at(
    widget.process,
    onBack: () => _toManual(manual: false),
    title: 'Escribe tu número de cédula',
    subtitle: _readByCamera
        ? 'Revisa que sea el mismo de tu cédula de identidad.'
        : 'Tal como aparece en tu cédula de identidad.',
    children: [
      DocumentNumberField(
        key: const Key('cedula_number_field'),
        label: 'Número de cédula',
        type: _letter,
        onTypeChanged: (letter) => setState(() => _letter = letter),
        controller: _number,
        types: const ['V', 'E'],
        maxLength: 8,
        enabled: !_submitting,
        helperText: 'Solo números, sin puntos ni guiones.',
        textInputAction: TextInputAction.next,
      ),
      if (widget.requiresCaptcha)
        CaptchaField(
          controller: _captcha,
          focusNode: _captchaFocus,
          enabled: !_submitting,
          errorText: _errorAboveButton ? null : _captchaError,
          onChanged: (_) => setState(() => _captchaError = null),
          onSubmitted: (_) => _continue(),
        ),
      if (_captchaError case final error?
          when !widget.requiresCaptcha || _errorAboveButton)
        InfoBanner.error(key: const Key('cedula_open_error'), message: error),
      AppButton.primary(
        key: const Key('cedula_manual_continue'),
        label: 'Continuar',
        showArrow: true,
        isLoading: _submitting,
        onPressed: _canContinue ? _continue : null,
      ),
      Center(
        child: AppTextLink(
          key: const Key('cedula_back_to_scan'),
          label: 'Prefiero escanear mi cédula',
          onPressed: () => _toManual(manual: false),
        ),
      ),
    ],
  );
}

/// Marco de captura: mientras lee toma la proporcion de la cedula, para que
/// quepa entera en la vista de la camara.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder({
    required this.scanning,
    required this.captured,
    required this.preview,
  });

  /// Proporcion de una cedula (ID-1).
  static const _cardRatio = 1.586;

  static const _idleHeight = 176.0;

  final bool scanning;
  final bool captured;
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    final preview = this.preview;
    return LayoutBuilder(
      builder: (context, constraints) => CaptureFrame(
        key: const Key('cedula_viewfinder'),
        stage: captured
            ? CaptureStage.done
            : scanning
            ? CaptureStage.reviewing
            : CaptureStage.ready,
        height: scanning ? constraints.maxWidth / _cardRatio : _idleHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (scanning && preview != null)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(width: 360, height: 640, child: preview),
              ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                if (preview == null)
                  const AppIcon(
                    LucideIcons.scanLine,
                    size: 56,
                    color: AppColors.brand700,
                  ),
                Text(
                  scanning ? 'Leyendo tus datos…' : 'Encuadra la cédula aquí',
                  style: AppTypography.credentialLabel.copyWith(
                    color: preview == null
                        ? AppColors.brand700
                        : AppColors.textOnDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
