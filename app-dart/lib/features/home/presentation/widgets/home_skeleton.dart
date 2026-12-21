import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/skeleton.dart';
import 'package:seniat/core/widgets/today_carousel.dart';

/// El Inicio mientras carga: el saludo, el carrusel y los accesos rapidos
/// en gris, en el mismo lugar donde van a aparecer.
///
/// Sirve para los dos perfiles: mientras no se sabe quien es el
/// contribuyente tampoco se sabe cual Inicio toca, y los dos empiezan igual.
class HomeSkeleton extends StatelessWidget {
  /// Crea el esqueleto.
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppTabScaffold(
      scrollKey: Key('home_skeleton'),
      actions: [
        Skeleton(
          child: SkeletonBlock.circle(size: AppSizes.headerButton),
        ),
        Skeleton(
          child: SkeletonBlock.circle(size: AppSizes.headerButton),
        ),
      ],
      children: [
        Skeleton(
          label: 'Cargando tu inicio',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(style: AppTypography.tabEyebrow, maxWidth: 110),
              SizedBox(height: 2),
              SkeletonLine(style: AppTypography.taskTitle, maxWidth: 200),
              SizedBox(height: 2),
              SkeletonLine(style: AppTypography.tabSubtitle, maxWidth: 260),
            ],
          ),
        ),
        TabBleed(child: TodayCarouselSkeleton()),
        Skeleton(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonLine(style: AppTypography.tabSectionTitle, maxWidth: 150),
              SizedBox(height: 12),
              _TileRow(),
              SizedBox(height: 12),
              _TileRow(),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dos accesos rapidos, como una fila de `QuickAccessGrid`.
class _TileRow extends StatelessWidget {
  const _TileRow();

  @override
  Widget build(BuildContext context) {
    return const IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _Tile()),
          SizedBox(width: 12),
          Expanded(child: _Tile()),
        ],
      ),
    );
  }
}

/// Un acceso rapido: icono, titulo y dos lineas de descripcion.
class _Tile extends StatelessWidget {
  const _Tile();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.neutral100,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(
              width: AppSizes.iconTile,
              height: AppSizes.iconTile,
              radius: AppRadius.md,
            ),
            SizedBox(height: AppSpacing.sm),
            SkeletonLine(style: AppTypography.quickAccessTitle, fraction: 0.7),
            SizedBox(height: 4),
            SkeletonLine(style: AppTypography.quickAccessDescription),
            SkeletonLine(
              style: AppTypography.quickAccessDescription,
              fraction: 0.6,
            ),
          ],
        ),
      ),
    );
  }
}
