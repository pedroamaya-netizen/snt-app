import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/format/search_text.dart';
import 'package:seniat/core/profile/identity_retry.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/company_list.dart';
import 'package:seniat/core/widgets/company_row.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/search_filters.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/widgets/company_sheet.dart';
import 'package:seniat/features/profile/presentation/widgets/leave_company_sheet.dart';

/// Mis empresas: la pantalla `mis-empresas` del diseño del 21/11, para
/// ADMINISTRAR (cambiar de perfil es la hoja del avatar). Se llega desde
/// Perfil › «Ver todas (N)».
///
/// - El buscador «Busca por nombre o RIF» queda fijo arriba al desplazar.
/// - Sin busqueda ni filtros, «Todas» por nombre; con busqueda o filtros,
///   «Resultados (N)».
/// - Con 20 o mas, titulos por letra fijos debajo del buscador y el boton de
///   filtros, con el Rol.
/// - Tocar una empresa abre su ficha, con **Salir de esta empresa** (B-06,
///   desde el 2026-12-07) solo desde la cuenta personal: dentro de una
///   empresa el servidor responde 403.
///
/// Fuera a proposito, porque dependen de backend o de una decision: los
/// filtros rapidos «Todas / Con pendientes», el Estado y «Con mas
/// pendientes» (EMP-11), «Usadas recientemente» y las Favoritas.
class MyCompaniesScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const MyCompaniesScreen({
    required this.onSwitchCompany,
    super.key,
    this.onBack,
  });

  /// Vuelve a Perfil.
  final VoidCallback? onBack;

  /// Cambia a la empresa, por RIF (**Cambiar a esta empresa** de la ficha).
  final ValueChanged<String> onSwitchCompany;

  @override
  ConsumerState<MyCompaniesScreen> createState() => _MyCompaniesScreenState();
}

class _MyCompaniesScreenState extends ConsumerState<MyCompaniesScreen> {
  final _search = TextEditingController();
  final _roles = ValueNotifier<Set<String>>(const {});
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    _roles.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    _roles.value = const {};
    setState(() => _query = '');
  }

  /// Los roles que hay, en el orden en que aparecen por nombre de empresa.
  static List<String> _rolesOf(List<LinkedCompanyDetail> companies) => [
    ...{
      for (final company in companies)
        if (company.role.trim().isNotEmpty) company.role.trim(),
    },
  ];

  static List<LinkedCompanyDetail> _filter(
    List<LinkedCompanyDetail> companies,
    String query,
    Set<String> roles,
  ) => [
    for (final company in companies)
      if ((roles.isEmpty || roles.contains(company.role.trim())) &&
          (query.isEmpty ||
              findInText(company.legalName, query) != null ||
              findInText(company.rif, query, ignoreDashes: true) != null))
        company,
  ];

  Future<void> _openFilters(List<LinkedCompanyDetail> companies) =>
      showAppBottomSheet<void>(
        context,
        title: 'Filtrar empresas',
        footer: ValueListenableBuilder<Set<String>>(
          valueListenable: _roles,
          builder: (context, roles, _) {
            final count = _filter(companies, _query, roles).length;
            return Row(
              children: [
                AppButton.secondary(
                  key: const Key('my_companies_filters_clear'),
                  label: 'Limpiar',
                  expanded: false,
                  onPressed: () => _roles.value = const {},
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: AppButton.primary(
                    key: const Key('my_companies_filters_apply'),
                    label: count == 1
                        ? 'Ver 1 resultado'
                        : 'Ver $count resultados',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            );
          },
        ),
        child: ValueListenableBuilder<Set<String>>(
          valueListenable: _roles,
          builder: (context, roles, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text('Rol', style: AppTypography.dataValue),
              ),
              QuickFilterRow(
                keyPrefix: 'my_companies_role_',
                label: 'Rol',
                wrap: true,
                options: [
                  for (final role in _rolesOf(
                    sortedByName(
                      companies,
                      (company) => company.legalName,
                    ),
                  ))
                    (key: role, label: role, selected: roles.contains(role)),
                ],
                onTap: (role) => _roles.value = roles.contains(role)
                    ? ({...roles}..remove(role))
                    : {...roles, role},
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(linkedCompaniesProvider);
    return InternalScaffold.slivers(
      title: 'Mis empresas',
      subtitle: 'Toca una empresa para ver su ficha.',
      onBack: widget.onBack,
      slivers: switch (companies) {
        AsyncError(:final error) => [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EmptyStateView(
                  icon: LucideIcons.cloudOff,
                  iconColor: AppColors.error,
                  title: 'No pudimos cargar tus empresas',
                  message: failureOf(error).message,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton.primary(
                  key: const Key('my_companies_retry'),
                  label: 'Reintentar',
                  onPressed: () {
                    retryFailedIdentity(ref);
                    ref.invalidate(linkedCompaniesProvider);
                  },
                ),
              ],
            ),
          ),
        ],
        AsyncData(:final value) => [
          ValueListenableBuilder<Set<String>>(
            valueListenable: _roles,
            builder: (context, roles, _) => SliverMainAxisGroup(
              slivers: _list(value, roles),
            ),
          ),
        ],
        _ => const [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: SeniatLoader(width: 72)),
            ),
          ),
        ],
      },
    );
  }

  List<Widget> _list(List<LinkedCompanyDetail> companies, Set<String> roles) {
    if (companies.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: EmptyStateView(
            icon: LucideIcons.building2,
            iconColor: AppColors.textSecondary,
            title: 'Aún no tienes empresas vinculadas',
            message:
                'Cuando una empresa apruebe tu solicitud o aceptes una '
                'invitación, aparecerá aquí.',
          ),
        ),
      ];
    }

    final many = companies.length >= companyLettersFrom;
    final query = _query.trim();
    final filtering = query.isNotEmpty || roles.isNotEmpty;
    final found = sortedByName(
      _filter(companies, query, roles),
      (company) => company.legalName,
    );

    // Salir solo se puede desde la sesion propia (403 dentro de una empresa).
    final canLeave = !ref.watch(sessionLinksProvider).isSwitched;

    Widget row(LinkedCompanyDetail company) => CompanyRow(
      key: Key('my_company_${company.rif}'),
      name: company.legalName,
      rif: company.rif,
      detail: company.role,
      query: query,
      onTap: () => unawaited(
        showCompanySheet(
          context,
          company: company,
          onSwitch: () => widget.onSwitchCompany(company.rif),
          onLeave: canLeave
              ? () => unawaited(confirmLeaveCompany(context, ref, company))
              : null,
        ),
      ),
    );

    final title = filtering ? 'Resultados (${found.length})' : 'Todas';
    return [
      // Fijo arriba al desplazar, con el fondo de la pantalla para que las
      // filas pasen por debajo.
      PinnedHeaderSliver(
        child: ColoredBox(
          color: AppColors.neutral50,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppSearchBar(
              controller: _search,
              onChanged: (text) => setState(() => _query = text),
              fieldKey: 'my_companies_search',
              hint: 'Busca por nombre o RIF',
              activeFilters: roles.length,
              // El filtro de Rol solo sirve con roles distintos.
              onFilters: many && _rolesOf(companies).length > 1
                  ? () => unawaited(_openFilters(companies))
                  : null,
            ),
          ),
        ),
      ),
      if (found.isEmpty)
        SliverToBoxAdapter(
          child: CompanyNoResults(
            key: const Key('my_companies_no_results'),
            linkLabel: 'Limpiar filtros',
            linkKey: const Key('my_companies_clear'),
            onLink: _clear,
          ),
        )
      else if (found.length >= companyLettersFrom && query.isEmpty) ...[
        SliverToBoxAdapter(child: CompanyGroupTitle(title)),
        ...companyLetterSlivers(
          found,
          (company) => company.legalName,
          row,
          background: AppColors.neutral50,
        ),
      ] else
        ...companyGroupSlivers(title, found, row),
    ];
  }
}
