import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/skeleton.dart';

// Esqueletos de carga de la facturacion: la forma de cada pantalla en gris
// mientras llegan sus datos, en vez de un cargador en el medio. Todos van
// dentro de una lista con el mismo margen que el contenido real, asi que
// sobreviven a tipografia grande y a un telefono chico (las lineas escalan
// con el texto y la lista se desplaza).
//
// `Skeleton` late sin parar: `pumpAndSettle` no termina mientras se ve uno.
// En los tests que miran la carga se avanza el reloj a pasos fijos.

const _listPadding = EdgeInsets.fromLTRB(
  AppSpacing.screenHorizontal,
  AppSpacing.lg,
  AppSpacing.screenHorizontal,
  AppSpacing.xl,
);

/// «Tus facturas» mientras carga: el titulo, el resumen del mes, los
/// accesos y unas filas de documentos.
class InvoicingHomeSkeleton extends StatelessWidget {
  /// Crea el esqueleto.
  const InvoicingHomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('invoicing_home_skeleton'),
      padding: _listPadding,
      children: const [
        Skeleton(
          label: 'Cargando tus facturas',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonLine(style: AppTypography.taskTitle, maxWidth: 180),
              SizedBox(height: AppSpacing.xxs),
              SkeletonLine(style: AppTypography.tabSubtitle, maxWidth: 140),
              SizedBox(height: AppSpacing.lg),
              _Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SkeletonLine(
                      style: AppTypography.cardDescription,
                      maxWidth: 120,
                    ),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonLine(style: AppTypography.taskTitle, maxWidth: 200),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonLine(
                      style: AppTypography.cardDescription,
                      fraction: 0.8,
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppSpacing.lg),
              _TileRow(),
              SizedBox(height: AppSpacing.sm),
              _TileRow(),
              SizedBox(height: AppSpacing.xl),
              SkeletonLine(
                style: AppTypography.tabSectionTitle,
                maxWidth: 130,
              ),
              SizedBox(height: AppSpacing.sm),
              SkeletonBlock(height: AppSizes.segment, radius: AppRadius.pill),
              SizedBox(height: AppSpacing.sm),
              DocumentRowsSkeleton(),
            ],
          ),
        ),
      ],
    );
  }
}

/// El detalle de un documento mientras carga: el titulo, la tarjeta del
/// resumen, los botones y la hoja del documento.
class DocumentDetailSkeleton extends StatelessWidget {
  /// Crea el esqueleto.
  const DocumentDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('document_detail_skeleton'),
      padding: _listPadding,
      children: const [
        Skeleton(
          label: 'Cargando el documento',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonLine(style: AppTypography.taskTitle, maxWidth: 220),
              SizedBox(height: AppSpacing.md),
              _Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SkeletonLine(
                      style: AppTypography.cardDescription,
                      maxWidth: 110,
                    ),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonLine(style: AppTypography.taskTitle, maxWidth: 190),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonLine(style: AppTypography.cardTitle, fraction: 0.7),
                    SkeletonLine(
                      style: AppTypography.cardDescription,
                      fraction: 0.5,
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppSpacing.md),
              SkeletonBlock(height: AppSizes.control, radius: AppRadius.pill),
              SizedBox(height: AppSpacing.xl),
              SkeletonLine(
                style: AppTypography.tabSectionTitle,
                maxWidth: 120,
              ),
              SizedBox(height: AppSpacing.sm),
              _Panel(child: _Lines(count: 5)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Los libros mientras carga la primera vez: el titulo, el selector del mes
/// y el contenido del libro ([BookContentSkeleton]).
class BooksSkeleton extends StatelessWidget {
  /// Crea el esqueleto.
  const BooksSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('books_skeleton'),
      padding: _listPadding,
      children: const [
        Skeleton(
          label: 'Cargando tus libros',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonLine(style: AppTypography.taskTitle, maxWidth: 240),
              SizedBox(height: AppSpacing.xxs),
              SkeletonLine(style: AppTypography.tabSubtitle, maxWidth: 140),
              SizedBox(height: AppSpacing.lg),
              SkeletonBlock(height: AppSizes.control, radius: AppRadius.input),
              SizedBox(height: AppSpacing.lg),
              _BookContentBlocks(),
            ],
          ),
        ),
      ],
    );
  }
}

/// El contenido de un libro mientras se cambia de mes: el aviso, la tarjeta
/// de lo que se declara y unos asientos. Va dentro de la lista de la
/// pantalla, debajo del selector del mes, que sigue usable.
class BookContentSkeleton extends StatelessWidget {
  /// Crea el esqueleto.
  const BookContentSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Skeleton(
      key: Key('books_content_skeleton'),
      label: 'Cargando el mes',
      child: _BookContentBlocks(),
    );
  }
}

class _BookContentBlocks extends StatelessWidget {
  const _BookContentBlocks();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonLine(style: AppTypography.cardTitle, maxWidth: 200),
              SizedBox(height: AppSpacing.xs),
              SkeletonLine(style: AppTypography.cardDescription),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.lg),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonLine(style: AppTypography.cardTitle, maxWidth: 160),
              SizedBox(height: AppSpacing.sm),
              SkeletonLine(style: AppTypography.cardDescription),
              SizedBox(height: AppSpacing.xxs),
              SkeletonLine(style: AppTypography.cardDescription),
              SizedBox(height: AppSpacing.xxs),
              SkeletonLine(
                style: AppTypography.cardDescription,
                fraction: 0.6,
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.xl),
        SkeletonLine(style: AppTypography.tabSectionTitle, maxWidth: 110),
        SizedBox(height: AppSpacing.sm),
        DocumentRowsSkeleton(),
      ],
    );
  }
}

/// Unas filas de documentos en una tarjeta, como la lista de `DocumentRow`.
///
/// Solo son bloques: va dentro de un [Skeleton], que da el latido.
class DocumentRowsSkeleton extends StatelessWidget {
  /// Crea [rows] filas.
  const DocumentRowsSkeleton({super.key, this.rows = 3});

  /// Cuantas filas.
  final int rows;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.neutral100,
              ),
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SkeletonLine(style: AppTypography.cardTitle, fraction: 0.6),
                  SizedBox(height: AppSpacing.xxs),
                  SkeletonLine(
                    style: AppTypography.cardDescription,
                    fraction: 0.85,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// [count] lineas de texto parejas, como las filas de la hoja del documento.
class _Lines extends StatelessWidget {
  const _Lines({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        for (var i = 0; i < count; i++)
          const SkeletonLine(
            style: AppTypography.cardDescription,
            fraction: 0.9,
          ),
      ],
    );
  }
}

/// Una tarjeta blanca con borde, como `AppCard` sin sombra.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Dos accesos rapidos, como una fila de `QuickAccessGrid` compacto.
class _TileRow extends StatelessWidget {
  const _TileRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: _Tile()),
        SizedBox(width: AppSpacing.sm),
        Expanded(child: _Tile()),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile();

  @override
  Widget build(BuildContext context) {
    return const _Panel(
      padding: EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          SkeletonBlock(
            width: AppSizes.iconTile,
            height: AppSizes.iconTile,
            radius: AppRadius.md,
          ),
          SizedBox(width: AppSpacing.xs),
          Expanded(
            child: SkeletonLine(style: AppTypography.quickAccessTitle),
          ),
        ],
      ),
    );
  }
}
