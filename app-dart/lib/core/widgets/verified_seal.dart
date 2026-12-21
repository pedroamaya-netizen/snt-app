import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Sello de verificacion: el `SelloVerificado` del kit v3.
///
/// Un circulo verde que aparece con rebote, un anillo que se expande y se
/// apaga, y el circulo interior y la marca de chequeo que se dibujan. Dura
/// menos de dos segundos y queda quieto en su ultimo cuadro. Con "reducir
/// movimiento" aparece ya dibujado.
class VerifiedSeal extends StatefulWidget {
  /// Crea el sello.
  const VerifiedSeal({super.key, this.size = 72});

  /// Diametro.
  final double size;

  @override
  State<VerifiedSeal> createState() => _VerifiedSealState();
}

class _VerifiedSealState extends State<VerifiedSeal>
    with SingleTickerProviderStateMixin {
  // 1,75 s: el anillo arranca a los 0,35 s y dura 1,4 s.
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1750),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Avance de un tramo que empieza en [startMs] y dura [ms], con [curve].
  double _phase(double startMs, double ms, Curve curve) {
    final now = _controller.value * 1750;
    return curve.transform(((now - startMs) / ms).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            const spring = Cubic(0.34, 1.56, 0.64, 1);
            const ease = Cubic(0.22, 1, 0.36, 1);
            const draw = Cubic(0.65, 0, 0.35, 1);
            final pop = _phase(0, 450, spring);
            final ring = _phase(350, 1400, ease);
            return Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: (0.75 * (1 - ring)).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 1 + 1.1 * ring,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0x4D1C7A4D),
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
                Opacity(
                  opacity: pop.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.45 + 0.55 * pop,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.green700,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
                SizedBox.square(
                  dimension: widget.size * 0.62,
                  child: CustomPaint(
                    painter: _CheckPainter(
                      circle: _phase(50, 550, draw),
                      check: _phase(450, 550, draw),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Dibuja el circulo interior y la marca, en el viewBox 52x52 del kit.
class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.circle, required this.check});

  final double circle;
  final double check;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 52;
    final ring = Paint()
      ..color = AppColors.surfaceWhite.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * k;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(26 * k, 26 * k), radius: 23 * k),
      -1.5708,
      6.2832 * circle,
      false,
      ring,
    );

    final path = Path()
      ..moveTo(15 * k, 27 * k)
      ..lineTo(23 * k, 35 * k)
      ..lineTo(38 * k, 18 * k);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * check),
      Paint()
        ..color = AppColors.surfaceWhite
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5 * k
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.circle != circle || old.check != check;
}

/// Mensaje bajo el sello: el `TextoVerificado` del kit v3.
///
/// Se anuncia solo al lector de pantalla cuando aparece: es la confirmacion
/// de lo que la persona acaba de hacer.
class VerifiedText extends StatelessWidget {
  /// Crea el mensaje.
  const VerifiedText({
    required this.title,
    super.key,
    this.message,
    this.centered = true,
  });

  /// Titulo en verde ("Correo verificado").
  final String title;

  /// Texto debajo, en gris.
  final String? message;

  /// `true` para centrar.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final align = centered ? TextAlign.center : TextAlign.start;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: centered
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Text(title, textAlign: align, style: AppTypography.verifiedTitle),
          if (message != null) ...[
            const SizedBox(height: 2),
            Text(
              message!,
              textAlign: align,
              style: AppTypography.verifiedMessage,
            ),
          ],
        ],
      ),
    );
  }
}
