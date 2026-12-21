import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Abre una hoja inferior con el aspecto de la `HojaInferior` del kit v3.
///
/// En el telefono no hay menus desplegables: los selectores, los detalles y
/// las confirmaciones suben desde abajo. La hoja ocupa a lo sumo el 85 % del
/// alto, su cuerpo se desplaza y el [footer], si lo hay, queda fijo abajo con
/// el margen del sistema.
///
/// Se abre en el navegador raiz, como la `HojaInferior` del kit (z-60, por
/// encima de la barra de pestañas, que va en z-20): desde una pestaña del
/// shell la hoja tapa la barra inferior. Por eso, para cerrarla desde afuera
/// hay que usar `Navigator.of(context, rootNavigator: true)`; desde adentro
/// alcanza con el `context` de la hoja.
///
/// Sube en 320 ms con la curva del kit y baja en 240 ms (KIT-02,
/// [AppBottomSheet.animationStyle]); con «reducir movimiento» del sistema,
/// sin viaje.
///
/// Devuelve lo que se pase a `Navigator.pop` desde adentro.
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required Widget child,
  String? title,
  Widget? header,
  Widget? footer,
  bool fixedHeight = false,
  bool scrollable = false,
  double heightFactor = AppBottomSheet.defaultHeightFactor,
  bool enableDrag = true,
  bool isDismissible = true,
}) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    sheetAnimationStyle: reduceMotion
        ? AnimationStyle.noAnimation
        : AppBottomSheet.animationStyle,
    enableDrag: enableDrag,
    isDismissible: isDismissible,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceWhite,
    barrierColor: AppColors.neutral900.withValues(alpha: 0.4),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (context) => AppBottomSheet(
      title: title,
      header: header,
      footer: footer,
      fixedHeight: fixedHeight,
      scrollable: scrollable,
      heightFactor: heightFactor,
      child: child,
    ),
  );
}

/// Contenido de la hoja de [showAppBottomSheet].
///
/// Publico para poder montarlo en un test sin abrir la ruta modal.
class AppBottomSheet extends StatelessWidget {
  /// Crea el contenido de la hoja.
  const AppBottomSheet({
    required this.child,
    super.key,
    this.title,
    this.header,
    this.footer,
    this.fixedHeight = false,
    this.scrollable = false,
    this.heightFactor = defaultHeightFactor,
  });

  /// Alto maximo de una hoja, como fraccion de la pantalla.
  static const defaultHeightFactor = 0.85;

  /// Tiempos y curvas de la `HojaInferior` del kit del 21/11: sube en
  /// 320 ms con `cubic-bezier(0.32, 0.72, 0, 1)` y baja en 240 ms con
  /// `cubic-bezier(0.4, 0, 1, 1)`.
  static const animationStyle = AnimationStyle(
    duration: Duration(milliseconds: 320),
    curve: Cubic(0.32, 0.72, 0, 1),
    reverseDuration: Duration(milliseconds: 240),
    reverseCurve: Cubic(0.4, 0, 1, 1),
  );

  /// Titulo, con el boton de cerrar a la derecha.
  final String? title;

  /// Zona fija bajo el titulo, que no se desplaza con el cuerpo (la `fija`
  /// de `HojaInferior`: un buscador, la fila del perfil personal).
  final Widget? header;

  /// Cuerpo desplazable.
  final Widget child;

  /// `true` si [child] ya se desplaza solo (un `CustomScrollView` con
  /// encabezados fijos o una lista larga que se construye a demanda). Va sin
  /// el `SingleChildScrollView` y sin margen: lo pone el propio cuerpo.
  final bool scrollable;

  /// Alto maximo como fraccion de la pantalla. «Cambiar de perfil» usa 0,9.
  final double heightFactor;

  /// Pie fijo, separado por una linea.
  final Widget? footer;

  /// Ocupa siempre el alto maximo, aunque el contenido mida menos. Lo usa una
  /// lista que se filtra: si la hoja se achicara al filtrar, el buscador y lo
  /// que queda bajarian detras del teclado. El cuerpo suma el alto del
  /// teclado para que las ultimas filas se puedan subir por encima.
  final bool fixedHeight;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    // `isScrollControlled` no aparta la hoja del teclado: sin esto, un campo
    // de texto (la clave de la biometria, el motivo de un rechazo) queda
    // detras. La hoja de alto fijo no sube: su cuerpo suma el teclado para
    // que las ultimas filas se puedan subir por encima (ver [fixedHeight]).
    // Las demas suben enteras y su alto maximo descuenta el teclado.
    final keyboard = fixedHeight ? inset : 0.0;
    final lift = fixedHeight ? 0.0 : inset;
    final maxHeight = (MediaQuery.sizeOf(context).height - lift) * heightFactor;

    final sheet = ConstrainedBox(
      constraints: fixedHeight
          ? BoxConstraints.tightFor(height: maxHeight)
          : BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: fixedHeight ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Center(
              child: SizedBox(
                width: 40,
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.neutral300,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title!, style: AppTypography.sheetTitle),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Cerrar',
                    icon: const AppIcon(
                      LucideIcons.x,
                      size: 20,
                      color: AppColors.neutral500,
                    ),
                  ),
                ],
              ),
            ),
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: header,
            ),
          Flexible(
            fit: fixedHeight ? FlexFit.tight : FlexFit.loose,
            child: scrollable
                ? Padding(
                    padding: EdgeInsets.only(bottom: keyboard),
                    child: child,
                  )
                : SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.md + keyboard,
                    ),
                    child: child,
                  ),
          ),
          if (footer != null)
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.neutral100)),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md + bottom,
                ),
                child: footer,
              ),
            )
          else
            SizedBox(height: bottom),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: lift),
      child: sheet,
    );
  }
}
