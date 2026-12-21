import 'package:flutter/material.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';

/// Fila de videos cortos: las `PildorasAyuda` del diseno del 21/11.
///
/// Los videos destacados en tarjetas de 132 x 172 que se deslizan de lado, y
/// «Ver todos». Va en Perfil («Aprende en un minuto», tambien en el de
/// empresa) y en el Centro de ayuda («Videos cortos»). La lista sale de la
/// pantalla hasta el borde: [bleed] es el margen lateral de la pantalla
/// donde va.
class HelpVideoRail extends StatelessWidget {
  /// Crea la fila.
  const HelpVideoRail({
    required this.onOpen,
    required this.onSeeAll,
    super.key,
    this.title = 'Aprende en un minuto',
    this.bleed = AppSpacing.screenHorizontal,
  });

  /// Titulo de la seccion.
  final String title;

  /// Abre el video de ese id.
  final ValueChanged<String> onOpen;

  /// Abre «Videos de ayuda».
  final VoidCallback onSeeAll;

  /// Margen lateral de la pantalla, que la lista ocupa hasta el borde.
  final double bleed;

  static const _width = 132.0;
  static const _height = 172.0;

  /// Lugar debajo de las tarjetas para su sombra.
  static const double _shadowRoom = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final featured = [
      for (final video in availableHelpVideos)
        if (video.featured) video,
    ];
    // La altura crece con la letra: un titulo de dos lineas al 160 % no
    // entra en 172.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final height = _height * scale;
    return TabSection(
      key: const Key('help_video_rail'),
      title: title,
      actionLabel: 'Ver todos',
      onAction: onSeeAll,
      child: SizedBox(
        height: height + _shadowRoom,
        child: LayoutBuilder(
          builder: (context, constraints) => OverflowBox(
            minWidth: constraints.maxWidth + bleed * 2,
            maxWidth: constraints.maxWidth + bleed * 2,
            child: ListView.separated(
              key: const Key('help_video_rail_list'),
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: EdgeInsets.fromLTRB(bleed, 0, bleed, _shadowRoom),
              itemCount: featured.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) => _VideoCard(
                video: featured[index],
                width: _width,
                onTap: () => onOpen(featured[index].id),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({
    required this.video,
    required this.width,
    required this.onTap,
  });

  final HelpVideo video;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.lg);
    final time = formatVideoTime(video.duration);
    return Semantics(
      button: true,
      label: 'Ver video: ${video.title}, $time',
      excludeSemantics: true,
      child: SizedBox(
        key: Key('help_video_card_${video.id}'),
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: AppColors.videoCardShadow,
          ),
          child: Material(
            color: AppColors.brand900,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.videoCardLight,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -16,
                    top: 36,
                    child: AppIcon(
                      video.icon,
                      size: 76,
                      strokeWidth: 1.1,
                      color: AppColors.videoCardIcon,
                    ),
                  ),
                  const Positioned(left: 12, top: 12, child: PlayBadge()),
                  Positioned(
                    right: 12,
                    top: 14,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.videoDurationPill,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 2,
                        ),
                        child: Text(time, style: AppTypography.videoTime),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Text(
                      video.title,
                      style: AppTypography.videoCardTitle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El boton amarillo de play de los videos de ayuda.
class PlayBadge extends StatelessWidget {
  /// Crea el boton; [size] es el diametro.
  const PlayBadge({super.key, this.size = 32});

  /// Diametro.
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.yellow,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: AppIcon(
          LucideIcons.play,
          size: size * 0.44,
          strokeWidth: 2.4,
          color: AppColors.brand950,
        ),
      ),
    ),
  );
}
