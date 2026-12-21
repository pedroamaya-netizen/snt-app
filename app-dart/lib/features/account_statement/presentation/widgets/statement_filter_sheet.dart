import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/search_filters.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';
import 'package:seniat/features/account_statement/domain/statement_filters.dart';
import 'package:seniat/features/account_statement/presentation/account_statement_providers.dart';
import 'package:seniat/features/account_statement/presentation/widgets/statement_widgets.dart';

/// Cuantas filas quedan con unos filtros, o `null` mientras carga.
typedef StatementCount = int? Function(WidgetRef ref, StatementFilters filters);

/// Abre «Filtrar estado de cuenta» (`HojaFiltros` del diseño).
///
/// Los cambios se aplican en vivo sobre [filters], como en el diseño: la
/// pantalla de atras ya se ve filtrada, y **Ver N resultados** solo cierra.
Future<void> showStatementFilterSheet(
  BuildContext context, {
  required ValueNotifier<StatementFilters> filters,
  required bool isCompany,
  required DateTime today,
  required StatementCount countFor,
}) => showAppBottomSheet<void>(
  context,
  title: 'Filtrar estado de cuenta',
  footer: _Footer(filters: filters, countFor: countFor),
  child: _FilterSheetBody(
    filters: filters,
    isCompany: isCompany,
    today: today,
  ),
);

/// «Limpiar» y «Ver N resultados», fijos al pie.
class _Footer extends ConsumerWidget {
  const _Footer({required this.filters, required this.countFor});

  final ValueNotifier<StatementFilters> filters;
  final StatementCount countFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<StatementFilters>(
      valueListenable: filters,
      builder: (context, value, _) {
        final count = countFor(ref, value);
        return Row(
          children: [
            AppButton.secondary(
              key: const Key('statement_sheet_clear'),
              label: 'Limpiar',
              expanded: false,
              onPressed: () => filters.value = value.cleared(),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: AppButton.primary(
                key: const Key('statement_sheet_apply'),
                label: switch (count) {
                  null => 'Ver resultados',
                  1 => 'Ver 1 resultado',
                  _ => 'Ver $count resultados',
                },
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterSheetBody extends ConsumerWidget {
  const _FilterSheetBody({
    required this.filters,
    required this.isCompany,
    required this.today,
  });

  final ValueNotifier<StatementFilters> filters;
  final bool isCompany;
  final DateTime today;

  static const _allTaxes = CatalogOption(
    code: 'todos',
    label: 'Todos los impuestos',
  );

  Future<DateTime?> _pick(
    BuildContext context, {
    required DateTime? initial,
    required String help,
  }) => showDatePicker(
    context: context,
    initialDate: initial ?? today,
    firstDate: DateTime(1990),
    // El backend rechaza fechas futuras.
    lastDate: DateTime(today.year, today.month, today.day),
    helpText: help,
    cancelText: 'Cancelar',
    confirmText: 'Aceptar',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = isCompany ? ref.watch(statementTaxCatalogProvider) : null;

    return ValueListenableBuilder<StatementFilters>(
      valueListenable: filters,
      builder: (context, value, _) {
        final dateError = value.dateError;
        final options = [
          _allTaxes,
          for (final entry in catalog?.value ?? const <TaxCatalogEntry>[])
            CatalogOption(code: entry.code, label: entry.label),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _GroupTitle('Impuesto'),
            QuickFilterRow(
              keyPrefix: 'statement_sheet_tax_',
              label: 'Impuesto',
              wrap: true,
              options: [
                for (final group in TaxGroup.filterable)
                  (
                    key: group.name,
                    label: group.label,
                    selected: value.groups.contains(group),
                  ),
              ],
              onTap: (key) =>
                  filters.value = value.toggle(TaxGroup.values.byName(key)),
            ),
            if (catalog != null) ...[
              const SizedBox(height: AppSpacing.lg),
              CatalogSelectField(
                fieldKey: 'statement_tax_catalog',
                label: 'Lista completa de impuestos (como en el portal)',
                placeholder: _allTaxes.label,
                options: catalog.hasValue ? options : null,
                value:
                    options
                        .where((option) => option.code == value.taxCode)
                        .firstOrNull ??
                    _allTaxes,
                isLoading: catalog.isLoading,
                errorMessage: catalog.hasError
                    ? failureOf(catalog.error!).message
                    : null,
                onRetry: () => ref.invalidate(statementTaxCatalogProvider),
                onChanged: (option) => filters.value = value.copyWith(
                  taxCode: () =>
                      option.code == _allTaxes.code ? null : option.code,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            const _GroupTitle('Período de las transacciones'),
            SegmentedChoice<StatementPeriod>(
              options: [
                for (final period in StatementPeriod.values)
                  (period, period.label),
              ],
              selected: value.period,
              onSelected: (period) =>
                  filters.value = value.copyWith(period: period),
              keyOf: (period) => 'statement_period_${period.name}',
            ),
            if (value.period == StatementPeriod.custom) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _DateField(
                      fieldKey: 'statement_from',
                      label: 'Desde',
                      value: value.customFrom,
                      onTap: () async {
                        final picked = await _pick(
                          context,
                          initial: value.customFrom,
                          help: 'Seleccionar fecha desde',
                        );
                        if (picked != null) {
                          filters.value = filters.value.copyWith(
                            customFrom: () => picked,
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _DateField(
                      fieldKey: 'statement_to',
                      label: 'Hasta',
                      value: value.customTo,
                      onTap: () async {
                        final picked = await _pick(
                          context,
                          initial: value.customTo,
                          help: 'Seleccionar fecha hasta',
                        );
                        if (picked != null) {
                          filters.value = filters.value.copyWith(
                            customTo: () => picked,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              dateError ?? 'Hasta un año, como en el portal web.',
              key: const Key('statement_period_hint'),
              style: dateError == null
                  ? AppTypography.cardDescription
                  : AppTypography.cardDescription.copyWith(
                      color: AppColors.red600,
                      fontWeight: FontWeight.w600,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Text(text, style: AppTypography.dataValue),
  );
}

/// Una fecha que se elige con el calendario del sistema.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String fieldKey;
  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = value == null ? 'Elegir' : shortDate(value!);
    return Semantics(
      button: true,
      label: '$label: $text',
      excludeSemantics: true,
      child: InkWell(
        key: Key(fieldKey),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const AppIcon(LucideIcons.calendar, size: 18),
          ),
          child: Text(text, style: AppTypography.fieldInput),
        ),
      ),
    );
  }
}
