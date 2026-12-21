import 'package:flutter/widgets.dart';

/// Borde punteado: el `border-dashed` del kit. Lo usan el marco de captura
/// en espera y la tarjeta «Próximamente» de los accesos rapidos.
class DashedBorderPainter extends CustomPainter {
  /// Crea el borde.
  const DashedBorderPainter({
    required this.color,
    this.radius = 0,
    this.oval = false,
    this.strokeWidth = 1.5,
  });

  /// Color del trazo.
  final Color color;

  /// Radio de las esquinas; sin efecto con [oval].
  final double radius;

  /// `true` para un ovalo; si no, un rectangulo redondeado.
  final bool oval;

  /// Grosor del trazo.
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final path = oval
        ? (Path()..addOval(rect))
        : (Path()..addRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(radius)),
          ));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.oval != oval ||
      oldDelegate.strokeWidth != strokeWidth;
}
