import 'package:flutter/material.dart';
import 'package:seniat/core/format/search_text.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/company_row.dart';
import 'package:seniat/core/widgets/list_row.dart';

/// Desde cuantas empresas la lista lleva titulos por letra, fijos al
/// desplazar (DECISIONES §4). La hoja «Cambiar de perfil» y la pantalla Mis
/// empresas crecen igual.
const companyLettersFrom = 20;

/// [items] por nombre, sin mirar tildes ni mayusculas.
List<T> sortedByName<T>(Iterable<T> items, String Function(T) nameOf) =>
    [...items]..sort(
      (a, b) => foldForSearch(nameOf(a)).compareTo(foldForSearch(nameOf(b))),
    );

/// Un titulo y su tarjeta (`GrupoEmpresas` del kit), en slivers.
List<Widget> companyGroupSlivers<T>(
  String title,
  List<T> items,
  Widget Function(T) row,
) => [
  SliverToBoxAdapter(child: CompanyGroupTitle(title)),
  _cardSliver(items, row),
];

/// Una seccion por letra para [sorted], ya ordenadas por nombre, con la letra
/// fija arriba mientras se desplaza su seccion. [background] es el fondo de
/// la letra fija: el de la hoja o el de la pantalla.
List<Widget> companyLetterSlivers<T>(
  List<T> sorted,
  String Function(T) nameOf,
  Widget Function(T) row, {
  Color background = AppColors.surfaceWhite,
}) {
  final groups = <String, List<T>>{};
  for (final item in sorted) {
    final name = nameOf(item).trim();
    final initial = name.isEmpty ? '#' : foldForSearch(name[0]).toUpperCase();
    groups.putIfAbsent(initial, () => []).add(item);
  }
  return [
    for (final MapEntry(key: letter, value: items) in groups.entries)
      SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _LetterHeader(letter, background),
          ),
          _cardSliver(items, row),
        ],
      ),
  ];
}

/// La tarjeta blanca detras de filas que se construyen a demanda: cientos de
/// empresas no pesan.
Widget _cardSliver<T>(List<T> items, Widget Function(T) row) => DecoratedSliver(
  decoration: companyGroupDecoration,
  sliver: SliverList.separated(
    itemCount: items.length,
    itemBuilder: (context, index) => row(items[index]),
    separatorBuilder: (_, _) => const CompanyRowDivider(),
  ),
);

/// Titulo de una letra, fijo mientras se desplaza su seccion.
class _LetterHeader extends SliverPersistentHeaderDelegate {
  const _LetterHeader(this.letter, this.background);

  final String letter;
  final Color background;

  @override
  double get minExtent => 32;

  @override
  double get maxExtent => 32;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: background,
    child: Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          letter,
          style: AppTypography.cardDescription.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );

  @override
  bool shouldRebuild(_LetterHeader oldDelegate) =>
      oldDelegate.letter != letter || oldDelegate.background != background;
}

/// Sin resultados: «Prueba con otro nombre o con el RIF» y un enlace, que en
/// la hoja es **Vincular otra empresa** y en Mis empresas **Limpiar
/// filtros**.
class CompanyNoResults extends StatelessWidget {
  /// Crea el aviso.
  const CompanyNoResults({
    required this.linkLabel,
    required this.linkKey,
    required this.onLink,
    super.key,
  });

  /// Texto del enlace.
  final String linkLabel;

  /// Clave del enlace.
  final Key linkKey;

  /// Lo que hace el enlace.
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const SizedBox(height: AppSpacing.sm),
        const IconTile(
          icon: LucideIcons.search,
          tone: IconTone.neutral,
          size: 48,
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Prueba con otro nombre o con el RIF',
          textAlign: TextAlign.center,
          style: AppTypography.emptyTitle,
        ),
        AppTextLink(key: linkKey, label: linkLabel, onPressed: onLink),
      ],
    ),
  );
}
