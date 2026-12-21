import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/triple_s_mark.dart';

/// Encabezado azul de marca: el fondo con la luz arriba a la derecha, las
/// tres S asomando abajo a la derecha y la curva con la que se apoya sobre el
/// contenido (el `EncabezadoClaro` del prototipo).
///
/// Aplica tambien el estilo de la barra de estado: sobre un fondo oscuro los
/// iconos del sistema tienen que ser claros, y si no se declara, Android
/// muestra iconos oscuros ilegibles.
///
/// El `SafeArea` va adentro y no afuera para que el fondo llegue hasta el
/// borde de la pantalla, por debajo del notch, y solo el contenido respete el
/// area segura.
class GradientHeader extends StatelessWidget {
  /// Crea el encabezado.
  const GradientHeader({
    required this.child,
    super.key,
    this.padding = EdgeInsets.zero,
    this.gradient = AppColors.headerGradient,
    this.curve = true,
    this.curveColor = AppColors.surface,
  });

  /// Contenido del encabezado.
  final Widget child;

  /// Padding interno, ya dentro del area segura. Con [curve] se le suma el
  /// alto de la curva abajo, para que no tape el contenido.
  final EdgeInsetsGeometry padding;

  /// Fondo.
  ///
  /// Por defecto el azul de los procesos. El flujo de persona juridica pasa
  /// [AppColors.companyHeaderGradient]: ese azul marino indica que se esta
  /// hablando de la empresa, y el de los procesos vuelve en cuanto se
  /// identifica a una persona. Las tres S toman los tonos que corresponden a
  /// cada fondo.
  ///
  /// Todos son oscuros, asi que el estilo claro de la barra de estado sirve
  /// para todos y no hace falta parametrizarlo.
  final Gradient gradient;

  /// Si termina con la curva de 28 que se apoya sobre el contenido. La sacan
  /// las pantallas donde el azul ocupa todo el alto.
  final bool curve;

  /// Color de la curva: el del fondo de la pantalla que sigue abajo.
  final Color curveColor;

  /// Alto visible de la curva.
  static const curveHeight = 20.0;

  List<Color> get _marks {
    if (gradient == AppColors.companyHeaderGradient) {
      return AppColors.companyHeaderMarks;
    }
    if (gradient == AppColors.personHeaderGradient) {
      return AppColors.personHeaderMarks;
    }
    return AppColors.headerMarks;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      // El ancho infinito es explicito: dentro de un scroll o un `Column` el
      // `DecoratedBox` puede adoptar el ancho intrinseco de su contenido y
      // dejar visible la superficie clara en los laterales. El area segura
      // sigue adentro, asi el contenido evita el notch pero el fondo no.
      child: SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: gradient),
          // El Stack recorta: las S son mas grandes que un encabezado
          // compacto y tienen que quedar cortadas por su borde, como en el
          // prototipo (`overflow-hidden`).
          child: Stack(
            children: [
              // Posicion del prototipo: `-bottom-[13px] -right-[150px]
              // w-[420px] opacity-90`. Asoman las dos S de adelante y nunca
              // quedan cortadas a la mitad.
              Positioned(
                right: -150,
                bottom: -13,
                child: Opacity(
                  opacity: 0.9,
                  child: TripleSMark(tones: _marks),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: curve
                      ? padding.add(
                          const EdgeInsets.only(bottom: curveHeight),
                        )
                      : padding,
                  child: child,
                ),
              ),
              if (curve)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    height: curveHeight,
                    decoration: BoxDecoration(
                      color: curveColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.headerCurve),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
