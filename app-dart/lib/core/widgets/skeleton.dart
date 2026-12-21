import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';

/// Esqueleto de carga: la forma de lo que viene, mientras viene.
///
/// Reemplaza a un cargador cuando el contenido tiene una forma conocida (el
/// Inicio, el carrusel): al llegar los datos ocupan el mismo lugar y la
/// pantalla no salta. Los bloques ([SkeletonBlock]) laten juntos, porque el
/// latido lo da este widget y no cada bloque.
///
/// Para el lector de pantalla es un solo «Cargando», no una lista de cajas
/// vacias. Con las animaciones reducidas del sistema no late.
class Skeleton extends StatefulWidget {
  /// Envuelve los bloques de [child].
  const Skeleton({required this.child, super.key, this.label = 'Cargando'});

  /// Los bloques, con la forma del contenido.
  final Widget child;

  /// Lo que anuncia el lector de pantalla.
  final String label;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  /// Un latido completo (claro → oscuro → claro) dura el doble.
  static const _beat = Duration(milliseconds: 900);

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: _beat,
    lowerBound: 0.55,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label,
      liveRegion: true,
      child: ExcludeSemantics(
        child: FadeTransition(opacity: _pulse, child: widget.child),
      ),
    );
  }
}

/// Un bloque gris de un [Skeleton]: una linea de texto, un icono, un boton.
class SkeletonBlock extends StatelessWidget {
  /// Bloque de [height] de alto. Sin [width] ocupa todo el ancho.
  const SkeletonBlock({
    required this.height,
    super.key,
    this.width,
    this.radius = AppRadius.sm,
    this.color = AppColors.neutral200,
  });

  /// Bloque redondo de [size] de lado, como un avatar o un boton circular.
  const SkeletonBlock.circle({required double size, super.key})
    : height = size,
      width = size,
      radius = AppRadius.pill,
      color = AppColors.neutral200;

  /// Alto.
  final double height;

  /// Ancho, o `null` para todo el disponible.
  final double? width;

  /// Radio de las esquinas.
  final double radius;

  /// Color de relleno.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// Una linea de texto de un [Skeleton]: alto de la linea de [style] y una
/// barra mas fina centrada, como se ve el texto real.
class SkeletonLine extends StatelessWidget {
  /// Linea de [fraction] del ancho disponible, con la altura de [style].
  const SkeletonLine({
    required this.style,
    super.key,
    this.fraction = 1,
    this.maxWidth = double.infinity,
  });

  /// Estilo del texto que reemplaza: da la altura de la linea.
  final TextStyle style;

  /// Fraccion del ancho disponible que ocupa.
  final double fraction;

  /// Ancho maximo, para que una linea no pase de lo que mide el texto real.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final fontSize = style.fontSize ?? 14;
    final lineHeight = fontSize * (style.height ?? 1.2);
    final scaled = MediaQuery.textScalerOf(context).scale(lineHeight);
    return SizedBox(
      height: scaled,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SkeletonBlock(
              height: MediaQuery.textScalerOf(context).scale(fontSize * 0.8),
              radius: AppRadius.sm / 2,
            ),
          ),
        ),
      ),
    );
  }
}
