import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Jerarquia visual de un [AppButton].
enum AppButtonVariant {
  /// Accion principal de la pantalla. Fondo azul oscuro, texto blanco.
  /// **Debe haber a lo sumo uno visible por pantalla.**
  primary,

  /// Accion alternativa. Fondo blanco con borde azul tenue (el `outline` del
  /// prototipo).
  secondary,

  /// Accion de apoyo sobre superficie clara. Fondo azul tenue con un contorno
  /// apenas marcado (el `secondary` del prototipo: "Abrir tarea",
  /// "Gestionar personas").
  ///
  /// Distinta de [secondary]: aquella es blanca con borde y se apoya sobre el
  /// gris de la pantalla; esta va pegada a una tarjeta blanca, donde un boton
  /// blanco con borde se confunde con la tarjeta y deja de leerse como accion.
  tonal,

  /// Accion de baja prioridad. Sin fondo ni borde, en el azul de los enlaces.
  ghost,

  /// Accion que **cierra o descarta** algo, con el peso de un enlace. Texto
  /// rojo, sin fondo ni borde.
  ///
  /// Distinta de [error]: aquel es un boton rojo solido que confirma algo que
  /// no se deshace; este es un enlace rojo al pie de una lista, y lo
  /// usa "Cerrar sesión" en Perfil. El rojo avisa que la accion te saca, sin
  /// competir con el resto de la pantalla.
  destructiveGhost,

  /// Confirmacion de un resultado exitoso. Fondo verde.
  ///
  /// No es un "primary verde": marca el final feliz de un tramo (identidad
  /// validada, correo verificado, domicilio confirmado). Usarlo para otra cosa
  /// le saca justamente ese significado.
  success,

  /// Accion principal **sobre fondo azul**. Fondo blanco, texto azul.
  onDark,

  /// Accion secundaria sobre fondo azul. Fondo blanco translucido.
  onDarkSecondary,

  /// Accion que **desbloquea** algo. Amarillo de marca con texto azul casi
  /// negro, como la pieza de los avisos.
  ///
  /// Distinta de [primary]: no es "la accion principal de la pantalla" sino la
  /// que levanta una restriccion activa. La usa "Identificarme ahora", que es
  /// lo unico que saca a la empresa del modo limitado.
  alert,

  /// Confirma algo que **no se deshace**. Rojo solido.
  ///
  /// Distinta de [alert]: el amarillo levanta una restriccion, el rojo cierra
  /// algo para siempre. Es el boton `peligro` del prototipo, el de "Revocar
  /// acceso".
  error,
}

/// Posicion del icono dentro del boton.
enum AppButtonIconPosition {
  /// Antes del texto. Es el default y sirve para iconos que *califican* la
  /// accion ("candado · Iniciar sesion").
  leading,

  /// Despues del texto. Para los que indican *avance* ("Continuar →").
  trailing,
}

/// Tamano de un [AppButton]: el `tam` del kit v3.
enum AppButtonSize {
  /// 36 de alto. Acciones dentro de tarjetas y filas.
  sm,

  /// 44 de alto.
  md,

  /// 48 de alto. El de los formularios y el pie de las pantallas.
  lg,
}

/// Boton estandar de la app.
///
/// Es el unico boton que deberian usar las pantallas: encapsula altura, radio,
/// tipografia, estado de carga y el manejo de `onPressed == null`. Si una
/// pantalla necesita un boton que este widget no cubre, se agrega una variante
/// aca en vez de armar un `FilledButton` a mano, que es como aparecen las
/// diferencias de 2px entre pantallas.
///
/// Ocupa todo el ancho disponible por defecto ([expanded]), que es lo que pide
/// el diseno en los formularios y pantallas de entrada.
class AppButton extends StatelessWidget {
  /// Boton de accion principal.
  const AppButton.primary({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.primary,
       badgeCount = null;

  /// Boton de accion secundaria.
  const AppButton.secondary({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
    this.badgeCount,
  }) : variant = AppButtonVariant.secondary;

  /// Boton de apoyo con fondo azul tenue.
  const AppButton.tonal({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.tonal,
       badgeCount = null;

  /// Boton sin fondo, para acciones de baja prioridad.
  const AppButton.ghost({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = false,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.ghost,
       badgeCount = null;

  /// Enlace rojo, sin fondo, para acciones que te sacan ("Cerrar sesión").
  const AppButton.destructiveGhost({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.destructiveGhost,
       badgeCount = null;

  /// Boton verde que cierra un tramo exitoso del flujo.
  const AppButton.success({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.success,
       badgeCount = null;

  /// Boton principal sobre fondo azul.
  const AppButton.onDark({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.onDark,
       badgeCount = null;

  /// Boton amarillo que levanta una restriccion.
  const AppButton.alert({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.alert,
       badgeCount = null;

  /// Boton de una situacion en contra del contribuyente. Rojo solido.
  const AppButton.error({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.error,
       badgeCount = null;

  /// Boton secundario sobre fondo azul.
  const AppButton.onDarkSecondary({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.iconPosition = AppButtonIconPosition.leading,
    this.isLoading = false,
    this.expanded = true,
    this.size = AppButtonSize.lg,
    this.showArrow = false,
  }) : variant = AppButtonVariant.onDarkSecondary,
       badgeCount = null;

  /// Texto del boton.
  final String label;

  /// Accion. Si es `null`, el boton se ve y se comporta como deshabilitado.
  final VoidCallback? onPressed;

  /// Icono opcional.
  final AppIconData? icon;

  /// De que lado del texto va [icon].
  final AppButtonIconPosition iconPosition;

  /// Muestra un indicador de progreso y bloquea el boton.
  final bool isLoading;

  /// Si ocupa todo el ancho disponible.
  ///
  /// El ancho lo controla el `SizedBox` de [build], no el `minimumSize` del
  /// estilo: `Size.fromHeight(x)` equivale a `Size(double.infinity, x)`, y un
  /// ancho minimo infinito hace que el boton se expanda siempre, ignorando esta
  /// bandera.
  final bool expanded;

  /// Jerarquia visual.
  final AppButtonVariant variant;

  /// Alto, radio y tipografia.
  final AppButtonSize size;

  /// Flecha `arrow-right` despues del texto: el boton avanza ("Continuar").
  final bool showArrow;

  /// Numero rojo despues del texto («Solicitudes e invitaciones 2»). Con
  /// `null` o cero no se muestra. Solo lo tiene [AppButton.secondary].
  final int? badgeCount;

  /// `true` cuando no se puede tocar, sea por [isLoading] o por [onPressed].
  bool get _isDisabled => isLoading || onPressed == null;

  @override
  Widget build(BuildContext context) {
    final child = _content();
    final action = _isDisabled ? null : onPressed;
    final colors = _colors;
    final style = _style(colors);
    final button = switch (variant) {
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: action,
        style: style,
        child: child,
      ),
      AppButtonVariant.ghost => TextButton(
        onPressed: action,
        style: style,
        child: child,
      ),
      _ => FilledButton(onPressed: action, style: style, child: child),
    };

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }

  Widget _content() {
    final (iconSize, gap) = switch (size) {
      AppButtonSize.sm => (16.0, 6.0),
      AppButtonSize.md || AppButtonSize.lg => (18.0, AppSpacing.xs),
    };
    if (isLoading) {
      // Como el kit v3: la rueda y "Un momento…" en lugar del texto. La
      // altura no cambia porque el alto lo fija el estilo.
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _colors.foreground,
            ),
          ),
          SizedBox(width: gap),
          const Flexible(child: Text('Un momento…')),
        ],
      );
    }

    // Flexible y no Expanded: con `expanded: false` el Row se ajusta al
    // contenido, y un Expanded ahi provocaria un ancho infinito.
    final text = Flexible(child: Text(label, overflow: TextOverflow.ellipsis));
    final leading =
        icon != null && iconPosition == AppButtonIconPosition.leading;
    final trailing =
        icon != null && iconPosition == AppButtonIconPosition.trailing;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading) ...[AppIcon(icon!, size: iconSize), SizedBox(width: gap)],
        text,
        if (trailing) ...[SizedBox(width: gap), AppIcon(icon!, size: iconSize)],
        if (badgeCount case final count? when count > 0) ...[
          SizedBox(width: gap),
          _Badge(count),
        ],
        if (showArrow) ...[
          SizedBox(width: gap),
          AppIcon(LucideIcons.arrowRight, size: iconSize),
        ],
      ],
    );
  }

  /// Colores de cada variante: los `VARIANTE` y `DESHABILITADO` del kit v3.
  _ButtonColors get _colors => switch (variant) {
    AppButtonVariant.primary => const _ButtonColors(
      background: AppColors.brand900,
      foreground: AppColors.textOnDark,
      pressed: AppColors.brand950,
      disabledBackground: AppColors.buttonDisabled,
      disabledForeground: AppColors.textOnDark,
    ),
    AppButtonVariant.tonal => const _ButtonColors(
      background: AppColors.brand50,
      foreground: AppColors.brand900,
      pressed: AppColors.brand100,
      border: AppColors.border,
      disabledBackground: AppColors.neutral100,
      disabledForeground: AppColors.neutral400,
    ),
    AppButtonVariant.secondary => const _ButtonColors(
      background: AppColors.surfaceWhite,
      foreground: AppColors.brand900,
      pressed: AppColors.brand50,
      border: AppColors.border,
      disabledBackground: AppColors.surfaceWhite,
      disabledForeground: AppColors.neutral400,
    ),
    AppButtonVariant.ghost => const _ButtonColors(
      background: Colors.transparent,
      foreground: AppColors.brand700,
      pressed: AppColors.brand50,
      disabledBackground: Colors.transparent,
      disabledForeground: AppColors.neutral400,
    ),
    AppButtonVariant.error => const _ButtonColors(
      background: AppColors.red600,
      foreground: AppColors.textOnDark,
      pressed: AppColors.errorPressed,
      disabledBackground: AppColors.dangerDisabled,
      disabledForeground: AppColors.textOnDark,
    ),
    AppButtonVariant.destructiveGhost => const _ButtonColors(
      background: AppColors.red50,
      foreground: AppColors.red600,
      pressed: AppColors.errorRing,
      border: AppColors.errorBorder,
      disabledBackground: AppColors.neutral100,
      disabledForeground: AppColors.neutral400,
    ),
    AppButtonVariant.onDark => const _ButtonColors(
      background: AppColors.surfaceWhite,
      foreground: AppColors.brand900,
      pressed: AppColors.brand50,
      disabledBackground: Color(0x99FFFFFF),
      disabledForeground: AppColors.neutral400,
    ),
    AppButtonVariant.success => _ButtonColors(
      background: AppColors.success,
      foreground: AppColors.textOnDark,
      pressed: AppColors.success,
      disabledBackground: AppColors.success.withValues(alpha: 0.5),
      disabledForeground: AppColors.textOnDark,
    ),
    // Blanco al 10 % con contorno al 20 %: sobre el azul se lee como
    // superficie sin competir con el boton blanco solido.
    AppButtonVariant.onDarkSecondary => _ButtonColors(
      background: AppColors.onDarkSurface,
      foreground: AppColors.textOnDark,
      pressed: AppColors.onDarkBorder,
      border: AppColors.surfaceWhite.withValues(alpha: 0.2),
      disabledBackground: AppColors.onDarkSurface,
      disabledForeground: AppColors.textOnDarkMuted,
    ),
    AppButtonVariant.alert => _ButtonColors(
      background: AppColors.alertAction,
      foreground: AppColors.brand950,
      pressed: AppColors.alertAction,
      disabledBackground: AppColors.alertAction.withValues(alpha: 0.5),
      disabledForeground: AppColors.brand950,
    ),
  };

  ButtonStyle _style(_ButtonColors c) {
    final (height, horizontal, fontSize, radius) = switch (size) {
      AppButtonSize.sm => (36.0, AppSpacing.sm, 14.0, AppRadius.sm),
      AppButtonSize.md => (44.0, AppSpacing.md, 15.0, AppRadius.md),
      AppButtonSize.lg => (48.0, AppSpacing.lg, 15.0, AppRadius.md),
    };
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? (isLoading ? c.background : c.disabledBackground)
            : states.contains(WidgetState.pressed)
            ? c.pressed
            : c.background,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) && !isLoading
            ? c.disabledForeground
            : c.foreground,
      ),
      // El color de presionado ya lo pinta el fondo.
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      minimumSize: WidgetStatePropertyAll(Size(0, height)),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: horizontal),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: WidgetStatePropertyAll(
        AppTypography.buttonLabel.copyWith(fontSize: fontSize),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      side: WidgetStatePropertyAll(
        c.border == null ? BorderSide.none : BorderSide(color: c.border!),
      ),
    );
  }
}

/// Colores de una variante de [AppButton].
class _ButtonColors {
  const _ButtonColors({
    required this.background,
    required this.foreground,
    required this.pressed,
    required this.disabledBackground,
    required this.disabledForeground,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color pressed;
  final Color disabledBackground;
  final Color disabledForeground;
  final Color? border;
}

/// El numero rojo de [AppButton.badgeCount].
class _Badge extends StatelessWidget {
  const _Badge(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.red600,
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Text(
      '$count',
      style: AppTypography.badgeCount.copyWith(color: AppColors.textOnDark),
    ),
  );
}
