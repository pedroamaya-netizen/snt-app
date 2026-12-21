import 'package:flutter/widgets.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_stage.dart';

/// Medidas del telefono dibujado, en px del diseno (`TEL`, `BORDE`).
///
/// Son geometria de una ilustracion, no de la interfaz: por eso viven aca y
/// no en `AppSpacing`/`AppRadius`. Las capturas de la app miden 390 de ancho y
/// se reducen a la pantalla del telefono con [captureScale].
abstract final class WelcomePhoneGeometry {
  /// Caja del telefono.
  static const size = Size(196, 404);

  /// Marco de titanio.
  static const frame = 2.5;

  /// Bisel negro entre el marco y la pantalla.
  static const bezel = 6.0;

  /// Marco mas bisel: donde empieza la pantalla.
  static const double border = frame + bezel;

  /// Ancho de la pantalla.
  static const double screenWidth = 196 - 2 * border;

  /// Ancho de las capturas de la app, en px logicos.
  static const captureWidth = 390.0;

  /// Escala de una captura dentro de la pantalla.
  static const double captureScale = screenWidth / captureWidth;

  /// Radio del cuerpo.
  static const bodyRadius = 30.0;

  /// Radio del bisel.
  static const bezelRadius = 27.5;

  /// Radio de la pantalla.
  static const screenRadius = 22.0;

  /// Profundidad de las capas del canto: las mas lejanas, oscuras.
  static const edgeDepths = [11.0, 9.0, 7.0, 5.0, 3.0, 1.5];

  /// A partir de esta profundidad la capa es la oscura.
  static const farEdgeFrom = 6.0;
}

/// Telefono en perspectiva con una captura real de la app: canto de titanio
/// con grosor, isla dinamica, botones laterales y reflejo del vidrio.
class WelcomePhone extends StatelessWidget {
  /// Crea el telefono.
  const WelcomePhone({
    required this.layer,
    required this.image,
    super.key,
    this.lightStatusBar = false,
    this.screenOverlay,
    this.above = const [],
  });

  /// Transforma cada capa (ver [WelcomeStage]).
  final WelcomeLayerTransform layer;

  /// Captura de la app (asset).
  final String image;

  /// Barra de estado en blanco, para las capturas con encabezado azul.
  final bool lightStatusBar;

  /// Lo que se pinta sobre la captura, recortado por la pantalla: los
  /// huecos que dejan las piezas. En coordenadas de la pantalla.
  final Widget? screenOverlay;

  /// Capas por delante del telefono, ya transformadas con el mismo
  /// [layer]: las piezas y las fichas.
  final List<Widget> above;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      for (final depth in WelcomePhoneGeometry.edgeDepths)
        Positioned.fill(
          child: layer.atDepth(
            -depth,
            _EdgeLayer(far: depth > WelcomePhoneGeometry.farEdgeFrom),
          ),
        ),
      Positioned.fill(
        child: layer.atDepth(
          0,
          _PhoneBody(
            image: image,
            lightStatusBar: lightStatusBar,
            overlay: screenOverlay,
          ),
        ),
      ),
      for (final layer in above) Positioned.fill(child: layer),
    ],
  );
}

/// Una de las capas que forman el canto del telefono.
class _EdgeLayer extends StatelessWidget {
  const _EdgeLayer({required this.far});

  final bool far;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(WelcomePhoneGeometry.bodyRadius),
      color: far ? AppColors.welcomeEdgeFar : null,
      gradient: far
          ? null
          : const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: AppColors.welcomeEdgeNear,
              stops: [0, 0.55, 1],
            ),
    ),
  );
}

const _titanium = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: AppColors.welcomeTitanium,
  stops: [0, 0.2, 0.5, 0.78, 1],
);

/// Frente del telefono: marco, bisel, pantalla y botones.
class _PhoneBody extends StatelessWidget {
  const _PhoneBody({
    required this.image,
    required this.lightStatusBar,
    this.overlay,
  });

  final String image;
  final bool lightStatusBar;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: Container(
          padding: const EdgeInsets.all(WelcomePhoneGeometry.frame),
          decoration: BoxDecoration(
            gradient: _titanium,
            borderRadius: BorderRadius.circular(
              WelcomePhoneGeometry.bodyRadius,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(WelcomePhoneGeometry.bezel),
            decoration: BoxDecoration(
              color: AppColors.welcomeGlass,
              borderRadius: BorderRadius.circular(
                WelcomePhoneGeometry.bezelRadius,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                WelcomePhoneGeometry.screenRadius,
              ),
              child: ColoredBox(
                color: AppColors.surfaceWhite,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      image,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      excludeFromSemantics: true,
                    ),
                    ?overlay,
                    _StatusBar(light: lightStatusBar),
                    // Isla dinamica.
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        margin: const EdgeInsets.only(top: 6),
                        width: 52,
                        height: 15,
                        decoration: const ShapeDecoration(
                          color: AppColors.welcomeGlass,
                          shape: StadiumBorder(),
                        ),
                      ),
                    ),
                    // Reflejo del vidrio.
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(-0.88, -0.47),
                          end: Alignment(0.88, 0.47),
                          colors: AppColors.welcomeGlassGlare,
                          stops: [0, 0.24, 0.38],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      // Botones laterales: silencio, volumen y encendido.
      const _SideButton(left: true, top: 74, height: 18),
      const _SideButton(left: true, top: 104, height: 36),
      const _SideButton(left: true, top: 148, height: 36),
      const _SideButton(left: false, top: 118, height: 56),
    ],
  );
}

/// Boton lateral que asoma del canto.
class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.left,
    required this.top,
    required this.height,
  });

  final bool left;
  final double top;
  final double height;

  static const _width = 3.0;
  static const _out = -2.5;
  static const _radius = Radius.circular(2);

  @override
  Widget build(BuildContext context) => Positioned(
    left: left ? _out : null,
    right: left ? null : _out,
    top: top,
    width: _width,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: _titanium,
        borderRadius: left
            ? const BorderRadius.horizontal(left: _radius)
            : const BorderRadius.horizontal(right: _radius),
      ),
    ),
  );
}

/// Barra de estado del telefono, sobre la captura: hora, senal, wifi y
/// bateria.
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.light});

  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light ? AppColors.textOnDark : AppColors.welcomeTitle;
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        height: 21,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 2, 15, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // La hora es parte del dibujo: no crece con el texto del
              // sistema.
              Text(
                '9:41',
                textScaler: TextScaler.noScaling,
                style: AppTypography.welcomeStatusBar.copyWith(color: color),
              ),
              CustomPaint(
                size: const Size(39, 7),
                painter: _StatusIconsPainter(color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Senal, wifi y bateria, con las medidas de los SVG del diseno.
class _StatusIconsPainter extends CustomPainter {
  const _StatusIconsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    // Senal: cuatro barras de 1,6 de ancho.
    const bars = [(0.0, 4.0, 2.0), (2.6, 3.0, 3.0), (5.2, 1.6, 4.4)];
    for (final (x, y, h) in [...bars, (7.8, 0.0, 6.0)]) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          x,
          y + 0.5,
          x + 1.6,
          y + h + 0.5,
          const Radius.circular(0.4),
        ),
        fill,
      );
    }
    // Wifi: dos arcos y un punto.
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas
      ..save()
      ..translate(13, 0.5)
      ..drawPath(
        Path()
          ..moveTo(1, 2.2)
          ..arcToPoint(const Offset(8, 2.2), radius: const Radius.circular(5)),
        stroke,
      )
      ..drawPath(
        Path()
          ..moveTo(2.6, 3.7)
          ..arcToPoint(
            const Offset(6.4, 3.7),
            radius: const Radius.circular(2.7),
          ),
        stroke,
      )
      ..drawCircle(const Offset(4.5, 5.2), 0.5, fill)
      ..restore();
    // Bateria: contorno al 45 %, carga llena y el borne.
    final faded = Paint()..color = color.withValues(alpha: 0.45);
    canvas
      ..save()
      ..translate(25, 0)
      ..drawRRect(
        RRect.fromLTRBR(0.5, 0.5, 12, 6.5, const Radius.circular(1.8)),
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke,
      )
      ..drawRRect(
        RRect.fromLTRBR(1.6, 1.6, 10.2, 5.4, const Radius.circular(1)),
        fill,
      )
      ..drawRRect(
        RRect.fromLTRBR(12.6, 2.3, 13.6, 4.7, const Radius.circular(0.4)),
        faded,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_StatusIconsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Medidas de la laptop dibujada, en px del diseno.
abstract final class WelcomeLaptopGeometry {
  /// Ancho de la tapa.
  static const lidWidth = 330.0;

  /// Alto de la tapa.
  static const lidHeight = 214.0;

  /// Lo que la base sobresale de la tapa, entre los dos lados.
  static const baseOverhang = 44.0;

  /// Alto de la bisagra.
  static const hingeHeight = 3.0;

  /// Alto de la base.
  static const baseHeight = 11.0;

  /// Caja completa de la laptop.
  static const size = Size(
    lidWidth + baseOverhang,
    lidHeight + hingeHeight + baseHeight,
  );
}

/// Laptop como en las fotos de producto, con la captura real del portal web.
/// Es un solo plano: no tiene grosor que dibujar en capas.
class WelcomeLaptop extends StatelessWidget {
  /// Crea la laptop.
  const WelcomeLaptop({required this.image, super.key});

  /// Captura del portal (asset).
  final String image;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: WelcomeLaptopGeometry.lidWidth,
        height: WelcomeLaptopGeometry.lidHeight,
        padding: const EdgeInsets.all(1.5),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.welcomeLaptopLid,
          ),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(14),
            bottom: Radius.circular(3),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 9, 6, 6),
          decoration: const BoxDecoration(
            color: AppColors.welcomeLaptopBezel,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(12.5),
              bottom: Radius.circular(2),
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Camara.
              Positioned(
                top: -5.5,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const ShapeDecoration(
                      color: AppColors.welcomeLaptopCamera,
                      shape: CircleBorder(
                        side: BorderSide(
                          color: AppColors.welcomeLaptopCameraRing,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: ColoredBox(
                    color: AppColors.surfaceWhite,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          image,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          excludeFromSemantics: true,
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(-0.9, -0.42),
                              end: Alignment(0.9, 0.42),
                              colors: AppColors.welcomeScreenGlare,
                              stops: [0, 0.28, 0.42],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      Container(
        width: WelcomeLaptopGeometry.lidWidth - 6,
        height: WelcomeLaptopGeometry.hingeHeight,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.welcomeLaptopHinge,
          ),
        ),
      ),
      Container(
        width: WelcomeLaptopGeometry.size.width,
        height: WelcomeLaptopGeometry.baseHeight,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.welcomeLaptopBase,
            stops: [0, 0.45, 1],
          ),
          border: Border(top: BorderSide(color: AppColors.surfaceWhite)),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(2),
            bottom: Radius.circular(12),
          ),
        ),
        alignment: Alignment.topCenter,
        child: Container(
          width: 58,
          height: 4,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppColors.welcomeLaptopNotch,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(5)),
          ),
        ),
      ),
    ],
  );
}
