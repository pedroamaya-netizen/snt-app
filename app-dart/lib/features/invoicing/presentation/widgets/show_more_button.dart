import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/app_button.dart';

/// «Ver N más» al pie de una lista que se muestra por paginas: los
/// documentos del inicio, los asientos de un libro y las contingencias.
///
/// N es lo que falta, con tope en [pageSize]: el boton nunca promete mas de
/// lo que agrega un toque.
class ShowMoreButton extends StatelessWidget {
  /// Crea el boton.
  const ShowMoreButton({
    required this.remaining,
    required this.pageSize,
    required this.onPressed,
    super.key,
  });

  /// Cuantos elementos quedan sin mostrar.
  final int remaining;

  /// Cuantos agrega cada toque.
  final int pageSize;

  /// Muestra la pagina siguiente.
  final VoidCallback onPressed;

  /// El texto del boton para [remaining] y [pageSize].
  static String labelFor(int remaining, int pageSize) =>
      'Ver ${remaining < pageSize ? remaining : pageSize} más';

  @override
  Widget build(BuildContext context) {
    return AppButton.secondary(
      label: labelFor(remaining, pageSize),
      onPressed: onPressed,
    );
  }
}
