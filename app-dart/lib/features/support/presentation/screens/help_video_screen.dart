import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:video_player/video_player.dart';

/// Dice si [assetPath] esta empaquetado en la app.
typedef AssetAvailability = Future<bool> Function(String assetPath);

/// Lee el `AssetManifest`: un archivo que no esta no llega a la plataforma.
Future<bool> bundledAsset(String assetPath) async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest.listAssets().contains(assetPath);
  } on Object {
    return false;
  }
}

/// Reproductor de un video de ayuda: el `VideoAyudaPantalla` del diseno del
/// 21/11.
///
/// Reproduce el video en silencio, entero y sin recortes, desde
/// `HelpVideo.url` (solo `https`) o, si no tiene, desde el archivo de la app
/// (`HelpVideo.assetPath`). **Los videos todavia no llegaron**: sin ninguno
/// de los dos, o si no se puede leer o tarda mas de 4 s, simula el video
/// como el prototipo, con «Paso N de M» y el paso en pantalla, repartidos
/// parejo en la duracion. Arranca solo; tocarlo pausa y al final ofrece «Ver
/// de nuevo». Debajo, play o pausa, la barra y «m:ss / m:ss».
class HelpVideoScreen extends StatefulWidget {
  /// Crea la pantalla.
  const HelpVideoScreen({
    required this.video,
    super.key,
    this.onBack,
    this.availability = bundledAsset,
  });

  /// El video.
  final HelpVideo video;

  /// Vuelve a donde estaba.
  final VoidCallback? onBack;

  /// Si el archivo del video esta. Los tests la sustituyen.
  final AssetAvailability availability;

  @override
  State<HelpVideoScreen> createState() => _HelpVideoScreenState();
}

/// Sin URL ni archivo, o si no carga, el reproductor no simula: dice que el
/// video no esta disponible (decision de Ezequiel, 2026-11-23).
enum _Mode { probing, video, unavailable, simulated }

class _HelpVideoScreenState extends State<HelpVideoScreen> {
  static const _probeLimit = Duration(seconds: 4);

  _Mode _mode = _Mode.probing;
  VideoPlayerController? _controller;
  Timer? _ticker;
  Duration _position = Duration.zero;
  bool _playing = true;

  Duration get _duration {
    final real = _controller?.value.duration;
    return _mode == _Mode.video && real != null && real > Duration.zero
        ? real
        : widget.video.duration;
  }

  bool get _ended =>
      !_playing && _position >= _duration - const Duration(milliseconds: 50);

  @override
  void initState() {
    super.initState();
    unawaited(_probe());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller?.removeListener(_onVideo);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  Future<void> _probe() async {
    final controller = await _source();
    if (controller == null) {
      _simulateOrUnavailable();
      return;
    }
    try {
      await controller.initialize().timeout(_probeLimit);
      await controller.setVolume(0);
      if (!mounted) {
        unawaited(controller.dispose());
        return;
      }
      controller.addListener(_onVideo);
      setState(() {
        _controller = controller;
        _mode = _Mode.video;
      });
      await controller.play();
    } on Object {
      unawaited(controller.dispose());
      _simulateOrUnavailable();
    }
  }

  // DEMO (rama demo-web, NO SUBIR): sin video, la demo local lo simula con
  // los pasos, como el prototipo.
  void _simulateOrUnavailable() {
    if (!AppConfig.useFakeAuth) {
      _unavailable();
      return;
    }
    if (!mounted) return;
    setState(() {
      _mode = _Mode.simulated;
      _playing = true;
    });
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_playing || !mounted) return;
      final total = widget.video.duration;
      final next = _position + const Duration(milliseconds: 100);
      setState(() {
        if (next >= total) {
          _position = total;
          _playing = false;
        } else {
          _position = next;
        }
      });
    });
  }

  int get _stepIndex {
    final steps = widget.video.steps.length;
    final total = widget.video.duration.inMilliseconds;
    if (steps == 0 || total == 0) return 0;
    return (_position.inMilliseconds * steps ~/ total).clamp(0, steps - 1);
  }

  /// De donde sale el video: la URL, el archivo o ninguno.
  Future<VideoPlayerController?> _source() async {
    final url = widget.video.url;
    if (url != null && url.isScheme('https') && url.host.isNotEmpty) {
      return VideoPlayerController.networkUrl(url);
    }
    final path = widget.video.assetPath;
    if (await widget.availability(path)) {
      return VideoPlayerController.asset(path);
    }
    return null;
  }

  void _unavailable() {
    if (!mounted) return;
    setState(() => _mode = _Mode.unavailable);
  }

  void _onVideo() {
    final value = _controller!.value;
    setState(() {
      _position = value.position;
      _playing = value.isPlaying;
    });
  }

  void _toggle() {
    if (_mode == _Mode.simulated) {
      setState(() {
        if (_ended) {
          _position = Duration.zero;
          _playing = true;
        } else {
          _playing = !_playing;
        }
      });
      return;
    }
    final controller = _controller;
    if (_mode == _Mode.video && controller != null) {
      if (_ended) {
        unawaited(
          controller.seekTo(Duration.zero).then((_) => controller.play()),
        );
      } else if (_playing) {
        unawaited(controller.pause());
      } else {
        unawaited(controller.play());
      }
      return;
    }
  }

  String get _actionLabel => _ended
      ? 'Ver de nuevo'
      : _playing
      ? 'Pausar'
      : 'Reproducir';

  @override
  Widget build(BuildContext context) {
    final height = math.max(460, MediaQuery.sizeOf(context).height * 0.62);
    return InternalScaffold(
      eyebrow: 'Video de ayuda',
      title: widget.video.title,
      onBack: widget.onBack,
      children: [
        SizedBox(
          height: height.toDouble(),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(AppRadius.sheet),
              border: Border.all(color: AppColors.neutral100),
              boxShadow: AppColors.softShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Column(
                children: [
                  Expanded(child: _stage()),
                  const SizedBox(height: AppSpacing.xs),
                  if (_mode != _Mode.unavailable) _controls(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stage() {
    final controller = _controller;
    return Semantics(
      button: true,
      label: _actionLabel,
      child: GestureDetector(
        key: const Key('help_video_stage'),
        behavior: HitTestBehavior.opaque,
        onTap: _toggle,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ColoredBox(
            color: AppColors.videoStage,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_mode == _Mode.video && controller != null)
                  FittedBox(
                    child: SizedBox(
                      width: controller.value.size.width,
                      height: controller.value.size.height,
                      child: VideoPlayer(controller),
                    ),
                  ),
                if (_mode == _Mode.simulated) _simulatedScene(),
                if (_mode == _Mode.unavailable)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'Este video todavía no está disponible.',
                        key: const Key('help_video_unavailable'),
                        textAlign: TextAlign.center,
                        style: AppTypography.optionTitle.copyWith(
                          color: AppColors.surfaceWhite,
                        ),
                      ),
                    ),
                  ),
                if (_mode != _Mode.probing &&
                    _mode != _Mode.unavailable &&
                    (!_playing || _ended))
                  ColoredBox(
                    color: AppColors.videoPausedVeil,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 64,
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceWhite,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: AppIcon(
                                _ended
                                    ? LucideIcons.rotateCcw
                                    : LucideIcons.play,
                                size: 26,
                                color: AppColors.brand900,
                              ),
                            ),
                          ),
                        ),
                        if (_ended) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Ver de nuevo',
                            key: const Key('help_video_replay'),
                            style: AppTypography.optionTitle.copyWith(
                              color: AppColors.surfaceWhite,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _simulatedScene() {
    final video = widget.video;
    final step = video.steps[_stepIndex];
    final spans = <InlineSpan>[];
    final parts = step.split('**');
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      spans.add(
        TextSpan(
          text: parts[i],
          style: i.isOdd
              ? const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.surfaceWhite,
                )
              : null,
        ),
      );
    }
    return ColoredBox(
      color: AppColors.brand900,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 72,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AppIcon(
                    video.icon,
                    size: 32,
                    color: AppColors.surfaceWhite,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Paso ${_stepIndex + 1} de ${video.steps.length}',
              key: const Key('help_video_step'),
              style: AppTypography.videoTime.copyWith(
                color: AppColors.surfaceWhite.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text.rich(
              TextSpan(children: spans),
              textAlign: TextAlign.center,
              style: AppTypography.optionTitle.copyWith(
                color: AppColors.surfaceWhite,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls() {
    final duration = _duration;
    final fraction = duration.inMilliseconds == 0
        ? 0.0
        : (_position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    final time = '${formatVideoTime(_position)} / ${formatVideoTime(duration)}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.neutral100),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, AppSpacing.md, 6),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: _actionLabel,
              excludeSemantics: true,
              child: Material(
                color: AppColors.brand900,
                shape: const CircleBorder(),
                child: InkWell(
                  key: const Key('help_video_toggle'),
                  customBorder: const CircleBorder(),
                  onTap: _toggle,
                  child: SizedBox.square(
                    dimension: 36,
                    child: Center(
                      child: AppIcon(
                        _ended
                            ? LucideIcons.rotateCcw
                            : _playing
                            ? LucideIcons.pause
                            : LucideIcons.play,
                        size: 16,
                        color: AppColors.surfaceWhite,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 3,
              child: Semantics(
                label: 'Avance del video',
                value: time,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: SizedBox(
                    height: 6,
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: ColoredBox(color: AppColors.neutral200),
                        ),
                        FractionallySizedBox(
                          key: const Key('help_video_progress'),
                          widthFactor: fraction,
                          heightFactor: 1,
                          child: const ColoredBox(color: AppColors.brand900),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // El tiempo no se parte: con la letra grande se achica.
            Flexible(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  time,
                  key: const Key('help_video_time'),
                  maxLines: 1,
                  style: AppTypography.videoTime.copyWith(
                    color: AppColors.neutral500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
