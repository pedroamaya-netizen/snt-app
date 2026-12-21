import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/face_detection_service.dart';
import 'package:seniat/features/invoicing/liveness_simulated/domain/liveness_challenges.dart';

/// Lo que deja la captura: las fotos de cada reto y sus resultados.
class LivenessCapture {
  /// Crea la captura.
  LivenessCapture({required this.frames, required this.challenges});

  /// JPEG del cuadro en que se supero cada reto. Solo en memoria; quien la
  /// envia la vacia con [discard].
  final List<Uint8List> frames;

  /// Resultado de cada reto, en orden.
  final List<ChallengeResult> challenges;

  /// Suelta las fotos: despues de enviarlas no se quedan en la app.
  void discard() => frames.clear();
}

/// Captura de la fe de vida SIMULADA: camara frontal y tres retos (mirar de
/// frente, parpadear, girar la cabeza) que detecta ML Kit en el telefono.
///
/// Imita la pantalla que presenta el SDK de Apacuana; se borra con el resto
/// de `liveness_simulated/`. No navega: termina con [onFinished] o
/// [onCancel].
class SimulatedLivenessScreen extends StatefulWidget {
  /// Crea la pantalla.
  const SimulatedLivenessScreen({
    required this.camera,
    required this.detector,
    required this.onFinished,
    required this.onCancel,
    super.key,
    this.timeLimit = const Duration(seconds: 40),
    this.clock = DateTime.now,
  });

  /// Camara a usar; la libera esta pantalla.
  final CameraFacade camera;

  /// Detector de rostros.
  final FaceDetectionService detector;

  /// Termino la captura, con los retos superados o no.
  final ValueChanged<LivenessCapture> onFinished;

  /// La persona cerro la captura.
  final VoidCallback onCancel;

  /// Tiempo para completar los retos; despues se envia como no superado.
  final Duration timeLimit;

  /// Reloj, inyectable en las pruebas.
  final DateTime Function() clock;

  @override
  State<SimulatedLivenessScreen> createState() =>
      _SimulatedLivenessScreenState();
}

class _SimulatedLivenessScreenState extends State<SimulatedLivenessScreen> {
  final _tracker = ChallengeTracker();
  final _frames = <Uint8List>[];
  LivenessHint _hint = LivenessHint.lookAhead;
  CameraFailure? _failure;
  bool _ready = false;
  bool _busy = false;
  bool _done = false;
  Timer? _timeout;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _timeout?.cancel();
    unawaited(widget.camera.dispose());
    super.dispose();
  }

  Future<void> _start() async {
    try {
      await widget.camera.initialize(CameraLens.front, forFrames: true);
      if (!mounted) return;
      setState(() => _ready = true);
      _timeout = Timer(widget.timeLimit, _expire);
      await widget.camera.startFrames((f) => unawaited(_onFrame(f)));
    } on CameraFailureException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    }
  }

  Future<void> _onFrame(CameraFrame frame) async {
    // Un cuadro a la vez: los que llegan mientras se procesa se descartan.
    if (_busy || _done) return;
    _busy = true;
    try {
      final step = _tracker.observe(
        await widget.detector.detect(frame),
        widget.clock(),
      );
      if (step.completed != null) {
        _frames.add(await widget.detector.jpeg(frame));
      }
      if (!mounted) return;
      setState(() => _hint = step.hint);
      if (_tracker.finished) await _finish();
    } on Exception {
      // Un cuadro que falla no corta la captura: llega otro enseguida.
    } finally {
      _busy = false;
    }
  }

  void _expire() {
    if (_done) return;
    _tracker.expire(widget.clock());
    unawaited(_finish());
  }

  Future<void> _finish() async {
    if (_done) return;
    _done = true;
    _timeout?.cancel();
    await widget.camera.stopFrames();
    widget.onFinished(
      LivenessCapture(frames: _frames, challenges: _tracker.results),
    );
  }

  String get _hintText => switch (_hint) {
    LivenessHint.noFace => 'Coloca tu rostro dentro del círculo',
    LivenessHint.manyFaces => 'Solo debe aparecer una persona',
    LivenessHint.tooFar => 'Acércate un poco más',
    LivenessHint.lookAhead => 'Mira de frente a la cámara',
    LivenessHint.holdStill => 'Quédate quieto un momento',
    LivenessHint.blink => 'Ahora parpadea',
    LivenessHint.turn => 'Gira la cabeza hacia un lado',
    LivenessHint.done => 'Listo, estamos verificando…',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passed = {for (final r in _tracker.results) r.challenge};
    return Scaffold(
      backgroundColor: AppColors.overlayDark,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: IconButton(
                  key: const Key('simulated_liveness_cancel'),
                  onPressed: _done ? null : widget.onCancel,
                  icon: const AppIcon(LucideIcons.x),
                  color: AppColors.textOnDark,
                  tooltip: 'Cancelar',
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: _failure != null
                    ? Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          _failure == CameraFailure.permissionDenied
                              ? 'No tenemos permiso para usar la cámara. '
                                    'Habilítalo desde los Ajustes.'
                              : 'No pudimos abrir la cámara.',
                          key: const Key('simulated_liveness_camera_error'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textOnDarkMuted,
                          ),
                        ),
                      )
                    : _FaceFrame(
                        preview: _ready ? widget.camera.buildPreview() : null,
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                spacing: AppSpacing.md,
                children: [
                  if (_failure == null)
                    Text(
                      _hintText,
                      key: const Key('simulated_liveness_hint'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final c in LivenessChallenge.values)
                        StatusTag(
                          key: Key('simulated_liveness_${c.name}'),
                          label: switch (c) {
                            LivenessChallenge.front => 'De frente',
                            LivenessChallenge.blink => 'Parpadeo',
                            LivenessChallenge.turn => 'Giro',
                          },
                          tone: passed.contains(c)
                              ? StatusTone.success
                              : StatusTone.neutral,
                          dot: passed.contains(c),
                        ),
                    ],
                  ),
                  Text(
                    'Simulación local de la verificación de identidad de '
                    'Apacuana',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textOnDarkMuted,
                    ),
                  ),
                  if (_failure != null)
                    AppButton.onDark(
                      label: 'Volver',
                      onPressed: widget.onCancel,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circulo con la vista previa.
class _FaceFrame extends StatelessWidget {
  const _FaceFrame({required this.preview});

  final Widget? preview;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = constraints.biggest.shortestSide * 0.85;
      return Container(
        width: side,
        height: side,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.yellow, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: preview == null
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.textOnDarkMuted,
                  ),
                )
              : SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(width: side, child: preview),
                  ),
                ),
        ),
      );
    },
  );
}
