import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/widgets/splash_logo_data.g.dart';

/// Linea de tiempo del splash "La puerta", en segundos.
///
/// Son los tiempos y las curvas del Figma (`SplashPuerta.tsx` del prototipo).
/// El segundo 0 es cuando entra el logo, despues de [pause].
abstract final class SplashDoorTimeline {
  /// Azul sin logo antes de empezar: separa el splash de la pantalla nativa de
  /// arranque, que en Android ya muestra las S.
  static const pause = 0.6;

  /// Duracion de la animacion despues de [pause].
  static const duration = 2.0;

  /// Las S se abren como ventana y deja de ser una cubierta lisa.
  static const opensAt = 1.34;

  /// Duracion total, con la pausa.
  static const total = Duration(milliseconds: 2600);

  static const _expoOut = Cubic(0.16, 1, 0.3, 1);
  static const _expoIn = Cubic(0.7, 0, 0.84, 0);
  static const _easeInOut = Cubic(0.42, 0, 0.58, 1);
  static const _easeOut = Cubic(0, 0, 0.58, 1);
  static const _easeIn = Cubic(0.42, 0, 1, 1);
  static const _cubicOut = Cubic(0.33, 1, 0.68, 1);

  static double _soft(double p) =>
      1 -
      math.exp(-p * 7.6657) *
          (math.cos(p * 6.7605) + 1.1339 * math.sin(p * 6.7605));

  static double _spring(double p) =>
      1 -
      math.exp(-p * 7.1866) *
          (math.cos(p * 22.3441) + 0.3216 * math.sin(p * 22.3441));

  /// Valor de un tramo: antes de [from] vale [begin] y despues de [to], [end].
  static double _segment(
    double t,
    double from,
    double to,
    double begin,
    double end,
    double Function(double) curve,
  ) {
    if (t <= from) return begin;
    if (t >= to) return end;
    return begin + (end - begin) * curve((t - from) / (to - from));
  }

  /// La cubierta sube 36 con un resorte suave.
  static double coverOffset(double t) => _segment(t, 0.22, 0.72, 36, 0, _soft);

  /// La cubierta se encoge a 0,9 y luego se abre hasta 34 veces.
  static double coverScale(double t) => t < opensAt
      ? _segment(t, 1.16, opensAt, 1, 0.9, _easeInOut.transform)
      : _segment(t, opensAt, duration, 0.9, 34, _expoIn.transform);

  /// Las S suben 28 mientras se acercan.
  static double isotypeOffset(double t) =>
      _segment(t, 0.12, 0.9, 28, 0, _expoOut.transform);

  /// Las S se acercan de 0,88 a 1 y luego siguen a la cubierta.
  static double isotypeScale(double t) => t < 1.16
      ? _segment(t, 0.12, 0.9, 0.88, 1, _expoOut.transform)
      : coverScale(t);

  /// Las S aparecen con un fundido y se apagan al abrirse la ventana.
  static double isotypeOpacity(double t) => t < opensAt
      ? _segment(t, 0.12, 0.7, 0, 1, _cubicOut.transform)
      : _segment(t, opensAt, 1.47, 1, 0, _easeOut.transform);

  /// Desenfoque de las S al aparecer.
  static double isotypeBlur(double t) =>
      _segment(t, 0.12, 0.75, 12, 0, _cubicOut.transform);

  /// Cuanto se juntan las S antes de abrirse.
  static double essesJoin(double t) =>
      _segment(t, 1.16, opensAt, 0, 3.5, _easeInOut.transform);

  /// La palabra baja 12 al irse.
  static double wordOffset(double t) =>
      _segment(t, 1.14, 1.3, 0, 12, _easeIn.transform);

  /// La palabra se apaga al final.
  static double wordOpacity(double t) =>
      _segment(t, 1.14, 1.3, 1, 0, _easeIn.transform);

  /// Cuanto le falta subir a la letra [index] desde la linea de corte.
  static double letterOffset(double t, int index) {
    final from = 0.34 + 0.045 * index;
    return _segment(t, from, from + 0.55, 52, 0, _expoOut.transform);
  }

  /// Escala de la estrella [index]; el resorte pasa de 1 a proposito.
  static double starScale(double t, int index) {
    final from = 0.66 + 0.035 * index;
    return _segment(t, from, from + 0.4, 0, 1, _spring);
  }

  /// Opacidad de la estrella [index].
  static double starOpacity(double t, int index) {
    final from = 0.66 + 0.035 * index;
    return _segment(t, from, from + 0.08, 0, 1, (p) => p);
  }

  /// El destino se asienta de 1,08 a 1 mientras la ventana se abre.
  static double destinationScale(double t) =>
      _segment(t, opensAt, duration, 1.08, 1, _expoOut.transform);
}

/// Splash "La puerta": cubre a [child] y se abre sobre el, por la ventana con
/// forma de las tres S.
///
/// Va por encima del router y no es una ruta: asi se abre sobre el destino
/// real, sea el login o el Inicio. Mientras tanto, por debajo, `SplashScreen`
/// decide a donde ir. Con el movimiento reducido no se monta.
class SplashDoor extends StatefulWidget {
  /// Envuelve a [child], que es la app entera.
  const SplashDoor({required this.child, super.key});

  /// Lo que aparece al abrirse.
  final Widget child;

  /// Si la puerta ya termino de abrirse sobre [context].
  ///
  /// Lo que entra con movimiento debajo de ella (la tarjeta destacada del
  /// login) espera a que valga `true` para que su entrada se vea, como el
  /// evento «puerta-abierta» del prototipo. Sin puerta encima, ya esta
  /// abierta.
  static ValueListenable<bool> openedOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DoorScope>()?.opened ??
      _alwaysOpen;

  static final ValueListenable<bool> _alwaysOpen = ValueNotifier(true);

  @override
  State<SplashDoor> createState() => _SplashDoorState();
}

/// Lleva el estado de la puerta a los widgets de debajo.
class _DoorScope extends InheritedWidget {
  const _DoorScope({required this.opened, required super.child});

  final ValueListenable<bool> opened;

  @override
  bool updateShouldNotify(_DoorScope oldWidget) => opened != oldWidget.opened;
}

class _SplashDoorState extends State<SplashDoor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SplashDoorTimeline.total,
  );

  bool _done = false;

  /// Si la puerta ya termino; lo leen los widgets de debajo.
  final ValueNotifier<bool> _opened = ValueNotifier(false);

  /// Segundo de la linea de tiempo; negativo durante la pausa.
  double get _time =>
      _controller.value *
          (SplashDoorTimeline.pause + SplashDoorTimeline.duration) -
      SplashDoorTimeline.pause;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _done) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _done = true;
      _opened.value = true;
      return;
    }
    unawaited(
      _controller.forward().whenComplete(() {
        if (!mounted) return;
        setState(() => _done = true);
        _opened.value = true;
      }),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _opened.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // El Transform se queda aunque termine: quitarlo cambiaria el arbol y
    // volveria a montar la app entera debajo.
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _controller,
          child: _DoorScope(opened: _opened, child: widget.child),
          builder: (context, child) => Transform.scale(
            scale: _done ? 1 : SplashDoorTimeline.destinationScale(_time),
            child: child,
          ),
        ),
        if (!_done)
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: BlockSemantics(
              child: AbsorbPointer(
                child: Semantics(
                  key: const Key('splash_door'),
                  image: true,
                  label: 'SENIAT',
                  textDirection: TextDirection.ltr,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _DoorPainter(_controller, () => _time),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DoorPainter extends CustomPainter {
  _DoorPainter(Listenable repaint, this._time) : super(repaint: repaint);

  final double Function() _time;

  /// Punto de anclaje del logo en el marco del Figma, de 430 x 932.
  static const double _anchorY = 430 / 932;

  /// Las S miden 150 de ancho; en el SVG van de x 0 a 111,197.
  static const double _isotypeScale = 150 / 111.197;
  static const _isotypeTop = 18.2957;

  /// La palabra mide 176; en el SVG va de x 116,54 a 440.
  static const double _wordScale = 176 / (440 - 116.54);
  static const _wordLeft = 116.54;

  /// Linea detras de la que suben las letras.
  static const double _wordCut = 47.9 / _wordScale;

  /// Mitad del lado de la cubierta, alcanza para cualquier pantalla.
  static const _reach = 4000.0;
  static const _coverRect = Rect.fromLTRB(-_reach, -_reach, _reach, _reach);

  static final List<Path> _letters = splashLogoLetters.map(_path).toList();
  static final List<Path> _stars = splashLogoStars.map(_path).toList();
  static final List<Path> _esses = splashLogoEsses.map(_path).toList();
  static final List<Paint> _essPaints = splashLogoGradients
      .map(_gradientPaint)
      .toList();

  /// Degradado de la cubierta: una elipse de 1500 x 2200 centrada en el logo.
  static final Paint _coverPaint = Paint()
    ..shader = ui.Gradient.radial(
      Offset.zero,
      750,
      AppColors.doorCoverColors,
      AppColors.doorCoverStops,
      TileMode.clamp,
      Float64List.fromList(
        (Matrix4.identity()..scaleByDouble(1, 2200 / 1500, 1, 1)).storage,
      ),
    );

  static final Paint _whitePaint = Paint()..color = AppColors.textOnDark;

  static Path _path((String, List<double>) piece) {
    final (commands, values) = piece;
    final path = Path();
    var index = 0;
    for (final command in commands.split('')) {
      switch (command) {
        case 'M':
          path.moveTo(values[index], values[index + 1]);
          index += 2;
        case 'L':
          path.lineTo(values[index], values[index + 1]);
          index += 2;
        case 'C':
          path.cubicTo(
            values[index],
            values[index + 1],
            values[index + 2],
            values[index + 3],
            values[index + 4],
            values[index + 5],
          );
          index += 6;
        case _:
          path.close();
      }
    }
    return path;
  }

  static Paint _gradientPaint((List<double>, List<double>, List<int>) data) {
    final (ends, stops, colors) = data;
    return Paint()
      ..shader = ui.Gradient.linear(
        Offset(ends[0], ends[1]),
        Offset(ends[2], ends[3]),
        colors.map(Color.new).toList(),
        stops,
      );
  }

  /// Pasa del centro del logo a las unidades del SVG de las S.
  static void _toIsotype(Canvas canvas) {
    canvas
      ..translate(-75, -44.4)
      ..scale(_isotypeScale)
      ..translate(0, -_isotypeTop);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = _time().clamp(0.0, SplashDoorTimeline.duration);
    final anchor = Offset(size.width / 2, size.height * _anchorY);
    _paintCover(canvas, anchor, t);
    _paintIsotype(canvas, anchor, t);
    _paintWord(canvas, anchor, t);
  }

  void _paintCover(Canvas canvas, Offset anchor, double t) {
    final scale = SplashDoorTimeline.coverScale(t);
    canvas
      ..save()
      ..translate(anchor.dx, anchor.dy + SplashDoorTimeline.coverOffset(t))
      ..scale(scale);
    if (t < SplashDoorTimeline.opensAt) {
      canvas
        ..drawRect(_coverRect, _coverPaint)
        ..restore();
      return;
    }

    // La ventana: la cubierta menos las tres S.
    canvas
      ..saveLayer(null, Paint())
      ..drawRect(_coverRect, _coverPaint)
      ..save();
    _toIsotype(canvas);
    final hole = Paint()..blendMode = BlendMode.dstOut;
    // Un trazo fino, que no crece con la escala, cierra las juntas entre las
    // S para que no queden hilos al agrandarse.
    final seam = Paint()
      ..blendMode = BlendMode.dstOut
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 / (scale * _isotypeScale);
    for (final ess in _esses) {
      canvas
        ..drawPath(ess, hole)
        ..drawPath(ess, seam);
    }
    canvas
      ..restore()
      ..restore()
      ..restore();
  }

  void _paintIsotype(Canvas canvas, Offset anchor, double t) {
    final opacity = SplashDoorTimeline.isotypeOpacity(t);
    if (opacity <= 0) return;

    final blur = SplashDoorTimeline.isotypeBlur(t) / 2;
    final layer = Paint()
      ..color = AppColors.textOnDark.withValues(alpha: opacity);
    if (blur > 0) {
      layer.imageFilter = ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur);
    }
    final join = SplashDoorTimeline.essesJoin(t) / _isotypeScale;

    canvas
      ..save()
      ..translate(anchor.dx, anchor.dy + SplashDoorTimeline.isotypeOffset(t))
      ..scale(SplashDoorTimeline.isotypeScale(t))
      ..saveLayer(null, layer);
    _toIsotype(canvas);
    for (final (index, ess) in _esses.indexed) {
      final shift = switch (index) {
        0 => join,
        2 => -join,
        _ => 0.0,
      };
      canvas
        ..save()
        ..translate(shift, 0)
        ..drawPath(ess, _essPaints[index])
        ..restore();
    }
    canvas
      ..restore()
      ..restore();
  }

  void _paintWord(Canvas canvas, Offset anchor, double t) {
    final opacity = SplashDoorTimeline.wordOpacity(t);
    if (opacity <= 0) return;

    canvas
      ..save()
      ..translate(
        anchor.dx - 88,
        anchor.dy + 64.4 + SplashDoorTimeline.wordOffset(t),
      )
      ..scale(_wordScale)
      ..translate(-_wordLeft, 0)
      ..saveLayer(
        null,
        Paint()..color = AppColors.textOnDark.withValues(alpha: opacity),
      )
      ..save()
      ..clipRect(const Rect.fromLTWH(_wordLeft, 0, 440 - _wordLeft, _wordCut));
    for (final (index, letter) in _letters.indexed) {
      canvas
        ..save()
        ..translate(0, SplashDoorTimeline.letterOffset(t, index) / _wordScale)
        ..drawPath(letter, _whitePaint)
        ..restore();
    }
    canvas.restore();

    for (final (index, star) in _stars.indexed) {
      final center = star.getBounds().center;
      final scale = SplashDoorTimeline.starScale(t, index);
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(scale)
        ..translate(-center.dx, -center.dy)
        ..drawPath(
          star,
          Paint()
            ..color = AppColors.textOnDark.withValues(
              alpha: SplashDoorTimeline.starOpacity(t, index),
            ),
        )
        ..restore();
    }
    canvas
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_DoorPainter oldDelegate) => false;
}
