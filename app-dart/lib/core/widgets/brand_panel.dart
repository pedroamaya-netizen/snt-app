import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/widgets/triple_s_mark.dart';

/// Colores de un [BrandPanel]: fondo, luz de la esquina, tres S y sombra.
///
/// [brand] es el `PanelMarca` del kit v3. Desde el 29/11 los avisos del
/// carrusel de Inicio tambien van todos en [brand]: el estatus lo dice la
/// pildora, no el panel.
@immutable
class BrandPanelTone {
  /// Crea un tono.
  const BrandPanelTone({
    required this.background,
    required this.light,
    required this.lightRadii,
    required this.lightStop,
    required this.marks,
    required this.shadow,
    this.backgroundStops,
  });

  /// Azul de marca solido.
  static const brand = BrandPanelTone(
    background: [AppColors.brand900],
    light: Color(0x735C73E5),
    lightRadii: (0.7, 1.2),
    lightStop: 0.7,
    marks: [Color(0xFF2C3679), Color(0xFF3A4590), Color(0xFF4E5BA3)],
    shadow: Color(0xA61A1F53),
  );

  /// Colores del fondo, en degradado a 150 grados. Con uno solo, es solido.
  final List<Color> background;

  /// Paradas de [background]; `null` las reparte parejas.
  final List<double>? backgroundStops;

  /// Color de la luz radial de la esquina superior izquierda.
  final Color light;

  /// Radios de la elipse de la luz, en fraccion del ancho y del alto.
  final (double, double) lightRadii;

  /// Donde la luz termina de apagarse, en fraccion de su radio.
  final double lightStop;

  /// Tonos de las tres S, de atras hacia adelante.
  final List<Color> marks;

  /// Color de la sombra, del tono del panel.
  final Color shadow;
}

/// Panel de marca con la luz y las tres S: el `PanelMarca` del kit v3.
///
/// Lo usan los avisos del carrusel de Inicio y la credencial del RIF. Mide
/// lo que mide [child]; la luz y las S son fondo y no cambian el tamaño.
class BrandPanel extends StatelessWidget {
  /// Crea el panel.
  const BrandPanel({
    required this.child,
    this.tone = BrandPanelTone.brand,
    super.key,
  });

  /// Contenido, en blanco sobre el fondo.
  final Widget child;

  /// Colores del panel.
  final BrandPanelTone tone;

  @override
  Widget build(BuildContext context) {
    final background = tone.background;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: tone.shadow,
            blurRadius: 40,
            spreadRadius: -18,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background.length == 1 ? background.single : null,
            gradient: background.length > 1
                ? _AngledGradient(
                    degrees: 150,
                    colors: background,
                    stops: tone.backgroundStops,
                  )
                : null,
          ),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: _CornerLight(
                      color: tone.light,
                      radii: tone.lightRadii,
                      stop: tone.lightStop,
                    ),
                  ),
                ),
              ),
              // Sin `const`: el assert de TripleSMark lee la lista.
              Positioned(
                right: -96,
                bottom: -64,
                child: TripleSMark(tones: tone.marks, width: 330),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// `linear-gradient(<degrees>deg, ...)` de CSS: el angulo se mide en pixeles
/// y la linea del degradado cruza la caja de esquina a esquina, asi que en una
/// tarjeta ancha se ve igual que en el diseno. `LinearGradient` con
/// `Alignment` lo mediria relativo a la caja y lo torceria.
class _AngledGradient extends Gradient {
  const _AngledGradient({
    required this.degrees,
    required super.colors,
    super.stops,
  });

  final double degrees;

  @override
  Shader createShader(Rect rect, {TextDirection? textDirection}) {
    final angle = degrees * math.pi / 180;
    final direction = Offset(math.sin(angle), -math.cos(angle));
    final half =
        (rect.width * direction.dx.abs() + rect.height * direction.dy.abs()) /
        2;
    return ui.Gradient.linear(
      rect.center - direction * half,
      rect.center + direction * half,
      colors,
      stops,
    );
  }

  @override
  Gradient scale(double factor) => _AngledGradient(
    degrees: degrees,
    colors: [for (final c in colors) Color.lerp(null, c, factor)!],
    stops: stops,
  );

  @override
  Gradient withOpacity(double opacity) => _AngledGradient(
    degrees: degrees,
    colors: [for (final c in colors) c.withValues(alpha: c.a * opacity)],
    stops: stops,
  );
}

/// `radial-gradient(<rx> <ry> at 0% 0%, <color>, transparent <stop>)` de CSS:
/// una elipse con centro en la esquina superior izquierda.
class _CornerLight extends Gradient {
  _CornerLight({
    required Color color,
    required this.radii,
    required this.stop,
  }) : super(colors: [color, color.withValues(alpha: 0)], stops: [0, stop]);

  final (double, double) radii;
  final double stop;

  @override
  Shader createShader(Rect rect, {TextDirection? textDirection}) {
    final (rx, ry) = (radii.$1 * rect.width, radii.$2 * rect.height);
    // Un circulo de radio ry estirado en x hasta rx.
    final matrix = Matrix4.translationValues(rect.left, rect.top, 0)
      ..scaleByDouble(rx / ry, 1, 1, 1);
    return ui.Gradient.radial(
      Offset.zero,
      ry,
      colors,
      stops,
      TileMode.clamp,
      matrix.storage,
    );
  }

  @override
  Gradient scale(double factor) => _CornerLight(
    color: Color.lerp(null, colors.first, factor)!,
    radii: radii,
    stop: stop,
  );

  @override
  Gradient withOpacity(double opacity) => _CornerLight(
    color: colors.first.withValues(alpha: colors.first.a * opacity),
    radii: radii,
    stop: stop,
  );
}
