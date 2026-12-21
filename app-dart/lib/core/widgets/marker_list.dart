import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Forma del marcador que precede a cada linea de una [MarkerList].
enum MarkerStyle {
  /// Tilde. Para hechos ya garantizados ("La prueba ocurre en vivo").
  check,

  /// Punto. Para instrucciones que el usuario todavia tiene que seguir
  /// ("Busca buena iluminacion").
  bullet,

  /// Circulo vacio. Para promesas sobre lo que la app no hace ("La App no
  /// almacena tu biometria").
  circle,
}

/// Lista de lineas cortas con un marcador a la izquierda.
///
/// El diseno la usa cinco veces con tres marcadores distintos, y la diferencia
/// no es decorativa: el tilde afirma, el punto instruye y el circulo promete.
/// Por eso [MarkerStyle] es un parametro obligatorio y no tiene default.
///
/// Cada linea envuelve en varias lineas si hace falta, que es lo que evita que
/// "Es distinta a la fotografia facial que se pedira despues" se corte en un
/// telefono chico o con tipografia grande.
class MarkerList extends StatelessWidget {
  /// Crea la lista.
  const MarkerList({
    required this.items,
    required this.style,
    super.key,
    this.color = AppColors.success,
    this.textColor = AppColors.textSecondary,
    this.spacing = AppSpacing.xs,
  });

  /// Lineas a mostrar, en orden.
  final List<String> items;

  /// Forma del marcador.
  final MarkerStyle style;

  /// Color del marcador.
  final Color color;

  /// Color del texto.
  final Color textColor;

  /// Separacion vertical entre lineas.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: textColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, item) in items.indexed) ...[
          if (index > 0) SizedBox(height: spacing),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ancho fijo para el marcador: asi los textos de todas las lineas
              // arrancan en la misma columna aunque el glifo cambie de ancho.
              SizedBox(
                width: 18,
                // El marcador se centra respecto de la primera linea de texto,
                // no del bloque completo: en un item de dos lineas, centrarlo
                // en el bloque lo deja flotando en el medio.
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: _marker(),
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(child: Text(item, style: textStyle)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _marker() {
    return switch (style) {
      MarkerStyle.check => AppIcon(
        LucideIcons.check,
        size: 15,
        color: color,
      ),
      MarkerStyle.bullet => Padding(
        padding: const EdgeInsets.only(top: 5, left: 4),
        child: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
      MarkerStyle.circle => Padding(
        padding: const EdgeInsets.only(top: 2, left: 2),
        child: Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
        ),
      ),
    };
  }
}
