import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';

/// El combo del que salio una linea de la factura.
class CatalogComboOrigin {
  /// Crea el origen.
  const CatalogComboOrigin({
    required this.id,
    required this.name,
    required this.group,
  });

  /// Id del combo en el catalogo.
  final String id;

  /// Nombre del combo, para el encabezado del grupo.
  final String name;

  /// Identifica las lineas que entraron juntas: el mismo combo agregado dos
  /// veces son dos grupos.
  final String group;
}

/// De donde salio un item de la factura: un producto de Mi catalogo, quizas
/// dentro de un combo.
///
/// **Es solo de pantalla**: no viaja al core (la factura no conoce el
/// catalogo). Sirve para el rotulo «De Mi catálogo», para agrupar las lineas
/// de un combo y para sumar los usos al emitir.
class CatalogOrigin {
  /// Crea el origen.
  const CatalogOrigin({required this.productId, this.section, this.combo});

  /// Id del producto.
  final String productId;

  /// Nombre de su seccion, o `null` si no tiene.
  final String? section;

  /// El combo del que salio, o `null` si se eligio suelto.
  final CatalogComboOrigin? combo;

  /// «De Mi catálogo, Víveres».
  String get label =>
      section == null ? 'De Mi catálogo' : 'De Mi catálogo, $section';
}

/// Lo que el editor de items necesita para ofrecer Mi catalogo: el catalogo,
/// su indice y que hacer con cada accion. Lo arma la pantalla (ver
/// `CatalogItemsHost`); sin el, el editor es el de siempre.
class ItemsCatalog {
  /// Crea el soporte.
  const ItemsCatalog({
    required this.catalog,
    required this.index,
    required this.onPick,
    required this.onBrowse,
    required this.onSave,
    required this.onRemoveCombo,
  });

  /// El catalogo cargado.
  final Catalog catalog;

  /// Su indice de busqueda.
  final CatalogIndex index;

  /// Se eligio una sugerencia (`match`) en el item de id `itemId`.
  final void Function(int itemId, CatalogMatch match) onPick;

  /// «Buscar en mi catálogo».
  final VoidCallback onBrowse;

  /// «Guardar en mi catálogo» en el item de id `itemId`.
  final ValueChanged<int> onSave;

  /// «Quitar combo»: quita las lineas del grupo.
  final ValueChanged<String> onRemoveCombo;
}

/// Las sugerencias del catalogo bajo la descripcion de un item: hasta seis,
/// con lo que coincide en negrita y «Sección, 16 %» o «Combo, N productos»
/// debajo, y al final «Usar lo que escribiste».
///
/// Es una lista en linea y no un menu flotante: en el telefono no tapa los
/// campos de abajo y el lector de pantalla la recorre en orden.
class CatalogSuggestionList extends StatelessWidget {
  /// Crea la lista.
  const CatalogSuggestionList({
    required this.query,
    required this.matches,
    required this.catalog,
    required this.onPick,
    required this.onUseTyped,
    required this.keyPrefix,
    super.key,
  });

  /// Lo que se escribio.
  final String query;

  /// Las coincidencias, ya ordenadas.
  final List<CatalogMatch> matches;

  /// El catalogo, para la seccion de cada producto.
  final Catalog catalog;

  /// Se eligio una sugerencia.
  final ValueChanged<CatalogMatch> onPick;

  /// «Usar lo que escribiste»: cierra la lista y deja el texto.
  final VoidCallback onUseTyped;

  /// Base de las claves de test.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final n = matches.length;
    return Semantics(
      container: true,
      liveRegion: true,
      label: '$n ${n == 1 ? 'sugerencia' : 'sugerencias'} de tu catálogo',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, match) in matches.indexed) ...[
              if (i > 0) const Divider(height: 1),
              _SuggestionTile(
                key: Key('${keyPrefix}_suggestion_$i'),
                name: match.name,
                query: query,
                detail: switch (match) {
                  ProductMatch(:final product) => productDetail(
                    catalog,
                    product,
                  ),
                  ComboMatch(:final combo) => comboDetail(combo),
                },
                onTap: () => onPick(match),
              ),
            ],
            const Divider(height: 1),
            InkWell(
              key: Key('${keyPrefix}_use_typed'),
              onTap: onUseTyped,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    spacing: AppSpacing.xs,
                    children: [
                      const AppIcon(
                        LucideIcons.pencil,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      Expanded(
                        child: Text(
                          'Usar lo que escribiste',
                          style: AppTypography.dataLabel.copyWith(
                            color: AppColors.blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.name,
    required this.query,
    required this.detail,
    required this.onTap,
    super.key,
  });

  final String name;
  final String query;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$name. $detail',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    for (final (text, strong) in highlightParts(name, query))
                      TextSpan(
                        text: text,
                        style: strong
                            ? const TextStyle(fontWeight: FontWeight.w700)
                            : null,
                      ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.dataLabel.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              Text(detail, style: AppTypography.cardDescription),
            ],
          ),
        ),
      ),
    ),
  );
}
