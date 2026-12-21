import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_link.dart';

/// Buscador: la `BarraBusqueda` del kit v3.
///
/// Con [onFilters] suma a la derecha el boton de filtros, con una burbuja que
/// cuenta los activos. Lo usan el Centro de notificaciones (sin el boton) y
/// el Estado de cuenta.
class AppSearchBar extends StatelessWidget {
  /// Crea el buscador.
  const AppSearchBar({
    required this.controller,
    required this.onChanged,
    required this.fieldKey,
    super.key,
    this.hint = 'Buscar',
    this.activeFilters = 0,
    this.onFilters,
    this.focusNode,
  });

  /// Texto escrito.
  final TextEditingController controller;

  /// Cada cambio, incluido borrar con la X.
  final ValueChanged<String> onChanged;

  /// Clave del campo; la X lleva la misma con `_clear` y el boton de
  /// filtros, con `_filters`.
  final String fieldKey;

  /// Texto de ayuda dentro del campo, que tambien es su etiqueta accesible.
  final String hint;

  /// Filtros activos: la burbuja del boton. Con cero no se muestra.
  final int activeFilters;

  /// Abre los filtros. Sin el no hay boton.
  final VoidCallback? onFilters;

  /// Foco del campo, para llevarlo ahi desde afuera.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final field = ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        key: Key(fieldKey),
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTypography.fieldInput,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 12, right: 10),
            child: AppIcon(
              LucideIcons.search,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  key: Key('${fieldKey}_clear'),
                  tooltip: 'Borrar la búsqueda',
                  icon: const AppIcon(
                    LucideIcons.x,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
      ),
    );
    if (onFilters == null) return field;
    return Row(
      children: [
        Expanded(child: field),
        const SizedBox(width: AppSpacing.xs),
        _FiltersButton(
          buttonKey: Key('${fieldKey}_filters'),
          active: activeFilters,
          onTap: onFilters!,
        ),
      ],
    );
  }
}

class _FiltersButton extends StatelessWidget {
  const _FiltersButton({
    required this.buttonKey,
    required this.active,
    required this.onTap,
  });

  final Key buttonKey;
  final int active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: active > 0 ? 'Filtros, $active activos' : 'Filtros',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: AppColors.surfaceWhite,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.input),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              key: buttonKey,
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: const SizedBox.square(
                dimension: 48,
                child: Center(
                  child: AppIcon(
                    LucideIcons.slidersHorizontal,
                    size: 20,
                    color: AppColors.brand900,
                  ),
                ),
              ),
            ),
          ),
          if (active > 0)
            Positioned(
              top: -6,
              right: -6,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 20,
                    minHeight: 20,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.brand900,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.neutral50, width: 2),
                  ),
                  child: Text(
                    '$active',
                    style: AppTypography.badgeCount.copyWith(
                      color: AppColors.textOnDark,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Una opcion de [QuickFilterRow].
typedef QuickFilter = ({String key, String label, bool selected});

/// Fila de filtros rapidos: el `FiltrosRapidos` del kit v3. El seleccionado va
/// en azul claro con borde y check, nunca azul solido.
///
/// Por defecto es una sola linea que se desliza y nunca envuelve. Con [wrap]
/// envuelve: es la version de la hoja de filtros, donde todo debe verse.
class QuickFilterRow extends StatelessWidget {
  /// Crea la fila.
  const QuickFilterRow({
    required this.options,
    required this.onTap,
    required this.keyPrefix,
    super.key,
    this.label = 'Filtros',
    this.wrap = false,
  });

  /// Las opciones, en orden.
  final List<QuickFilter> options;

  /// Toca la opcion de clave dada.
  final ValueChanged<String> onTap;

  /// Prefijo de la clave de cada chip (`<prefijo><clave>`).
  final String keyPrefix;

  /// Nombre del grupo para el lector de pantalla.
  final String label;

  /// Envuelve en varias lineas en vez de deslizarse.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    Widget chip(QuickFilter option) => _Chip(
      key: Key('$keyPrefix${option.key}'),
      label: option.label,
      selected: option.selected,
      onTap: () => onTap(option.key),
    );

    return Semantics(
      label: label,
      container: true,
      child: wrap
          ? Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [for (final option in options) chip(option)],
            )
          : SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: options.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.xs),
                itemBuilder: (context, index) =>
                    Center(child: chip(options[index])),
              ),
            ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.brand50 : AppColors.surfaceWhite,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.brand700 : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const AppIcon(
                      LucideIcons.check,
                      size: 14,
                      strokeWidth: 2.6,
                      color: AppColors.brand900,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: AppTypography.channelPill.copyWith(
                      color: selected
                          ? AppColors.brand900
                          : AppColors.neutral600,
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

/// «N resultados» y «Limpiar filtros»: la `LineaResultados` del kit v3. Va
/// solo cuando hay un filtro o una busqueda.
///
/// Sin [count] (una lista paginada que todavia no trae el total) solo ofrece
/// limpiar.
class ResultsLine extends StatelessWidget {
  /// Crea la linea.
  const ResultsLine({
    required this.count,
    required this.onClear,
    super.key,
    this.clearKey = const Key('results_clear'),
  });

  /// Cuantos resultados quedan, o `null` si no se sabe.
  final int? count;

  /// Limpia filtros y busqueda.
  final VoidCallback onClear;

  /// Clave del enlace «Limpiar filtros».
  final Key clearKey;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Row(
      children: [
        Expanded(
          child: Text(
            switch (count) {
              null => '',
              1 => '1 resultado',
              _ => '$count resultados',
            },
            style: AppTypography.cardDescription,
          ),
        ),
        AppTextLink(
          key: clearKey,
          label: 'Limpiar filtros',
          onPressed: onClear,
        ),
      ],
    );
  }
}
