import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_devices.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_stage.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_timeline.dart';

/// Campo de contrasena que se va llenando al frente (`Tecleo` del diseno).
/// Las medidas van en px de la captura (390 de ancho).
@immutable
class WelcomeTyping {
  /// Crea el tecleo.
  const WelcomeTyping({
    required this.field,
    required this.dots,
    required this.cover,
    required this.count,
  });

  /// El campo: se enfoca mientras la pieza esta al frente.
  final Rect field;

  /// Centro del primer punto.
  final Offset dots;

  /// Lo que tapa los puntos de la captura para dibujarlos de nuevo.
  final Rect cover;

  /// Cuantos puntos, como en la app.
  final int count;
}

/// Una pieza de la pantalla: un recorte de la misma captura que sale al
/// frente, se lee y vuelve a su lugar (`PiezaDef` del diseno).
@immutable
class WelcomePiece {
  /// Crea la pieza.
  const WelcomePiece({
    required this.crop,
    required this.front,
    this.radius = 14,
    this.scale,
    this.typing,
  });

  /// Recorte de la captura, en px de 390 de ancho.
  final Rect crop;

  /// Donde se lee, en px del telefono (196 x 404).
  final Offset front;

  /// Radio del recorte, en px de la captura.
  final double radius;

  /// Tamano al frente (1 = el de la app). Por defecto, lo que entre en 280.
  final double? scale;

  /// La clave que se escribe (lamina 3).
  final WelcomeTyping? typing;
}

/// Tono del icono de una ficha.
enum WelcomeChipTone {
  /// Azul de marca.
  brand,

  /// Verde: algo que salio bien.
  green,
}

/// Una ficha: un mensaje que flota alrededor del telefono (`FichaDef`).
@immutable
class WelcomeChip {
  /// Crea la ficha.
  const WelcomeChip({
    required this.front,
    required this.icon,
    required this.top,
    required this.bottom,
    this.tone = WelcomeChipTone.brand,
  });

  /// Donde flota, en px del telefono (puede salirse a los lados).
  final Offset front;

  /// Icono.
  final AppIconData icon;

  /// Linea de arriba.
  final String top;

  /// Linea de abajo, en negrita.
  final String bottom;

  /// Tono del icono.
  final WelcomeChipTone tone;
}

const double _escala = WelcomePhoneGeometry.captureScale;
const double _border = WelcomePhoneGeometry.border;
const Size _phone = WelcomePhoneGeometry.size;

/// Alto visible de la pantalla, en px de la captura: lo que pasa de ahi
/// queda cortado en el telefono.
const double _visibleHeight =
    (404 - 2 * WelcomePhoneGeometry.border) / WelcomePhoneGeometry.captureScale;

/// Radio de las esquinas de la pantalla, en px de la captura.
const double _screenRadius =
    WelcomePhoneGeometry.screenRadius / WelcomePhoneGeometry.captureScale;

/// Lo que sale hacia la camara una pieza al frente y una ficha.
const _pieceDepth = 170.0;
const _chipDepth = 190.0;

/// Centro de la pieza en la pantalla, en px del telefono.
Offset _onScreen(Rect crop) => Offset(
  _border + crop.center.dx * _escala,
  _border + crop.center.dy * _escala,
);

/// Lo que la pieza sobra por debajo del borde de la pantalla.
double _overflow(Rect crop) => math.max(0, crop.bottom - _visibleHeight);

/// Viaje de una pieza: de su lugar en la pantalla ([travel] 0) a donde se lee
/// ([travel] 1), cancelando el giro del telefono. Los mismos pasos que el
/// `transform` del diseno, interpolados uno por uno como hace CSS.
Matrix4 welcomePieceMatrix(
  WelcomePiece piece, {
  required WelcomeTilt tilt,
  required double view,
  required double travel,
  double lift = 0,
  double landingScale = 1,
}) {
  final at = _onScreen(piece.crop);
  final readScale = (piece.scale ?? math.min(1, 280 / piece.crop.width)) / view;
  final scale = _escala + (readScale - _escala) * travel;
  double r(double degrees) => WelcomePerspective.radians(-degrees * travel);
  return Matrix4.translationValues(
      at.dx - _phone.width / 2 + (piece.front.dx - at.dx) * travel,
      at.dy - _phone.height / 2 + (piece.front.dy - at.dy) * travel,
      0,
    )
    ..rotateZ(r(tilt.z))
    ..rotateY(r(tilt.y))
    ..rotateX(r(tilt.x))
    ..translateByDouble(0, 0, 1 + (_pieceDepth - 1) * travel, 1)
    ..scaleByDouble(scale, scale, 1, 1)
    ..translateByDouble(0, lift, 0, 1)
    ..scaleByDouble(landingScale, landingScale, 1, 1);
}

/// Ficha flotando en su lugar, de frente a la camara.
Matrix4 welcomeChipMatrix(
  WelcomeChip chip, {
  required WelcomeTilt tilt,
  required double view,
  double rise = 0,
  double lift = 0,
}) {
  double r(double degrees) => WelcomePerspective.radians(-degrees);
  return Matrix4.translationValues(
      chip.front.dx - _phone.width / 2,
      chip.front.dy + rise - _phone.height / 2,
      _chipDepth,
    )
    ..rotateZ(r(tilt.z))
    ..rotateY(r(tilt.y))
    ..rotateX(r(tilt.x))
    ..scaleByDouble(1 / view, 1 / view, 1, 1)
    ..translateByDouble(0, lift, 0, 1);
}

/// Desplazamiento de `bv-flota-leve`: sube 3 px y vuelve cada 2,4 s.
double welcomeFloat(double seconds) {
  final phase = (seconds / 2.4) % 1;
  return -3 * math.pow(math.sin(math.pi * phase), 2).toDouble();
}

/// Centra [child] en la caja del objeto, sin ajustarlo a ella: las capas se
/// transforman alrededor de ese centro.
Widget welcomeCentered(Widget child) => Center(
  child: OverflowBox(
    maxWidth: double.infinity,
    maxHeight: double.infinity,
    child: child,
  ),
);

/// Huecos que dejan en la pantalla las piezas que estan afuera. Van dentro
/// de la pantalla, asi sus esquinas las recorta la propia pantalla.
class WelcomeHoles extends StatelessWidget {
  /// Crea los huecos.
  const WelcomeHoles({required this.pieces, required this.frames, super.key});

  /// Las piezas del telefono.
  final List<WelcomePiece> pieces;

  /// Como esta cada una.
  final List<WelcomePieceFrame> frames;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      for (var k = 0; k < pieces.length; k++)
        if (frames[k].hole > 0)
          Positioned(
            left: pieces[k].crop.left * _escala,
            top: pieces[k].crop.top * _escala,
            width: pieces[k].crop.width * _escala,
            height: pieces[k].crop.height * _escala,
            child: Opacity(
              opacity: frames[k].hole,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.welcomeHole,
                  border: Border.all(
                    color: AppColors.welcomeHoleEdge,
                    width: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(
                    pieces[k].radius * _escala,
                  ),
                ),
              ),
            ),
          ),
    ],
  );
}

/// El recorte de la captura que forma una pieza, con su sombra, su destello
/// y, en la lamina 3, la clave que se escribe.
class WelcomePieceView extends StatelessWidget {
  /// Crea la pieza.
  const WelcomePieceView({
    required this.piece,
    required this.image,
    required this.frame,
    required this.reduced,
    super.key,
  });

  /// La pieza.
  final WelcomePiece piece;

  /// La captura de la que sale.
  final String image;

  /// Como esta.
  final WelcomePieceFrame frame;

  /// Con «reducir movimiento» la clave aparece escrita.
  final bool reduced;

  @override
  Widget build(BuildContext context) {
    final crop = piece.crop;
    final radius = BorderRadius.circular(piece.radius);
    Widget view = Container(
      width: crop.width,
      height: crop.height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          for (final shadow in AppColors.welcomePieceShadow)
            shadow.copyWith(
              color: shadow.color.withValues(
                alpha: shadow.color.a * frame.shadow,
              ),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -crop.left,
              top: -crop.top,
              width: WelcomePhoneGeometry.captureWidth,
              child: Image.asset(
                image,
                fit: BoxFit.fitWidth,
                excludeFromSemantics: true,
              ),
            ),
            if (piece.typing case final typing?)
              _Typing(typing: typing, crop: crop, frame: frame, full: reduced),
            if (frame.flash > 0)
              Positioned.fill(
                child: Opacity(
                  opacity: frame.flash,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(colors: AppColors.welcomeFlash),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final overflow = _overflow(crop);
    if (overflow > 0 && frame.clip > 0) {
      view = ClipPath(
        clipper: _ScreenEdgeClipper(crop: crop, progress: frame.clip),
        child: view,
      );
    }
    return Opacity(opacity: frame.opacity, child: view);
  }
}

/// Recorta una pieza contra el borde de abajo de la pantalla, con sus
/// esquinas redondeadas, a medida que vuelve. Interpola el `clip-path` del
/// diseno: de 60 px de margen a todos los lados hasta el borde exacto.
class _ScreenEdgeClipper extends CustomClipper<Path> {
  const _ScreenEdgeClipper({required this.crop, required this.progress});

  final Rect crop;
  final double progress;

  @override
  Path getClip(Size size) {
    double lerp(double a, double b) => a + (b - a) * progress;
    final left = lerp(-60, -crop.left);
    final right = lerp(
      size.width + 60,
      WelcomePhoneGeometry.captureWidth - crop.left,
    );
    final bottom = lerp(size.height + 60, size.height - _overflow(crop));
    final corner = Radius.circular(_screenRadius * progress);
    return Path()..addRRect(
      RRect.fromLTRBAndCorners(
        left,
        -60,
        right,
        bottom,
        bottomLeft: corner,
        bottomRight: corner,
      ),
    );
  }

  @override
  bool shouldReclip(_ScreenEdgeClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.crop != crop;
}

/// La clave que se escribe punto por punto con el campo enfocado y el
/// cursor. Pegada, queda llena como en la app.
class _Typing extends StatelessWidget {
  const _Typing({
    required this.typing,
    required this.crop,
    required this.frame,
    required this.full,
  });

  final WelcomeTyping typing;
  final Rect crop;
  final WelcomePieceFrame frame;
  final bool full;

  /// Distancia entre puntos y su diametro, medidos en la captura.
  static const _step = 4.88;
  static const _dot = 3.2;

  @override
  Widget build(BuildContext context) {
    final focused = frame.state == WelcomePieceState.front;
    final written = switch (frame.state) {
      WelcomePieceState.hidden => 0,
      _ when full => typing.count,
      WelcomePieceState.front => WelcomeTimeline.typed(
        frame.sinceFront,
        typing.count,
      ),
      _ => typing.count,
    };
    final origin = crop.topLeft;
    final cover = typing.cover.shift(-origin);
    final field = typing.field.shift(-origin);
    final dots = typing.dots - origin;
    // Parpadeo de 1 s: visible la primera mitad.
    final cursorOn = (frame.sinceFront % 1000) < 500;
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: cover,
            child: const ColoredBox(color: AppColors.surfaceWhite),
          ),
          for (var k = 0; k < written; k++)
            Positioned(
              left: dots.dx + k * _step - _dot / 2,
              top: dots.dy - _dot / 2,
              width: _dot,
              height: _dot,
              child: const DecoratedBox(
                decoration: ShapeDecoration(
                  color: AppColors.welcomeTitle,
                  shape: CircleBorder(),
                ),
              ),
            ),
          if (focused && written < typing.count && cursorOn)
            Positioned(
              left: dots.dx + written * _step - 1,
              top: dots.dy - 8,
              width: 1.5,
              height: 16,
              child: const ColoredBox(color: AppColors.brand900),
            ),
          if (focused)
            Positioned.fromRect(
              rect: field,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.brand900, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.welcomeFieldRing,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Una ficha: icono en su circulo y dos lineas.
class WelcomeChipView extends StatelessWidget {
  /// Crea la ficha.
  const WelcomeChipView({required this.chip, super.key});

  /// La ficha.
  final WelcomeChip chip;

  @override
  Widget build(BuildContext context) {
    final green = chip.tone == WelcomeChipTone.green;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.welcomeChipBorder),
        boxShadow: AppColors.welcomeChipShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: ShapeDecoration(
              color: green ? AppColors.green50 : AppColors.brand50,
              shape: const CircleBorder(),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              chip.icon,
              size: 18,
              color: green ? AppColors.green700 : AppColors.brand900,
            ),
          ),
          const SizedBox(width: 10),
          // Parte del dibujo: no crece con el texto del sistema.
          MediaQuery.withNoTextScaling(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chip.top,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTypography.welcomeChipTop,
                ),
                Text(
                  chip.bottom,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTypography.welcomeChipBottom,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
