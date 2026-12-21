import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/markup_text.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

/// Tono de un [OutcomeView].
enum OutcomeTone {
  /// Termino bien: el sello verde animado.
  success,

  /// Queda en espera: reloj sobre amarillo.
  pending,

  /// No se pudo: X sobre rojo.
  error,

  /// Informacion: "i" sobre azul.
  info,
}

/// Resultado de un proceso: el `Resultado` del kit v3.
///
/// La pieza de color, el titulo de 28 y el texto. Los botones van aparte,
/// debajo, en la pantalla que lo usa.
class OutcomeView extends StatelessWidget {
  /// Crea el resultado.
  const OutcomeView({
    required this.title,
    super.key,
    this.tone = OutcomeTone.success,
    this.message,
    this.centered = false,
    this.icon,
  });

  /// Como termino.
  final OutcomeTone tone;

  /// Titulo.
  final String title;

  /// Texto debajo del titulo.
  final String? message;

  /// Centra la pieza y los textos.
  final bool centered;

  /// Icono propio de la pieza (`ResultadoIcono` del prototipo), en vez del
  /// del tono. No aplica al exito, que es el sello.
  final AppIconData? icon;

  @override
  Widget build(BuildContext context) {
    final align = centered ? TextAlign.center : TextAlign.start;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: centered
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          if (tone == OutcomeTone.success)
            const VerifiedSeal(size: 88)
          else
            _Piece(tone: tone, icon: icon),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppTypography.taskTitle,
              textAlign: align,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            MarkupText(
              message!,
              style: AppTypography.taskSubtitle,
              textAlign: align,
            ),
          ],
        ],
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({required this.tone, this.icon});

  final OutcomeTone tone;
  final AppIconData? icon;

  @override
  Widget build(BuildContext context) {
    final (AppIconData toneIcon, Color surface, Color ink) = switch (tone) {
      OutcomeTone.pending => (
        LucideIcons.clock,
        AppColors.warningSurface,
        AppColors.warningIcon,
      ),
      OutcomeTone.error => (LucideIcons.x, AppColors.red50, AppColors.red600),
      _ => (LucideIcons.info, AppColors.brand50, AppColors.brand700),
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0,
        end: 1,
      ),
      duration: const Duration(milliseconds: 450),
      curve: const Cubic(0.34, 1.56, 0.64, 1),
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.45 + 0.55 * value, child: child),
      ),
      child: Container(
        key: const Key('outcome-piece'),
        width: 80,
        height: 80,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: surface, shape: BoxShape.circle),
        child: AppIcon(icon ?? toneIcon, size: 36, color: ink),
      ),
    );
  }
}
