import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:seniat/core/theme/app_colors.dart';

/// Escenario en perspectiva de la bienvenida: lo que en el diseno son
/// `EnPerspectiva` y `Piso` (`BienvenidaV5.tsx`).
///
/// **Por que capas y no un solo `Transform`.** CSS tiene `preserve-3d`: un
/// hijo con `translateZ` vive dentro del mismo espacio 3D que su padre. Flutter
/// no: cada `Transform` aplana lo que tiene adentro. Para el grosor del
/// telefono (seis capas a distinta profundidad) cada capa lleva la matriz
/// completa —perspectiva, giro, subida y su propia profundidad— y se pintan de
/// atras hacia adelante. Mientras el giro sea chico, el orden de pintado es el
/// mismo que el de profundidad.
///
/// Las matrices son las mismas de CSS, con `m34 = -1/d`: CSS y Flutter
/// proyectan igual si se usan las mismas cuentas, sin importar hacia donde
/// apunte cada uno el eje z.
abstract final class WelcomePerspective {
  /// `perspective: 1400px` del diseno.
  static const distance = 1400.0;

  /// Cuanto gira el objeto por lamina de distancia (16 grados): el giro
  /// acompana un poco al dedo.
  static const followDegrees = 16.0;

  /// Lo que baja un objeto que no esta en su lamina.
  static const riseDistance = 340.0;

  /// Lo que tarda en subir.
  static const rise = Duration(milliseconds: 1100);

  /// Lo que tarda en aparecer mientras sube.
  static const fadeIn = Duration(milliseconds: 450);

  /// Fundido con «reducir movimiento»: no hay viaje, solo esto.
  static const reducedFade = Duration(milliseconds: 200);

  /// `cubic-bezier(0.16, 1, 0.3, 1)`: la subida del telefono.
  static const riseCurve = Cubic(0.16, 1, 0.3, 1);

  /// Matriz de un objeto girado [tilt], con [rise] de subida pendiente,
  /// alrededor del centro de su caja. [local] se aplica al final, dentro del
  /// objeto: la profundidad de una capa, o el viaje de una pieza.
  static Matrix4 matrix(
    WelcomeTilt tilt, {
    double followY = 0,
    double rise = 0,
    double scale = 1,
    Matrix4? local,
  }) {
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, -1 / distance)
      ..rotateX(radians(tilt.x))
      ..rotateY(radians(tilt.y + followY))
      ..rotateZ(radians(tilt.z))
      ..translateByDouble(0, rise, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    if (local != null) matrix.multiply(local);
    return matrix;
  }

  /// Grados a radianes.
  static double radians(double degrees) => degrees * math.pi / 180;
}

/// Giro de un objeto, en grados, como `rotateX/Y/Z` del diseno.
@immutable
class WelcomeTilt {
  /// Crea el giro.
  const WelcomeTilt(this.x, this.y, this.z);

  /// Telefono inclinado hacia la izquierda (laminas 2 y 5).
  static const left = WelcomeTilt(9, -16, 3);

  /// Telefono inclinado hacia la derecha (laminas 1 y 4).
  static const right = WelcomeTilt(9, 16, -3);

  /// Giro alrededor del eje horizontal.
  final double x;

  /// Giro alrededor del eje vertical.
  final double y;

  /// Giro en el plano de la pantalla.
  final double z;
}

/// Transforma una capa de un objeto en perspectiva: [local] es lo que la capa
/// agrega dentro del objeto (su profundidad, su viaje), medido desde el
/// centro de la caja del objeto. Ver [WelcomeLayers].
typedef WelcomeLayerTransform = Widget Function(Matrix4 local, Widget child);

/// Atajos para armar capas.
extension WelcomeLayers on WelcomeLayerTransform {
  /// Capa plana desplazada [z] hacia la camara.
  Widget atDepth(double z, Widget child) =>
      this(Matrix4.translationValues(0, 0, z), child);
}

/// Objeto en perspectiva que sube desde abajo al llegar a su lamina y baja al
/// irse.
///
/// [builder] recibe con que transformar cada capa: el objeto decide sus capas
/// (ver [WelcomePerspective]). [size] es la caja del objeto: su centro es el
/// centro de la perspectiva y de todos los giros, como en CSS.
class WelcomeStage extends StatefulWidget {
  /// Crea el escenario.
  const WelcomeStage({
    required this.page,
    required this.index,
    required this.active,
    required this.tilt,
    required this.size,
    required this.builder,
    super.key,
    this.delay = Duration.zero,
    this.scale = 1,
  });

  /// Progreso continuo del carrusel (0 a 4).
  final ValueListenable<double> page;

  /// Lamina a la que pertenece el objeto.
  final int index;

  /// Si su lamina es la que se ve: sube; si no, baja.
  final bool active;

  /// Giro en reposo.
  final WelcomeTilt tilt;

  /// Caja del objeto, sin escalar.
  final Size size;

  /// Espera antes de subir (la laptop y el telefono de la lamina 3 no llegan
  /// a la vez).
  final Duration delay;

  /// Escala del objeto dentro de su perspectiva (el telefono se ve a 1,18).
  final double scale;

  /// Arma las capas del objeto.
  final Widget Function(BuildContext context, WelcomeLayerTransform layer)
  builder;

  @override
  State<WelcomeStage> createState() => _WelcomeStageState();
}

class _WelcomeStageState extends State<WelcomeStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _arrival;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _arrival = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    final first = _arrival.duration == null;
    _reduced = reduced;
    // La espera va dentro de la misma linea de tiempo y no en un `Timer`:
    // asi un test con `pumpAndSettle` la ve, y cancelarla es parar el
    // controlador.
    _arrival.duration = reduced
        ? WelcomePerspective.reducedFade
        : widget.delay + WelcomePerspective.rise;
    if (first) _sync();
  }

  @override
  void didUpdateWidget(WelcomeStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    if (widget.active) {
      _arrival.forward();
    } else {
      _arrival.reverse();
    }
  }

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  /// Fraccion de la linea de tiempo donde termina la espera.
  double get _start {
    final total = _arrival.duration!.inMicroseconds;
    return total == 0 ? 0 : widget.delay.inMicroseconds / total;
  }

  double get _riseProgress => _reduced
      ? 1
      : Interval(
          _start,
          1,
          curve: WelcomePerspective.riseCurve,
        ).transform(_arrival.value);

  double get _opacity {
    if (_reduced) return Curves.easeOut.transform(_arrival.value);
    final total = _arrival.duration!.inMicroseconds;
    final end =
        (widget.delay + WelcomePerspective.fadeIn).inMicroseconds / total;
    return Interval(
      _start,
      end.clamp(_start, 1),
      curve: Curves.easeOut,
    ).transform(_arrival.value);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_arrival, widget.page]),
    builder: (context, _) {
      final rise = WelcomePerspective.riseDistance * (1 - _riseProgress);
      final followY =
          -(widget.page.value - widget.index) *
          WelcomePerspective.followDegrees;
      Widget layer(Matrix4 local, Widget child) => Transform(
        alignment: Alignment.center,
        transform: WelcomePerspective.matrix(
          widget.tilt,
          followY: followY,
          rise: rise,
          scale: widget.scale,
          local: local,
        ),
        child: child,
      );
      return Opacity(
        opacity: _opacity.clamp(0, 1),
        child: SizedBox.fromSize(
          size: widget.size,
          child: widget.builder(context, layer),
        ),
      );
    },
  );
}

/// Sombra en el piso, que crece cuando el objeto llega.
class WelcomeFloor extends StatefulWidget {
  /// Crea la sombra.
  const WelcomeFloor({
    required this.active,
    super.key,
    this.width = 230,
    this.opacity = 0.34,
  });

  /// Si el objeto esta en su lamina.
  final bool active;

  /// Ancho de la elipse.
  final double width;

  /// Opacidad con el objeto en su lugar.
  final double opacity;

  /// Alto de la elipse.
  static const height = 26.0;

  /// Desenfoque de la elipse.
  static const blur = 14.0;

  @override
  State<WelcomeFloor> createState() => _WelcomeFloorState();
}

class _WelcomeFloorState extends State<WelcomeFloor>
    with SingleTickerProviderStateMixin {
  /// Llega un poco despues que el objeto.
  static const _delay = Duration(milliseconds: 250);
  static const _fade = Duration(milliseconds: 900);

  late final AnimationController _arrival = AnimationController(
    vsync: this,
    duration: _delay + WelcomePerspective.rise,
  );
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final first = !_initialized;
    _initialized = true;
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) _arrival.duration = WelcomePerspective.reducedFade;
    if (first) _sync();
  }

  bool _initialized = false;

  @override
  void didUpdateWidget(WelcomeFloor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() => widget.active ? _arrival.forward() : _arrival.reverse();

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _arrival,
    builder: (context, child) {
      final total = (_delay + WelcomePerspective.rise).inMicroseconds;
      final start = _delay.inMicroseconds / total;
      final double spread;
      final double fade;
      if (_reduced) {
        spread = 1;
        fade = _arrival.value;
      } else {
        spread = Interval(
          start,
          1,
          curve: WelcomePerspective.riseCurve,
        ).transform(_arrival.value);
        fade = Interval(
          start,
          (_delay + _fade).inMicroseconds / total,
          curve: Curves.easeOut,
        ).transform(_arrival.value);
      }
      return Opacity(
        opacity: (fade * widget.opacity).clamp(0, 1),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(0.4 + 0.6 * spread, 1, 1),
          child: child,
        ),
      );
    },
    child: ImageFiltered(
      imageFilter: ui.ImageFilter.blur(
        sigmaX: WelcomeFloor.blur,
        sigmaY: WelcomeFloor.blur,
      ),
      child: Container(
        width: widget.width,
        height: WelcomeFloor.height,
        decoration: const ShapeDecoration(
          color: AppColors.welcomeFloor,
          shape: OvalBorder(),
        ),
      ),
    ),
  );
}
