import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Isotipo oficial del SENIAT animado: el `IsotipoCargador` del portal y del
/// kit v3 (`ui/Cargador.tsx`, `.cargador-isotipo` en `index.css`).
///
/// Las tres S entran de a una desde la izquierda, quedan juntas y se van, en
/// un ciclo de 2,8 s. Con "reducir movimiento" queda quieto y completo.
///
/// Dentro de un boton no se usa: el boton tiene su propio estado de carga.
class SeniatLoader extends StatefulWidget {
  /// Crea el cargador.
  const SeniatLoader({super.key, this.width = 96});

  /// Ancho; el alto sale de la proporcion del isotipo (96 x 56,84).
  final double width;

  @override
  State<SeniatLoader> createState() => _SeniatLoaderState();
}

class _SeniatLoaderState extends State<SeniatLoader>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating) {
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
    final still = MediaQuery.disableAnimationsOf(context);
    final scale = widget.width / 96;
    final height = widget.width * 56.84 / 96;

    Widget layer(String svg, _Motion motion) => AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return Opacity(
          opacity: still ? 1 : motion.opacity(t),
          child: Transform.translate(
            offset: still ? Offset.zero : motion.offset(t) * scale,
            child: child,
          ),
        );
      },
      child: SvgPicture.string(svg, width: widget.width, height: height),
    );

    return ExcludeSemantics(
      child: SizedBox(
        width: widget.width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            layer(_red, _Motion.red),
            layer(_blue, _Motion.blue),
            layer(_yellow, _Motion.yellow),
          ],
        ),
      ),
    );
  }
}

/// Carga en una seccion o a pantalla completa: el `Cargando` del kit v3.
class SeniatLoadingView extends StatelessWidget {
  /// Crea la carga.
  const SeniatLoadingView({
    super.key,
    this.title = 'Un momento…',
    this.message,
    this.fullScreen = false,
  });

  /// Texto principal.
  final String title;

  /// Linea gris debajo.
  final String? message;

  /// Cubre toda la pantalla con el fondo claro.
  final bool fullScreen;

  @override
  Widget build(BuildContext context) {
    final body = Semantics(
      liveRegion: true,
      label: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SeniatLoader(width: 84),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: AppTypography.loadingTitle,
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              message!,
              style: AppTypography.alertText.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
    if (!fullScreen) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
        child: Center(child: body),
      );
    }
    return ColoredBox(
      color: AppColors.neutral50,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          child: body,
        ),
      ),
    );
  }
}

/// Un tramo de una pista: de `from` a `to` entre `start` y `end`
/// (fracciones del ciclo), con `curve`.
typedef _Segment = ({
  double start,
  double end,
  double from,
  double to,
  Curve curve,
});

double _track(List<_Segment> segments, double rest, double t) {
  for (final s in segments) {
    if (t < s.start) return s.from;
    if (t <= s.end) {
      final local = (t - s.start) / (s.end - s.start);
      return s.from + (s.to - s.from) * s.curve.transform(local);
    }
  }
  return rest;
}

const _out = Cubic(0.33, 1, 0.68, 1);
const _in = Cubic(0.32, 0, 0.67, 0);
const _inOut = Cubic(0.65, 0, 0.35, 1);

/// Movimiento de una S: las keyframes de `index.css`, en unidades del
/// viewBox de 96.
enum _Motion {
  yellow(
    [
      (start: 0, end: 0.125, from: 0, to: 1, curve: _out),
      (start: 0.839286, end: 0.928571, from: 1, to: 0, curve: _in),
    ],
    [
      (start: 0, end: 0.125, from: -4, to: 0, curve: _out),
      (start: 0.839286, end: 0.928571, from: 0, to: -4, curve: _in),
    ],
    [
      (start: 0, end: 0.125, from: 6, to: 0, curve: _out),
      (start: 0.839286, end: 0.928571, from: 0, to: 6, curve: _in),
    ],
    (0, -4, 6),
  ),

  blue(
    [
      (start: 0.089286, end: 0.142857, from: 0, to: 1, curve: _out),
      (start: 0.785714, end: 0.821429, from: 1, to: 0, curve: _in),
    ],
    [
      (start: 0.089286, end: 0.267857, from: -24.77, to: 0, curve: _inOut),
      (start: 0.678571, end: 0.821429, from: 0, to: -24.77, curve: _inOut),
    ],
    [],
    (0, -24.77, 0),
  ),

  red(
    [
      (start: 0.142857, end: 0.196429, from: 0, to: 1, curve: _out),
      (start: 0.732143, end: 0.767857, from: 1, to: 0, curve: _in),
    ],
    [
      (start: 0.142857, end: 0.339286, from: -47.48, to: 0, curve: _inOut),
      (start: 0.607143, end: 0.767857, from: 0, to: -47.48, curve: _inOut),
    ],
    [],
    (0, -47.48, 0),
  );

  const _Motion(this._opacity, this._dx, this._dy, this._rest);

  final List<_Segment> _opacity;
  final List<_Segment> _dx;
  final List<_Segment> _dy;
  final (double, double, double) _rest;

  double opacity(double t) => _track(_opacity, _rest.$1, t);

  Offset offset(double t) =>
      Offset(_track(_dx, _rest.$2, t), _track(_dy, _rest.$3, t));
}

// Trazados y degradados de `ui/Cargador.tsx`, una S por capa.
const _red = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 56.84">
<defs>
<linearGradient id="r" x1="31.0191" y1="29.2566" x2="96.4367" y2="29.2566" gradientUnits="userSpaceOnUse">
<stop stop-color="#B51627"/>
<stop offset="1" stop-color="#C4162B"/>
</linearGradient>
</defs>
<path fill="url(#r)" d="M62.1373 24.3805C79.838 26.9541 51.152 56.8325 51.152 56.8325H30.7349H73.8678C73.8678 56.8325 102.552 26.952 84.8531 24.3784C63.3297 21.2463 95.4206 0.262404 96 0L73.2779 0.00419847C72.539 0.369465 40.6705 21.2547 62.1394 24.3784L62.1373 24.3805Z"/>
</svg>
''';

const _blue = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 56.84">
<defs>
<linearGradient id="b" x1="14.3567" y1="28.4212" x2="73.2926" y2="28.4212" gradientUnits="userSpaceOnUse">
<stop stop-color="#242961"/>
<stop offset="0.35" stop-color="#242A63"/>
<stop offset="0.54" stop-color="#272E6B"/>
<stop offset="0.59" stop-color="#29306F"/>
<stop offset="0.81" stop-color="#272E6B"/>
<stop offset="0.99" stop-color="#242961"/>
<stop offset="1" stop-color="#242961"/>
</linearGradient>
</defs>
<path fill="url(#b)" d="M73.2758 0.00810472C73.2758 0.00810472 73.2821 0.00390625 73.2842 0.00390625L48.5049 0.0102039C47.7156 0.415356 18.4292 19.6275 35.0614 23.9226C35.7541 24.101 36.5162 24.2563 37.3726 24.3823C40.4669 24.8315 42.1379 26.1184 42.7992 27.93C45.9186 36.4886 26.3874 56.8343 26.3874 56.8343H26.3936H26.3664H30.737H51.1541C51.1541 56.8343 79.838 26.956 62.1394 24.3823C40.6684 21.2586 72.5369 0.373371 73.2758 0.00810472Z"/>
</svg>
''';

const _yellow = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 56.84">
<defs>
<linearGradient id="y" x1="24.2608" y1="-0.199719" x2="24.2608" y2="56.425" gradientUnits="userSpaceOnUse">
<stop stop-color="#FEC700"/>
<stop offset="0.37" stop-color="#FEC700"/>
<stop offset="0.4" stop-color="#FCC200"/>
<stop offset="0.54" stop-color="#F8AD00"/>
<stop offset="0.8" stop-color="#FCBF00"/>
<stop offset="1" stop-color="#FEC700"/>
</linearGradient>
</defs>
<path fill="url(#y)" d="M48.5049 0.0102039C48.5049 0.0102039 48.5154 0.00390625 48.5175 0.00390625H48.3978L23.1251 0.0123032C23.1251 0.0123032 -9.59559 27.909 11.2876 27.909C28.7469 27.909 0 56.8364 0 56.8364H19.8461H26.3853C26.3853 56.8364 55.0692 26.9581 37.3705 24.3844C15.9332 21.2628 47.682 0.434249 48.5049 0.0102039Z"/>
</svg>
''';
