import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Las tres S del isotipo, inclinadas, en tres tonos de azul: el detalle de
/// marca que llevan los encabezados azules del rediseno (`TresS` del
/// prototipo).
///
/// Es decoracion pura: queda fuera de la semantica y no recibe toques. Se
/// pinta con el trazado del SVG del prototipo (`viewBox 0 0 616 460`), asi que
/// mantiene su proporcion a cualquier [width].
class TripleSMark extends StatelessWidget {
  /// Crea las tres S con los [tones] de izquierda a derecha.
  const TripleSMark({required this.tones, this.width = 420, super.key})
    : assert(tones.length == 3, 'Son tres S: hacen falta tres tonos.');

  /// Color de cada S, de la de atras a la de adelante.
  final List<Color> tones;

  /// Ancho del conjunto. El alto sale de la proporcion del SVG.
  final double width;

  /// Proporcion alto / ancho del `viewBox` del SVG.
  static const double aspect = 460 / 616;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: CustomPaint(
          size: Size(width, width * aspect),
          painter: _TripleSPainter(tones),
        ),
      ),
    );
  }
}

class _TripleSPainter extends CustomPainter {
  _TripleSPainter(this.tones);

  final List<Color> tones;

  /// Corrimiento horizontal de cada S dentro del `viewBox`.
  static const _offsets = [0.0, 114.0, 229.0];

  /// Una S del SVG del prototipo, en coordenadas del `viewBox`.
  static final _s = Path()
    ..moveTo(159.72, 33.88)
    ..lineTo(387.2, 0)
    ..cubicTo(290.4, 60.5, 205.7, 121, 229.9, 174.24)
    ..cubicTo(249.26, 217.8, 338.8, 229.9, 333.96, 302.5)
    ..cubicTo(329.12, 363, 271.04, 406.56, 227.48, 430.76)
    ..lineTo(0, 459.8)
    ..cubicTo(72.6, 399.3, 150.04, 338.8, 145.2, 285.56)
    ..cubicTo(140.36, 237.16, 48.4, 222.64, 53.24, 150.04)
    ..cubicTo(58.08, 91.96, 111.32, 58.08, 159.72, 33.88)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 616;
    canvas
      ..save()
      ..scale(scale);
    for (var i = 0; i < 3; i++) {
      canvas.drawPath(
        _s.shift(Offset(_offsets[i], 0)),
        Paint()..color = tones[i],
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TripleSPainter oldDelegate) =>
      !listEquals(oldDelegate.tones, tones);
}
