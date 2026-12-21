import 'package:flutter/material.dart';

/// Cierra el teclado cuando el usuario toca fuera del campo enfocado.
///
/// iOS no ofrece un boton universal para ocultar el teclado. Este contenedor
/// se monta una sola vez en la raiz para que todas las pantallas compartan el
/// mismo comportamiento sin repetir gestos en cada formulario.
class KeyboardDismissArea extends StatelessWidget {
  /// Crea el area que envuelve a la aplicacion.
  const KeyboardDismissArea({required this.child, super.key});

  /// Contenido interactivo de la aplicacion.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
