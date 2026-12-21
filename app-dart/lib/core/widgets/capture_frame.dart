import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/dashed_border.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

/// En que va una foto del expediente.
enum CaptureStage {
  /// Esperando la foto.
  ready,

  /// La foto llego y se esta revisando.
  reviewing,

  /// La foto quedo validada.
  done,
}

/// Marco de captura: el `Visor` de `pasos.tsx`.
///
/// Punteado azul mientras espera, un barrido mientras revisa y, al validar,
/// borde verde con el sello encima. La revision la decide quien lo usa: hoy
/// es simulada (las fotos no llegan al expediente, ver el listado para
/// backend).
class CaptureFrame extends StatelessWidget {
  /// Crea el marco.
  const CaptureFrame({
    required this.stage,
    required this.height,
    required this.child,
    super.key,
  });

  /// Etapa.
  final CaptureStage stage;

  /// Alto del marco.
  final double height;

  /// Lo que se ve adentro mientras no esta validada.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final done = stage == CaptureStage.done;
    return SizedBox(
      height: height,
      child: CustomPaint(
        foregroundPainter: done
            ? null
            : const DashedBorderPainter(
                color: AppColors.brand500,
                radius: AppRadius.xl,
              ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            color: done ? AppColors.successSurface : AppColors.brand50,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: done
                ? Border.all(color: AppColors.success, width: 1.5)
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedOpacity(
                opacity: done ? 0 : 1,
                duration: const Duration(milliseconds: 300),
                child: Center(child: child),
              ),
              if (stage == CaptureStage.reviewing) const CaptureSweep(),
              if (done) const Center(child: VerifiedSeal(size: 80)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ovalo del rostro: blanco con borde punteado mientras espera y verde
/// solido con el sello al validar (`PasoFotoRostro`).
class CaptureOval extends StatelessWidget {
  /// Crea el ovalo.
  const CaptureOval({required this.done, required this.child, super.key});

  /// `true` con la foto validada.
  final bool done;

  /// Lo que va adentro mientras espera.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      height: 150,
      child: CustomPaint(
        foregroundPainter: done
            ? null
            : const DashedBorderPainter(
                color: AppColors.brand500,
                oval: true,
              ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: AppColors.surfaceWhite,
            shape: OvalBorder(
              side: done
                  ? const BorderSide(color: AppColors.success, width: 1.5)
                  : BorderSide.none,
            ),
          ),
          child: Center(child: done ? const VerifiedSeal(size: 76) : child),
        ),
      ),
    );
  }
}

/// Barrido que baja mientras se revisa la foto.
class CaptureSweep extends StatefulWidget {
  /// Crea el barrido.
  const CaptureSweep({super.key});

  @override
  State<CaptureSweep> createState() => _SweepState();
}

class _SweepState extends State<CaptureSweep>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => FractionalTranslation(
        translation: Offset(0, -1 + 2 * _controller.value),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.brand500.withValues(alpha: 0),
                AppColors.brand500.withValues(alpha: 0.2),
                AppColors.brand500.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Revision simulada de una foto del expediente.
///
/// Al llegar la foto: "revisando" durante el tiempo que pida la pantalla,
/// despues validada (con vibracion) y, a los [advanceAfter], el avance. Los
/// temporizadores se cancelan al salir de la pantalla.
mixin CaptureReview<T extends StatefulWidget> on State<T> {
  /// Espera entre la validacion y el avance (`pasos.tsx`).
  static const advanceAfter = Duration(milliseconds: 1800);

  /// Etapa actual.
  CaptureStage captureStage = CaptureStage.ready;

  Timer? _reviewTimer;

  /// Revisa durante [review] y despues llama a [onAdvance].
  void beginReview(Duration review, VoidCallback onAdvance) {
    _reviewTimer?.cancel();
    setState(() => captureStage = CaptureStage.reviewing);
    _reviewTimer = Timer(review, () {
      if (!mounted) return;
      unawaited(HapticFeedback.lightImpact());
      setState(() => captureStage = CaptureStage.done);
      _reviewTimer = Timer(advanceAfter, () {
        if (mounted) onAdvance();
      });
    });
  }

  /// Vuelve a esperar una foto.
  void resetReview() {
    _reviewTimer?.cancel();
    setState(() => captureStage = CaptureStage.ready);
  }

  @override
  void dispose() {
    _reviewTimer?.cancel();
    super.dispose();
  }
}
