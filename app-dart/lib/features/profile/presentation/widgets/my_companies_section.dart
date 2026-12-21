import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/company_requests_actions.dart';
import 'package:seniat/core/profile/identity_retry.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/company_list.dart';
import 'package:seniat/core/widgets/company_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';

/// Cuantas empresas muestra Perfil antes de «Ver todas (N)».
const _preview = 3;

/// Perfil › Mis empresas: la `MisEmpresasEnPerfil` del diseño del 21/11.
///
/// Crece con la cantidad:
/// - sin empresas, «Tus empresas aparecerán aquí cuando una te dé acceso.»;
/// - con una, su tarjeta con **Cambiar a esta empresa**;
/// - con dos o mas, «Mis empresas (N)», las tres primeras por nombre (tocar
///   una cambia de perfil) y «Ver todas (N)», que abre la pantalla Mis
///   empresas.
///
/// Debajo, la misma pieza que el pie de la hoja «Cambiar de perfil»:
/// **Solicitudes e invitaciones** y **Vincular otra empresa**. Solo va en el
/// perfil personal.
class MyCompaniesSection extends ConsumerWidget {
  /// Crea la seccion.
  const MyCompaniesSection({
    required this.onSwitchCompany,
    required this.onSeeAll,
    required this.onRequests,
    required this.onLinkCompany,
    super.key,
  });

  /// Cambia a la empresa, por RIF.
  final ValueChanged<String> onSwitchCompany;

  /// Abre la pantalla Mis empresas.
  final VoidCallback onSeeAll;

  /// Abre Solicitudes e invitaciones.
  final VoidCallback onRequests;

  /// Abre Vincular otra empresa.
  final VoidCallback onLinkCompany;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companies = ref.watch(linkedCompaniesProvider);
    final count = companies.value?.length ?? 0;
    final many = !companies.hasError && count >= 2;

    return TabSection(
      key: const Key('profile_companies_section'),
      title: many ? 'Mis empresas ($count)' : 'Mis empresas',
      actionLabel: many ? 'Ver todas ($count)' : null,
      onAction: onSeeAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          switch (companies) {
            AsyncError(:final error) => _Failed(
              message: failureOf(error).message,
              onRetry: () {
                retryFailedIdentity(ref);
                ref.invalidate(linkedCompaniesProvider);
              },
            ),
            AsyncData(:final value) => _body(value),
            _ => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(child: SeniatLoader(width: 56)),
            ),
          },
          const SizedBox(height: 12),
          CompanyRequestsActions(
            keyPrefix: 'profile_companies',
            onRequests: onRequests,
            onLinkCompany: onLinkCompany,
          ),
        ],
      ),
    );
  }

  Widget _body(List<LinkedCompanyDetail> companies) => switch (companies) {
    [] => const Text(
      'Tus empresas aparecerán aquí cuando una te dé acceso.',
      key: Key('profile_companies_empty'),
      style: AppTypography.tabSubtitle,
    ),
    [final company] => _SingleCompany(
      company: company,
      onSwitch: () => onSwitchCompany(company.rif),
    ),
    _ => CompanyGroupCard(
      rows: [
        for (final company in sortedByName(
          companies,
          (company) => company.legalName,
        ).take(_preview))
          CompanyRow(
            key: Key('profile_company_${company.rif}'),
            name: company.legalName,
            rif: company.rif,
            detail: company.role,
            onTap: () => onSwitchCompany(company.rif),
          ),
      ],
    ),
  };
}

/// La unica empresa: avatar, nombre, «RIF J000000011, accionista» y
/// **Cambiar a esta empresa**.
class _SingleCompany extends StatelessWidget {
  const _SingleCompany({required this.company, required this.onSwitch});

  final LinkedCompanyDetail company;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    final role = company.role.trim();
    return AppCard(
      key: Key('profile_company_${company.rif}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CompanyAvatar(
                initials: companyInitials(company.legalName),
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(company.legalName, style: AppTypography.optionTitle),
                    const SizedBox(height: 2),
                    Text(
                      role.isEmpty
                          ? 'RIF ${company.rif}'
                          : 'RIF ${company.rif}, ${role.toLowerCase()}',
                      style: AppTypography.cardDescription,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppButton.secondary(
            key: const Key('profile_company_switch'),
            label: 'Cambiar a esta empresa',
            icon: LucideIcons.arrowLeftRight,
            size: AppButtonSize.md,
            onPressed: onSwitch,
          ),
        ],
      ),
    );
  }
}

/// No se pudo leer la lista: el mensaje y **Reintentar**.
class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(message, style: AppTypography.tabSubtitle),
      AppTextLink(
        key: const Key('profile_companies_retry'),
        label: 'Reintentar',
        onPressed: onRetry,
      ),
    ],
  );
}
