import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/dashed_border.dart';

/// Un acceso rapido de Inicio.
@immutable
class QuickAccessItem {
  /// Crea el acceso.
  const QuickAccessItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.description = '',
    this.hint,
  });

  /// Icono de 28.
  final AppIconData icon;

  /// Titulo de 18.
  final String title;

  /// Lo que hay dentro. La grilla compacta no la dibuja.
  final String description;

  /// Texto corto bajo el titulo de la grilla compacta, por ejemplo
  /// «Próximamente» en un acceso deshabilitado. `null`: sin texto.
  final String? hint;

  /// Accion. `null` deja el acceso deshabilitado: atenuado y sin toque.
  final VoidCallback? onTap;
}

/// Una funcion que todavia no esta: la tarjeta «Próximamente» de los
/// accesos rapidos (`proximo` del kit, KIT-08).
@immutable
class QuickAccessComingSoon {
  /// Crea la tarjeta.
  const QuickAccessComingSoon({required this.icon, required this.title});

  /// Icono de 28, en gris.
  final AppIconData icon;

  /// Titulo de 18 («Facturación electrónica»).
  final String title;
}

/// Accesos rapidos de los inicios: los `AccesosRapidos` del kit v3.
///
/// Dos por fila, tarjetas blancas de 148 de alto como minimo; las de una misma
/// fila miden lo mismo.
///
/// Con [compact] son tres por fila y cada acceso es una tarjeta baja con el
/// icono y el titulo centrados, sin bajada ni chevron: la grilla de accesos de
/// la facturacion (`grid-cols-3`). Un acceso sin `onTap` se atenua.
///
/// [comingSoon] va al final, deshabilitada y con borde punteado: con una
/// cantidad impar de accesos ocupa el lugar que queda en la grilla; con una
/// par, una fila a todo el ancho. [featured] va bajo la grilla, a todo el
/// ancho. Ninguna de las dos aplica a la grilla [compact].
class QuickAccessGrid extends StatelessWidget {
  /// Crea la grilla.
  const QuickAccessGrid({
    required this.items,
    super.key,
    this.compact = false,
    this.featured,
    this.comingSoon,
  });

  /// Accesos, en orden.
  final List<QuickAccessItem> items;

  /// Tres columnas de tarjetas compactas en vez de dos grandes.
  final bool compact;

  /// Funcion destacada: una tarjeta a todo el ancho bajo la grilla, con el
  /// icono a la izquierda, el titulo y la bajada, y el chevron a la derecha
  /// (el `destacado` de `AccesosRapidos`). `null`: no se dibuja. No aplica a
  /// la grilla [compact].
  final QuickAccessItem? featured;

  /// La funcion que todavia no esta.
  final QuickAccessComingSoon? comingSoon;

  static const _gap = 12.0;
  static const _compactGap = 10.0;

  @override
  Widget build(BuildContext context) {
    if (compact) return _buildCompact();
    final featured = this.featured;
    final soon = comingSoon;
    final inGrid = soon != null && items.length.isOdd;
    final cells = [
      for (final (index, item) in items.indexed)
        _Card(index: index, item: item),
      if (inGrid) _ComingSoon(soon: soon, wide: false),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var row = 0; row * 2 < cells.length; row++) ...[
          if (row > 0) const SizedBox(height: _gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cells[row * 2]),
                const SizedBox(width: _gap),
                Expanded(
                  child: row * 2 + 1 < cells.length
                      ? cells[row * 2 + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
        if (featured != null) ...[
          if (cells.isNotEmpty) const SizedBox(height: _gap),
          _FeaturedCard(item: featured),
        ],
        if (soon != null && !inGrid) ...[
          if (cells.isNotEmpty || featured != null)
            const SizedBox(height: _gap),
          _ComingSoon(soon: soon, wide: true),
        ],
      ],
    );
  }

  Widget _buildCompact() {
    const columns = 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var row = 0; row * columns < items.length; row++) ...[
          if (row > 0) const SizedBox(height: _compactGap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: _compactGap),
                  Expanded(
                    child: row * columns + col < items.length
                        ? _CompactCard(
                            index: row * columns + col,
                            item: items[row * columns + col],
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Tarjeta baja del acceso compacto: pieza de icono y titulo centrados.
class _CompactCard extends StatelessWidget {
  const _CompactCard({required this.index, required this.item});

  final int index;
  final QuickAccessItem item;

  /// Opacidad de un acceso deshabilitado (`disabled:opacity-45`).
  static const _disabledOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final enabled = item.onTap != null;
    final radius = BorderRadius.circular(AppRadius.lg);
    final card = Material(
      color: AppColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.onTap,
        highlightColor: AppColors.brand50,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 92),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.brand50,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: AppIcon(
                    item.icon,
                    size: 20,
                    color: AppColors.brand700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  style: AppTypography.dataValue,
                ),
                if (item.hint case final hint?)
                  Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: AppTypography.cardDescription,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      key: Key('quick_access_$index'),
      button: true,
      enabled: enabled,
      label: item.hint == null ? item.title : '${item.title}. ${item.hint}',
      excludeSemantics: true,
      onTap: item.onTap,
      child: enabled ? card : Opacity(opacity: _disabledOpacity, child: card),
    );
  }
}

/// Tarjeta destacada a todo el ancho: `col-span-2 flex items-center gap-3
/// rounded-2xl bg-white p-4` con el icono de 28 (trazo 1.6), titulo de 18,
/// bajada de 14 y chevron de 18.
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.item});

  final QuickAccessItem item;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    return Semantics(
      key: const Key('quick_access_featured'),
      button: true,
      label: '${item.title}. ${item.description}',
      excludeSemantics: true,
      onTap: item.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppColors.softShadow,
        ),
        child: Material(
          color: AppColors.surfaceWhite,
          borderRadius: radius,
          child: InkWell(
            onTap: item.onTap,
            borderRadius: radius,
            highlightColor: AppColors.brand50,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  AppIcon(
                    item.icon,
                    size: 28,
                    strokeWidth: 1.6,
                    color: AppColors.brand900,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: AppTypography.quickAccessTitle),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: AppTypography.quickAccessDescription,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const AppIcon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: AppColors.neutral400,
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

/// La tarjeta «Próximamente»: deshabilitada, gris y con borde punteado. En
/// la grilla, del alto de las demas; [wide], una fila con el icono al lado.
class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.soon, required this.wide});

  final QuickAccessComingSoon soon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final icon = AppIcon(
      soon.icon,
      size: 28,
      strokeWidth: 1.6,
      color: AppColors.neutral400,
    );
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          soon.title,
          style: AppTypography.quickAccessTitle.copyWith(
            color: AppColors.neutral500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Próximamente',
          style: AppTypography.quickAccessDescription.copyWith(
            color: AppColors.neutral400,
          ),
        ),
      ],
    );
    return Semantics(
      key: const Key('quick_access_coming_soon'),
      label: '${soon.title}. Próximamente',
      enabled: false,
      excludeSemantics: true,
      child: CustomPaint(
        foregroundPainter: const DashedBorderPainter(
          color: AppColors.neutral200,
          radius: AppRadius.xl,
          strokeWidth: 1,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: wide
                ? Row(
                    children: [
                      icon,
                      const SizedBox(width: 12),
                      Expanded(child: texts),
                    ],
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 148 - 2 * AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [icon, const SizedBox(height: 12), texts],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.index, required this.item});

  final int index;
  final QuickAccessItem item;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    return Semantics(
      key: Key('quick_access_$index'),
      button: true,
      label: '${item.title}. ${item.description}',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppColors.softShadow,
        ),
        child: Material(
          color: AppColors.surfaceWhite,
          borderRadius: radius,
          child: InkWell(
            onTap: item.onTap,
            borderRadius: radius,
            highlightColor: AppColors.brand50,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 148),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppIcon(
                          item.icon,
                          size: 28,
                          strokeWidth: 1.6,
                          color: AppColors.brand900,
                        ),
                        const Spacer(),
                        const AppIcon(
                          LucideIcons.chevronRight,
                          size: 18,
                          color: AppColors.neutral400,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: AppTypography.quickAccessTitle),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: AppTypography.quickAccessDescription,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
