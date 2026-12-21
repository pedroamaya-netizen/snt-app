import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';

/// Como se acomodan las acciones de una [BottomActionBar].
enum BottomActionLayout {
  /// Una debajo de la otra, cada una a todo el ancho.
  stacked,

  /// Lado a lado, de igual ancho.
  side,
}

/// Barra de acciones fija al pie de la pantalla.
///
/// Doce pantallas del flujo dejan su accion principal siempre visible, por
/// encima del contenido que scrollea. Eso importa mas de lo que parece: en el
/// formulario de domicilio, que es largo, un boton al final del scroll obliga a
/// recorrer catorce campos para descubrir como seguir.
///
/// Incluye el `SafeArea` inferior, asi que el boton no queda debajo de la barra
/// de gestos de iOS ni de la de navegacion de Android.
///
/// Es el pie del prototipo: blanco, con un borde arriba y una sombra suave
/// hacia el contenido, para que se lea fijo mientras lo de arriba se desplaza.
class BottomActionBar extends StatelessWidget {
  /// Crea la barra.
  ///
  /// Con [BottomActionLayout.side] el orden es el del diseno: la accion de
  /// menor peso a la izquierda ("Reemplazar", "Repetir captura") y la que
  /// avanza a la derecha.
  const BottomActionBar({
    required this.children,
    super.key,
    this.layout = BottomActionLayout.stacked,
  });

  /// Acciones a mostrar, en orden.
  final List<Widget> children;

  /// Disposicion de las acciones.
  final BottomActionLayout layout;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('bottom_action_surface'),
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(top: BorderSide(color: AppColors.neutral200)),
        boxShadow: AppColors.footerShadow,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.sm,
          ),
          child: switch (layout) {
            BottomActionLayout.side => Row(
              children: [
                for (final (index, child) in children.indexed) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(child: child),
                ],
              ],
            ),
            BottomActionLayout.stacked => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (index, child) in children.indexed) ...[
                  if (index > 0) const SizedBox(height: AppSpacing.sm),
                  child,
                ],
              ],
            ),
          },
        ),
      ),
    );
  }
}
