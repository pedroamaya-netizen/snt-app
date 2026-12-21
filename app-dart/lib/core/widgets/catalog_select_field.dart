import 'package:flutter/material.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Selector de un catalogo del padron, con la etiqueta superior de
/// `AppTextField` y sus estados de carga y error.
///
/// Es el `Selector` del kit v3: en el telefono no hay menus desplegables, asi
/// que las opciones suben en una hoja inferior, con buscador cuando son mas
/// de [searchThreshold]. Sigue siendo un campo de formulario: `validate()`
/// lo marca si no hay nada elegido.
class CatalogSelectField extends StatelessWidget {
  /// Crea el selector.
  const CatalogSelectField({
    required this.fieldKey,
    required this.label,
    required this.placeholder,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.onRetry,
    super.key,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Base de las claves de test: `<fieldKey>` en el bloque y
  /// `<fieldKey>_retry` en el boton de reintento.
  final String fieldKey;

  /// Etiqueta superior.
  final String label;

  /// Texto cuando no hay nada elegido.
  final String placeholder;

  /// Opciones cargadas, o `null` si todavia no se pueden pedir.
  final List<CatalogOption>? options;

  /// Opcion elegida.
  final CatalogOption? value;

  /// Se llama al elegir. `null` deshabilita el selector.
  final ValueChanged<CatalogOption>? onChanged;

  /// Vuelve a pedir el catalogo tras un error.
  final VoidCallback onRetry;

  /// `true` mientras se piden las opciones.
  final bool isLoading;

  /// Error de la ultima carga.
  final String? errorMessage;

  /// Opciones a partir de las cuales la hoja ofrece "Buscar".
  static const searchThreshold = 8;

  @override
  Widget build(BuildContext context) {
    final available = options ?? const <CatalogOption>[];
    // El valor solo cuenta si esta entre las opciones: un codigo que el
    // catalogo ya no trae no puede quedar elegido en silencio.
    final selected = available
        .where((option) => option.code == value?.code)
        .firstOrNull;
    final enabled = onChanged != null && !isLoading && available.isNotEmpty;

    return Column(
      key: Key(fieldKey),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.fieldLabel,
          semanticsLabel: '$label, obligatorio',
        ),
        const SizedBox(height: 6),
        FormField<String>(
          // La clave incluye las opciones y el valor: si cambian (otro padre,
          // otra eleccion), el campo se rearma y no arrastra el anterior.
          key: ValueKey('${fieldKey}_${available.length}_${selected?.code}'),
          initialValue: selected?.code,
          validator: (code) => code == null ? 'Selecciona una opción.' : null,
          builder: (field) => Semantics(
            button: true,
            enabled: enabled,
            child: InkWell(
              onTap: enabled
                  ? () async {
                      final choice = await showAppBottomSheet<CatalogOption>(
                        context,
                        title: label,
                        fixedHeight: available.length > searchThreshold,
                        child: _OptionsSheet(
                          options: available,
                          selected: selected,
                          searchable: available.length > searchThreshold,
                        ),
                      );
                      if (choice == null) return;
                      field.didChange(choice.code);
                      onChanged!(choice);
                    }
                  : null,
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: InputDecorator(
                isEmpty: selected == null,
                decoration: InputDecoration(
                  enabled: onChanged != null,
                  errorText: field.errorText,
                  hintText: isLoading ? 'Cargando…' : placeholder,
                  suffixIcon: isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.sm),
                          child: SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const AppIcon(
                          LucideIcons.chevronDown,
                          size: 18,
                          color: AppColors.neutral500,
                        ),
                ),
                child: selected == null
                    ? null
                    : Text(
                        selected.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.fieldInput,
                      ),
              ),
            ),
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(
                errorMessage!,
                style: AppTypography.fieldMessage.copyWith(
                  color: AppColors.error,
                ),
              ),
              AppButton.ghost(
                key: Key('${fieldKey}_retry'),
                label: 'Reintentar',
                onPressed: onRetry,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Cuerpo de la hoja del selector: buscador opcional y una fila por opcion.
class _OptionsSheet extends StatefulWidget {
  const _OptionsSheet({
    required this.options,
    required this.selected,
    required this.searchable,
  });

  final List<CatalogOption> options;
  final CatalogOption? selected;
  final bool searchable;

  @override
  State<_OptionsSheet> createState() => _OptionsSheetState();
}

class _OptionsSheetState extends State<_OptionsSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final visible = query.isEmpty
        ? widget.options
        : [
            for (final option in widget.options)
              if (option.label.toLowerCase().contains(query)) option,
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.searchable) ...[
          TextField(
            onChanged: (text) => setState(() => _query = text),
            style: AppTypography.fieldInput,
            decoration: const InputDecoration(
              hintText: 'Buscar',
              prefixIcon: AppIcon(
                LucideIcons.search,
                size: 18,
                color: AppColors.neutral500,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              'Sin resultados',
              textAlign: TextAlign.center,
              style: AppTypography.verifiedMessage,
            ),
          ),
        for (final (index, option) in visible.indexed)
          DecoratedBox(
            decoration: BoxDecoration(
              border: index == visible.length - 1
                  ? null
                  : const Border(
                      bottom: BorderSide(color: AppColors.neutral100),
                    ),
            ),
            child: InkWell(
              onTap: () => Navigator.of(context).pop(option),
              highlightColor: AppColors.brand50,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          option.label,
                          style: AppTypography.fieldInput,
                        ),
                      ),
                      if (option.code == widget.selected?.code)
                        const AppIcon(
                          LucideIcons.check,
                          size: 18,
                          color: AppColors.brand900,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
