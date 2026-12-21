import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Enlace de texto: el `Enlace` del kit v3 (14, semibold, azul de marca, sin
/// subrayado).
///
/// Se usa para acciones secundarias que no merecen un boton: "Necesito ayuda
/// para entrar", "Reenviar", etc. Garantiza un area tactil de 44px de
/// alto aunque el texto sea chico, que es el minimo recomendado y algo que un
/// `GestureDetector` sobre un `Text` no cumple.
class AppTextLink extends StatelessWidget {
  /// Enlace de tamano normal.
  const AppTextLink({
    required this.label,
    required this.onPressed,
    super.key,
    this.contentAlignment = Alignment.center,
    this.icon,
  }) : _isStrong = false;

  /// Enlace en el tono principal, casi negro (`tono="principal"`).
  const AppTextLink.strong({
    required this.label,
    required this.onPressed,
    super.key,
    this.contentAlignment = Alignment.center,
  }) : _isStrong = true,
       icon = null;

  /// Texto del enlace.
  final String label;

  /// Icono de 16 antes del texto, como "Descargar" o "Compartir".
  final AppIconData? icon;

  /// Accion.
  final VoidCallback? onPressed;

  /// Posicion visual del texto dentro del area tactil.
  final AlignmentGeometry contentAlignment;

  final bool _isStrong;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSizes.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          // widthFactor: 1 es lo que hace que el enlace mida lo que mide su
          // texto. Un `Center` pelado se expande a todo el ancho disponible, y
          // entonces tres enlaces en fila ocupan una linea cada uno.
          child: Align(
            alignment: contentAlignment,
            widthFactor: 1,
            child: _content(),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final style = _isStrong ? AppTypography.linkStrong : AppTypography.link;
    final text = Text(label, style: style, textAlign: TextAlign.center);
    final icon = this.icon;
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 16, color: style.color),
        const SizedBox(width: 6),
        Flexible(child: text),
      ],
    );
  }
}
