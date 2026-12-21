import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/markup_text.dart';

/// Tono de un [InfoBanner]. Define el lavado, el borde y la pieza.
enum InfoBannerTone {
  /// Azul. Explica o aclara algo neutro.
  info,

  /// Verde. Confirma que algo ya esta resuelto.
  success,

  /// Amarillo. Advierte sin bloquear.
  warning,

  /// Rojo. Algo salio mal y hay que corregirlo.
  error,
}

/// Alerta en linea, con el diseno del Alert del portal (14/12).
///
/// Es el componente mas repetido del flujo de activacion: aparece doce veces
/// entre aclaraciones, confirmaciones y avisos. Antes de existir, cada pantalla
/// resolvia el mismo rectangulo de color con su propio padding y su propio
/// radio.
///
/// El contenido admite tres formas, de la mas simple a la mas libre:
/// [message] solo, [title] + [message], o [child] cuando hace falta meter una
/// lista adentro (es lo que hace el "¿Como funciona?" de la prueba de vida).
class InfoBanner extends StatelessWidget {
  /// Banner azul, para aclaraciones neutras.
  const InfoBanner.info({
    super.key,
    this.message,
    this.title,
    this.icon = LucideIcons.info,
    this.child,
  }) : tone = InfoBannerTone.info,
       assert(
         message != null || child != null,
         'Un InfoBanner sin message ni child no muestra nada.',
       );

  /// Banner verde, para confirmar algo ya resuelto.
  const InfoBanner.success({
    super.key,
    this.message,
    this.title,
    this.icon = LucideIcons.check,
    this.child,
  }) : tone = InfoBannerTone.success,
       assert(
         message != null || child != null,
         'Un InfoBanner sin message ni child no muestra nada.',
       );

  /// Banner amarillo, para advertir sin bloquear.
  const InfoBanner.warning({
    super.key,
    this.message,
    this.title,
    this.icon = LucideIcons.triangleAlert,
    this.child,
  }) : tone = InfoBannerTone.warning,
       assert(
         message != null || child != null,
         'Un InfoBanner sin message ni child no muestra nada.',
       );

  /// Banner rojo, para un problema que el usuario tiene que corregir.
  const InfoBanner.error({
    super.key,
    this.message,
    this.title,
    this.icon = LucideIcons.x,
    this.child,
  }) : tone = InfoBannerTone.error,
       assert(
         message != null || child != null,
         'Un InfoBanner sin message ni child no muestra nada.',
       );

  /// Tono del banner.
  final InfoBannerTone tone;

  /// Titulo opcional, en negrita sobre el mensaje.
  final String? title;

  /// Cuerpo del mensaje.
  final String? message;

  /// Icono de la pieza de color. Cada tono trae el suyo; `null` la saca.
  final AppIconData? icon;

  /// Contenido libre, para cuando [message] no alcanza.
  ///
  /// Si esta presente, se dibuja debajo de [title] y en lugar de [message].
  final Widget? child;

  /// Pieza solida con el icono: el color dice de que se trata la alerta.
  Color get _piece => switch (tone) {
    InfoBannerTone.info => AppColors.brand900,
    InfoBannerTone.success => AppColors.green700,
    InfoBannerTone.warning => AppColors.yellow,
    InfoBannerTone.error => AppColors.red600,
  };

  /// Icono sobre la pieza. Blanco, salvo en el amarillo, donde no se leeria.
  Color get _pieceInk => switch (tone) {
    InfoBannerTone.warning => AppColors.brand950,
    _ => AppColors.surfaceWhite,
  };

  /// Lavado del tono, que se desvanece hacia el blanco desde la izquierda.
  Color get _wash => switch (tone) {
    InfoBannerTone.info => AppColors.brand50,
    InfoBannerTone.success => AppColors.green50,
    InfoBannerTone.warning => AppColors.warningWash,
    InfoBannerTone.error => AppColors.red50,
  };

  Color get _border => switch (tone) {
    InfoBannerTone.info => AppColors.infoBorder,
    InfoBannerTone.success => AppColors.successAlertBorder,
    InfoBannerTone.warning => AppColors.warningAlertBorder,
    InfoBannerTone.error => AppColors.errorAlertBorder,
  };

  /// Lado de la pieza del icono (`size-9` del diseno).
  static const double pieceSize = 36;

  /// Separacion entre la pieza y el texto (`gap-3.5` del diseno).
  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    const text = AppTypography.alertBody;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) Text(title!, style: AppTypography.alertTitle),
        if (title != null && (message != null || child != null))
          const SizedBox(height: 2),
        if (child != null)
          DefaultTextStyle.merge(style: text, child: child!)
        else if (message != null)
          MarkupText(message!, style: text),
      ],
    );

    // El Alert del portal (diseno 14/12): tarjeta blanca con un lavado suave
    // del tono desde la izquierda y una pieza de color solido con el icono, la
    // misma de los avisos emergentes. El color dice de que se trata sin pintar
    // toda la caja.
    return Semantics(
      liveRegion: tone == InfoBannerTone.error,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [_wash, AppColors.surfaceWhite],
            stops: const [0, 0.7],
          ),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: _border),
        ),
        child: icon == null
            ? body
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: pieceSize,
                      height: pieceSize,
                      decoration: BoxDecoration(
                        color: _piece,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        icon!,
                        size: 18,
                        color: _pieceInk,
                        strokeWidth: 2.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  // Expanded y no Flexible: el texto tiene que envolver
                  // dentro del ancho restante, no empujar la alerta mas alla
                  // del borde.
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: body,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
