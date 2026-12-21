import 'package:flutter/foundation.dart';

/// Un icono de la app: el dibujo de un icono Lucide en SVG.
///
/// Los iconos no son una fuente sino el SVG de la version exacta del diseno
/// (ver `tool/lucide_icons.py`), para que se vean igual que en el prototipo.
/// Las constantes estan en `LucideIcons` y se pintan con `AppIcon`.
@immutable
class AppIconData {
  /// Crea el icono a partir de su nombre y del contenido del `<svg>`.
  const AppIconData(this.name, this.body);

  /// Nombre del icono en Lucide (`circle-check`). Sirve para los tests y
  /// para encontrarlo en lucide.dev.
  final String name;

  /// Elementos del icono, sin el `<svg>` que los envuelve.
  final String body;

  /// El SVG completo con el trazo pedido.
  ///
  /// Va en negro porque el color lo pone `AppIcon` con un filtro: asi el mismo
  /// SVG sirve para cualquier color sin volver a interpretarlo.
  String svg(double strokeWidth) =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
      'fill="none" stroke="#000" stroke-width="$strokeWidth" '
      'stroke-linecap="round" stroke-linejoin="round" color="#000">'
      '$body</svg>';

  @override
  bool operator ==(Object other) => other is AppIconData && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'AppIconData($name)';
}
