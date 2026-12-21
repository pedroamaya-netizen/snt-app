import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:seniat/core/theme/app_icon_data.dart';

/// Pinta un icono de `LucideIcons`. Es el reemplazo de `Icon` en toda la app.
///
/// Se comporta como `Icon`: sin [size] ni [color] toma los del `IconTheme`
/// que lo rodea, asi que dentro de un boton o de una fila de lista hereda lo
/// que corresponde sin configurarlo.
///
/// [strokeWidth] es el grosor del trazo en unidades del icono (de 24). Lucide
/// usa 2; el diseno lo baja a 1,7 o 1,8 en los iconos grandes y lo sube a 2,1
/// en la pestana activa de la barra inferior.
class AppIcon extends StatelessWidget {
  /// Crea el icono.
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  });

  /// Icono a pintar.
  final AppIconData icon;

  /// Lado del icono. Por defecto, el del `IconTheme` (24 si no hay).
  final double? size;

  /// Color del trazo. Por defecto, el del `IconTheme`.
  final Color? color;

  /// Grosor del trazo, en unidades de la grilla de 24.
  final double strokeWidth;

  /// Lo que anuncia el lector de pantalla. Sin etiqueta el icono es
  /// decorativo y queda fuera de la semantica, como `Icon`.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    final base = color ?? theme.color ?? Colors.black;
    // Como `Icon`: la opacidad del tema se suma a la del color.
    final ink = base.withValues(alpha: base.a * (theme.opacity ?? 1));

    // Caja del tamaño pedido con el dibujo centrado adentro, como `Icon`: si
    // el padre impone un tamaño (el `prefixIcon` de un campo pide 48), la
    // caja crece pero el icono no se estira.
    final picture = SizedBox.square(
      dimension: side,
      child: Center(
        child: SvgPicture.string(
          icon.svg(strokeWidth),
          width: side,
          height: side,
          colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
          excludeFromSemantics: true,
        ),
      ),
    );

    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: picture);
    return Semantics(label: label, image: true, child: picture);
  }
}
