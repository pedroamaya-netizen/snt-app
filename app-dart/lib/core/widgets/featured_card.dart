import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/splash_door.dart';

/// Tarjeta destacada: el `TarjetaDestacada` del kit v3 (12/11), variante
/// «Reflejo». Es la llamada a crear o reactivar la cuenta del login.
///
/// Movimiento sobrio, nada da vueltas ni deja estela:
/// - Entra una vez: sube 8 px y aparece (600 ms, 350 ms despues de que se
///   abra el splash); el circulo de la flecha, 120 ms despues.
/// - El borde degradado de 1,5 px respira en opacidad (de 1 a 0,55, 4 s).
/// - Cada 2,8 s una banda de luz diagonal cruza la tarjeta en 1,1 s, como el
///   brillo de una tarjeta fisica al inclinarla. Al terminar, la flecha empuja
///   3 px y suelta un anillo fino.
/// - Con el movimiento reducido queda quieta, solo con el borde.
///
/// Las piezas salen de un mismo reloj, que arranca cuando se abre el splash
/// ([SplashDoor.openedOf]): asi las piezas siguen sincronizadas. Fuera de
/// pantalla el `TickerMode` lo detiene.
class FeaturedCard extends StatefulWidget {
  /// Crea la tarjeta con [leading] (el icono de la izquierda) y el titulo y
  /// la bajada en [title] y [subtitle].
  const FeaturedCard({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.arrow,
    required this.semanticLabel,
    this.onTap,
    super.key,
  });

  /// Detiene el movimiento en los tests.
  ///
  /// Una animacion sin fin no deja terminar a `pumpAndSettle`. Es el mismo
  /// recurso de `EditableText.debugDeterministicCursor`.
  @visibleForTesting
  static bool debugFreeze = false;

  /// Icono de la izquierda, ya dentro de su circulo.
  final Widget leading;

  /// Titulo.
  final Widget title;

  /// Bajada.
  final Widget subtitle;

  /// Icono de la flecha de la derecha.
  final AppIconData arrow;

  /// Lo que lee el lector de pantalla.
  final String semanticLabel;

  /// Lo que hace al tocarla.
  final VoidCallback? onTap;

  @override
  State<FeaturedCard> createState() => _FeaturedCardState();
}

/// Tiempos del prototipo (`styles/index.css`, «Tarjeta destacada»), en
/// segundos.
abstract final class _Timing {
  static const entryDelay = 0.35;
  static const entry = 0.6;
  static const arrowDelay = 0.47;
  static const arrowEntry = 0.5;

  /// El ciclo empieza cuando ya termino la entrada.
  static const cycleStart = 1.2;
  static const cycle = 2.8;
  static const breath = 4.0;

  /// Fraccion del ciclo en que el reflejo termina de cruzar (1,1 s).
  static const sweepEnd = 0.393;
  static const pushPeak = 0.473;
  static const pushEnd = 0.554;
  static const ringEnd = 0.643;

  static const curve = Cubic(0.2, 0.8, 0.2, 1);
  static const sweepCurve = Cubic(0.45, 0, 0.55, 1);
}

class _FeaturedCardState extends State<FeaturedCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final ValueNotifier<double> _clock = ValueNotifier(0);
  ValueListenable<bool>? _opened;
  bool _pressed = false;

  bool get _still =>
      FeaturedCard.debugFreeze || MediaQuery.disableAnimationsOf(context);

  void _onTick(Duration elapsed) =>
      _clock.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final opened = SplashDoor.openedOf(context);
    if (opened != _opened) {
      _opened?.removeListener(_maybeStart);
      _opened = opened..addListener(_maybeStart);
    }
    _maybeStart();
  }

  /// Arranca el reloj cuando el splash ya se abrio; quieta, no lo arranca.
  void _maybeStart() {
    if (_ticker.isActive || !(_opened?.value ?? true)) return;
    if (_still) {
      _ticker.stop();
      return;
    }
    _ticker.start();
  }

  @override
  void dispose() {
    _opened?.removeListener(_maybeStart);
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = _still;
    return ValueListenableBuilder<double>(
      valueListenable: _clock,
      builder: (context, t, _) {
        final waiting = !still && !_ticker.isActive;
        final entry = still
            ? 1.0
            : waiting
            ? 0.0
            : _progress(t, _Timing.entryDelay, _Timing.entry);
        final arrowEntry = still
            ? 1.0
            : waiting
            ? 0.0
            : _progress(t, _Timing.arrowDelay, _Timing.arrowEntry);
        final cycling = !still && t >= _Timing.cycleStart;
        final cycle = cycling
            ? ((t - _Timing.cycleStart) % _Timing.cycle) / _Timing.cycle
            : 0.0;
        final breath = cycling
            ? ((t - _Timing.cycleStart) % _Timing.breath) / _Timing.breath
            : 0.0;
        return Opacity(
          opacity: entry,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - entry)),
            child: _card(
              borderOpacity: _breathOpacity(breath),
              sweep: cycling && cycle < _Timing.sweepEnd
                  ? _Timing.sweepCurve.transform(cycle / _Timing.sweepEnd)
                  : null,
              push: cycling ? _push(cycle) : 0,
              ring: cycling ? _ring(cycle) : null,
              arrowEntry: arrowEntry,
            ),
          ),
        );
      },
    );
  }

  Widget _card({
    required double borderOpacity,
    required double? sweep,
    required double push,
    required double? ring,
    required double arrowEntry,
  }) {
    const radius = BorderRadius.all(Radius.circular(20));
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('featured_card'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.985 : 1,
          duration: const Duration(milliseconds: 250),
          curve: _Timing.curve,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _pressed ? AppColors.brand50 : AppColors.surfaceWhite,
              borderRadius: radius,
              boxShadow: AppColors.loginCardShadow,
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(13.5),
                  child: Row(
                    children: [
                      widget.leading,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            widget.title,
                            const SizedBox(height: 2),
                            widget.subtitle,
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _Arrow(
                        icon: widget.arrow,
                        entry: arrowEntry,
                        push: push,
                        ring: ring,
                      ),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: borderOpacity,
                      child: const CustomPaint(painter: _GradientBorder()),
                    ),
                  ),
                ),
                if (sweep != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Padding(
                        padding: const EdgeInsets.all(1.5),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18.5),
                          child: CustomPaint(painter: _Sweep(sweep)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static double _progress(double t, double delay, double length) =>
      _Timing.curve.transform(((t - delay) / length).clamp(0, 1));

  /// 1 → 0,55 → 1, con `ease-in-out`.
  static double _breathOpacity(double phase) {
    final half = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    return 1 - 0.45 * Curves.easeInOut.transform(half);
  }

  /// Empuje de la flecha, en px, al terminar el reflejo.
  static double _push(double c) {
    if (c < _Timing.sweepEnd || c >= _Timing.pushEnd) return 0;
    if (c < _Timing.pushPeak) {
      final p = (c - _Timing.sweepEnd) / (_Timing.pushPeak - _Timing.sweepEnd);
      return 3 * _Timing.curve.transform(p);
    }
    final p = (c - _Timing.pushPeak) / (_Timing.pushEnd - _Timing.pushPeak);
    return 3 * (1 - _Timing.curve.transform(p));
  }

  /// Avance del anillo (0 a 1), o `null` fuera de su tramo.
  static double? _ring(double c) {
    if (c < _Timing.sweepEnd || c >= _Timing.ringEnd) return null;
    return Curves.easeOut.transform(
      (c - _Timing.sweepEnd) / (_Timing.ringEnd - _Timing.sweepEnd),
    );
  }
}

/// Circulo azul con la flecha: entra con escala, empuja y suelta el anillo.
class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.entry,
    required this.push,
    required this.ring,
  });

  final AppIconData icon;
  final double entry;
  final double push;
  final double? ring;

  static const _size = 32.0;

  @override
  Widget build(BuildContext context) {
    final ring = this.ring;
    return Opacity(
      opacity: entry,
      child: Transform.scale(
        scale: 0.85 + 0.15 * entry,
        child: SizedBox.square(
          dimension: _size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.brand900,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: _size),
              ),
              if (ring != null)
                Opacity(
                  opacity: 1 - ring,
                  child: Transform.scale(
                    scale: 1 + 0.6 * ring,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.brand500.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                      ),
                      child: const SizedBox.square(dimension: _size),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(push, 0),
                child: AppIcon(icon, size: 17, color: AppColors.textOnDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Borde de 1,5 px en degradado a 135 grados.
class _GradientBorder extends CustomPainter {
  const _GradientBorder();

  static const _width = 1.5;
  static const List<Color> _colors = [
    AppColors.firstTimeBorderStrong,
    AppColors.featuredBorderMid,
    AppColors.firstTimeBorderStrong,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ring = RRect.fromRectAndRadius(
      rect.deflate(_width / 2),
      const Radius.circular(20 - _width / 2),
    );
    canvas.drawRRect(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width
        ..shader = _angled(rect, 135).createShader(rect),
    );
  }

  static LinearGradient _angled(Rect rect, double degrees) {
    // Linea del degradado como la de CSS: cruza la caja de esquina a esquina.
    final angle = degrees * math.pi / 180;
    final dir = Offset(math.sin(angle), -math.cos(angle));
    final half = (rect.width * dir.dx.abs() + rect.height * dir.dy.abs()) / 2;
    Alignment at(Offset p) => Alignment(
      (p.dx - rect.center.dx) / (rect.width / 2),
      (p.dy - rect.center.dy) / (rect.height / 2),
    );
    return LinearGradient(
      begin: at(rect.center - dir * half),
      end: at(rect.center + dir * half),
      colors: _colors,
    );
  }

  @override
  bool shouldRepaint(_GradientBorder oldDelegate) => false;
}

/// Banda de luz diagonal que cruza la tarjeta: 40 % del ancho, inclinada
/// 20 grados, de -130 % a 270 % de su propio ancho.
class _Sweep extends CustomPainter {
  const _Sweep(this.progress);

  final double progress;

  static const _gradient = LinearGradient(
    colors: [
      Color(0x005C73E5),
      Color(0x295C73E5),
      Color(0xD9FFFFFF),
      Color(0x295C73E5),
      Color(0x005C73E5),
    ],
    stops: [0, 0.28, 0.5, 0.72, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final band = size.width * 0.4;
    final x = band * (-1.3 + 4 * progress);
    final top = -size.height * 0.2;
    final rect = Rect.fromLTWH(x, top, band, size.height * 1.4);
    canvas
      ..save()
      // skewX(-20deg) alrededor del centro de la banda.
      ..translate(rect.center.dx, rect.center.dy)
      ..transform(
        (Matrix4.identity()..setEntry(0, 1, -math.tan(20 * math.pi / 180)))
            .storage,
      )
      ..translate(-rect.center.dx, -rect.center.dy)
      ..drawRect(rect, Paint()..shader = _gradient.createShader(rect))
      ..restore();
  }

  @override
  bool shouldRepaint(_Sweep oldDelegate) => oldDelegate.progress != progress;
}
