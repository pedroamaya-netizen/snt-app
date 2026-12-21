import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

/// Clave guardada, en la misma pantalla del formulario: la `ClaveLista` de
/// `pasos.tsx` (diseno del 12/11).
///
/// Sello, un solo titulo, dos pastillas (SeniatApp y Portal web, cada una con
/// su check) que dicen sin parrafo que la misma clave sirve en las dos, el
/// usuario y, con [previousStopsWorking], «Desde ahora entras con esta clave
/// en la app y en el portal web.» (diseno del 26/11; antes «La clave anterior
/// ya no funciona.»).
///
/// No avanza sola: la pantalla que la usa pone «Continuar». Sin [username]
/// (backend todavia no lo informa) no se inventa uno: la linea no aparece.
class PasswordReadyView extends StatefulWidget {
  /// Crea la confirmacion.
  const PasswordReadyView({
    super.key,
    this.username,
    this.title = defaultTitle,
    this.previousStopsWorking = false,
  });

  /// Titulo por defecto. El cambio de clave del perfil usa otro.
  static const defaultTitle = 'Una sola clave para la app y la web';

  /// Usuario con el que se ingresa, o `null` si no se conoce.
  final String? username;

  /// Titulo.
  final String title;

  /// `true` en actualizacion, recuperacion, reactivacion y cambio de clave.
  final bool previousStopsWorking;

  /// Cuanto dura la entrada completa: la ultima pieza (el check de Portal
  /// web) termina a los 1,62 s.
  static const entrance = Duration(milliseconds: 1650);

  @override
  State<PasswordReadyView> createState() => _PasswordReadyViewState();
}

class _PasswordReadyViewState extends State<PasswordReadyView>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: PasswordReadyView.entrance,
  );

  // `subir` de index.css: 14 px, 650 ms, la misma curva que el resto de los
  // textos que suben.
  static const _rise = Cubic(0.22, 1, 0.36, 1);
  static const _riseMs = 650.0;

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

  double _phase(double startMs, double ms, Curve curve) {
    final now = _controller.value * PasswordReadyView.entrance.inMilliseconds;
    return curve.transform(((now - startMs) / ms).clamp(0.0, 1.0));
  }

  Widget _rising(double startMs, Widget child) => AnimatedBuilder(
    animation: _controller,
    child: child,
    builder: (context, child) {
      final t = _phase(startMs, _riseMs, _rise);
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: child,
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final username = widget.username;
    return Column(
      children: [
        const Center(child: VerifiedSeal(size: 64)),
        const SizedBox(height: 20),
        _rising(
          500,
          // `max-w-[320px] text-balance`: dos lineas parejas, sin una palabra
          // sola abajo.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Semantics(
              liveRegion: true,
              child: _BalancedText(
                widget.title,
                key: const Key('password_ready_title'),
                style: AppTypography.passwordReadyTitle,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, (icon, label)) in const [
              (LucideIcons.smartphone, 'SeniatApp'),
              (LucideIcons.monitor, 'Portal web'),
            ].indexed)
              _rising(
                620 + index * 120.0,
                _ChannelPill(
                  icon: icon,
                  label: label,
                  check: _controller.drive(
                    _PhaseTween(
                      startMs: 1150 + index * 120.0,
                      totalMs: PasswordReadyView.entrance.inMilliseconds
                          .toDouble(),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (username != null) ...[
          const SizedBox(height: 20),
          _rising(
            900,
            Text.rich(
              key: const Key('password_ready_username'),
              TextSpan(
                text: 'Tu usuario es ',
                children: [
                  TextSpan(
                    text: username,
                    style: AppTypography.passwordReadyUsername,
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: AppTypography.passwordReadyLine,
            ),
          ),
        ],
        if (widget.previousStopsWorking) ...[
          const SizedBox(height: 8),
          _rising(
            1000,
            const Text(
              'Desde ahora entras con esta clave en la app y en el portal web.',
              key: Key('password_ready_previous'),
              textAlign: TextAlign.center,
              style: AppTypography.cardDescription,
            ),
          ),
        ],
      ],
    );
  }
}

/// Avance del check de una pastilla: 350 ms desde [startMs], sobre la linea
/// de tiempo completa.
class _PhaseTween extends Animatable<double> {
  const _PhaseTween({required this.startMs, required this.totalMs});

  final double startMs;
  final double totalMs;

  static const _draw = Cubic(0.65, 0, 0.35, 1);

  @override
  double transform(double t) =>
      _draw.transform(((t * totalMs - startMs) / 350).clamp(0.0, 1.0));
}

/// Pastilla de un canal con su check, que se dibuja al final.
class _ChannelPill extends StatelessWidget {
  const _ChannelPill({
    required this.icon,
    required this.label,
    required this.check,
  });

  final AppIconData icon;
  final String label;
  final Animation<double> check;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const ShapeDecoration(
          color: AppColors.brand50,
          shape: StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: 16, color: AppColors.brand900),
            const SizedBox(width: 6),
            Text(label, style: AppTypography.channelPill),
            const SizedBox(width: 6),
            SizedBox.square(
              dimension: 14,
              child: CustomPaint(painter: _CheckPainter(check)),
            ),
          ],
        ),
      ),
    );
  }
}

/// El check `2.5,7.5 5.75,10.5 11.5,3.75` en una caja de 14, dibujado hasta
/// [progress].
class _CheckPainter extends CustomPainter {
  _CheckPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final value = progress.value;
    if (value <= 0) return;
    final scale = size.width / 14;
    final path = Path()
      ..moveTo(2.5 * scale, 7.5 * scale)
      ..lineTo(5.75 * scale, 10.5 * scale)
      ..lineTo(11.5 * scale, 3.75 * scale);
    final paint = Paint()
      ..color = AppColors.success
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (value >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    final drawn = Path();
    for (final metric in path.computeMetrics()) {
      drawn.addPath(metric.extractPath(0, metric.length * value), Offset.zero);
    }
    canvas.drawPath(drawn, paint);
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Texto centrado con las lineas parejas, como `text-balance` de CSS: busca
/// el ancho mas angosto que conserva la misma cantidad de lineas.
class _BalancedText extends StatelessWidget {
  const _BalancedText(this.text, {required this.style, super.key});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final max = constraints.maxWidth;
        var width = max;
        if (max.isFinite) {
          int linesAt(double w) {
            final painter = TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: direction,
              textScaler: scaler,
            )..layout(maxWidth: w);
            final lines = painter.computeLineMetrics().length;
            painter.dispose();
            return lines;
          }

          final lines = linesAt(max);
          if (lines > 1) {
            var low = max / 2;
            var high = max;
            for (var i = 0; i < 12; i++) {
              final mid = (low + high) / 2;
              if (linesAt(mid) > lines) {
                low = mid;
              } else {
                high = mid;
              }
            }
            width = high.ceilToDouble().clamp(0, max);
          }
        }
        return Center(
          child: SizedBox(
            width: width,
            child: Text(text, textAlign: TextAlign.center, style: style),
          ),
        );
      },
    );
  }
}
