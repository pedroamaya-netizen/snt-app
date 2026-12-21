import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';

/// Tarjeta blanca con sombra suave, sin borde (la `Tarjeta` del prototipo).
///
/// Es el contenedor base de la app. Centraliza radio, borde, sombra y padding
/// para que las tarjetas de pantallas distintas no terminen con tres sombras
/// parecidas pero diferentes.
class AppCard extends StatelessWidget {
  /// Crea una tarjeta.
  const AppCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.showBorder = false,
    this.showShadow = true,
    this.accent,
  }) : color = AppColors.surfaceWhite,
       radius = AppRadius.xl,
       borderColor = null;

  /// **Item de una lista**: blanco, radio 12, sin sombra y con borde de color.
  ///
  /// Distinta de [AppCard], que es una superficie que *flota*: aca lo que
  /// importa es la lista y no cada elemento, y cinco sombras seguidas compiten
  /// por la atencion sin que ninguna gane. El radio es menor por lo mismo.
  ///
  /// [borderColor] pinta **las dos cosas a la vez**, y no es redundante:
  ///
  /// - el **contorno completo**, fino, que hace que el item se lea entero como
  ///   una unidad de ese color desde cualquier punto de la tarjeta;
  /// - la **franja gruesa del lado de arranque**, que es lo que se ve al bajar
  ///   la vista por el margen izquierdo de una lista sin leer nada.
  ///
  /// La franja reusa [accent], asi que hereda su implementacion: va como hijo
  /// posicionado de un `Stack`. No puede ser un lado mas ancho del mismo
  /// `Border`, porque Flutter exige que un borde con `borderRadius` sea
  /// uniforme —mismo color **y mismo ancho**— y revienta al pintar.
  const AppCard.listItem({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.borderColor,
  }) : color = AppColors.surfaceWhite,
       radius = AppRadius.md,
       showBorder = true,
       showShadow = false,
       accent = borderColor;

  /// Contenido.
  final Widget child;

  /// Padding interno.
  final EdgeInsetsGeometry padding;

  /// Si esta presente, la tarjeta es tocable y muestra el efecto de tinta.
  final VoidCallback? onTap;

  /// Si dibuja el borde. La tarjeta del diseno no lo lleva: la separa del
  /// fondo la sombra. Lo usan las variantes que no tienen sombra.
  final bool showBorder;

  /// Si dibuja la sombra.
  final bool showShadow;

  /// Color de la franja izquierda, cuando la tarjeta comunica una urgencia.
  ///
  /// Es una variante del componente y no algo que resuelva cada pantalla,
  /// porque las dos formas obvias de hacerlo por fuera estan rotas:
  ///
  /// - un `Row` con `CrossAxisAlignment.stretch` pide altura infinita dentro de
  ///   un `ListView`;
  /// - un `Border` con un lado de otro color **no se pinta** junto con
  ///   `borderRadius`: Flutter exige que el borde sea de color uniforme y tira
  ///   *"A borderRadius can only be given on borders with uniform colors"*, un
  ///   assert que salta al pintar y no al analizar.
  ///
  /// Por eso la franja va como hijo posicionado de un `Stack`, **recortada con
  /// la forma de la tarjeta entera** y no con un radio propio: un rectangulo de
  /// 4px de ancho no puede llevar un radio de 12 —Flutter escala los radios que
  /// no entran en la caja— y su curva terminaba siendo mas cerrada que la del
  /// borde, con un escalon visible en las dos esquinas de la izquierda.
  final Color? accent;

  /// Relleno de la tarjeta. Lo fija el constructor, no la pantalla.
  final Color color;

  /// Radio de las esquinas. Lo fija el constructor, no la pantalla.
  final double radius;

  /// Color del borde. Sin el, va el borde neutro de siempre.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: showBorder
            ? Border.all(
                color: borderColor ?? AppColors.border,
                // El borde de color es la unica senal de urgencia que le queda
                // al item, asi que necesita mas cuerpo que el neutro; a 1px se
                // lee como un contorno gris teñido.
                width: borderColor == null ? 1.0 : 1.5,
              )
            : null,
        boxShadow: showShadow ? AppColors.softShadow : null,
      ),
      child: Padding(padding: padding, child: child),
    );

    final content = accent == null
        ? decorated
        : Stack(
            children: [
              decorated,
              // Positioned tiene que ser hijo directo del Stack. `fill` la
              // estira al tamano de la tarjeta sin que nadie tenga que medirla,
              // y el recorte con el radio **de la tarjeta** es lo que hace que
              // la franja siga la misma curva que el borde en vez de cerrar la
              // suya. Es un recorte y no un radio propio a proposito: ver la
              // nota de [accent].
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SizedBox(
                      width: AppSpacing.xxs,
                      height: double.infinity,
                      child: ColoredBox(color: accent!),
                    ),
                  ),
                ),
              ),
            ],
          );

    if (onTap == null) return content;

    // El InkWell va por fuera del DecoratedBox y con el mismo radio para que el
    // splash quede recortado a la forma de la tarjeta.
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}
