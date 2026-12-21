import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/company_row.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';

/// Abre la ficha de [company]: la hoja «Empresa» (`FichaEmpresa`) del
/// diseño del 21/11.
///
/// Avatar, nombre y RIF; «Tu rol» y «Desde» (`relationships/me`); al pie,
/// **Cambiar a esta empresa**, que cierra la hoja y llama a [onSwitch], y
/// **Salir de esta empresa** (B-06, desde el 2026-12-07), que cierra la hoja
/// y llama a [onLeave]. Sin [onLeave] no se ofrece.
///
/// Quedan fuera a proposito: el % de participacion y los pendientes (los
/// tiene que dar backend, EMP-20 y EMP-11) y **Marcar como favorita** (sin
/// favoritas por ahora, Ezequiel 2026-11-22).
Future<void> showCompanySheet(
  BuildContext context, {
  required LinkedCompanyDetail company,
  required VoidCallback onSwitch,
  VoidCallback? onLeave,
}) => showAppBottomSheet<void>(
  context,
  title: 'Empresa',
  footer: Builder(
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton.primary(
          key: const Key('company_sheet_switch'),
          label: 'Cambiar a esta empresa',
          icon: LucideIcons.arrowLeftRight,
          showArrow: true,
          onPressed: () {
            Navigator.of(sheet).pop();
            onSwitch();
          },
        ),
        if (onLeave != null) ...[
          const SizedBox(height: AppSpacing.xs),
          AppButton.destructiveGhost(
            key: const Key('company_sheet_leave'),
            label: 'Salir de esta empresa',
            icon: LucideIcons.logOut,
            onPressed: () {
              Navigator.of(sheet).pop();
              onLeave();
            },
          ),
        ],
      ],
    ),
  ),
  child: _CompanySheetBody(company: company),
);

class _CompanySheetBody extends ConsumerWidget {
  const _CompanySheetBody({required this.company});

  final LinkedCompanyDetail company;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mientras carga, o si fallo, no hay fila «Desde»: es un dato de mas,
    // no vale un aviso de error dentro de la ficha.
    final since = ref.watch(companiesSinceProvider).value?[rawRif(company.rif)];
    final role = company.role.trim();

    return Column(
      key: const Key('company_sheet'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CompanyAvatar(
              initials: companyInitials(company.legalName),
              size: 52,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    company.legalName,
                    style: AppTypography.tabSectionTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'RIF ${company.rif}',
                    style: AppTypography.cardDescription,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (role.isNotEmpty || since != null) ...[
          const SizedBox(height: AppSpacing.md),
          DataList(
            rows: [
              if (role.isNotEmpty) ('Tu rol', role),
              if (since != null) ('Desde', dayMonthYear(since)),
            ],
          ),
        ],
      ],
    );
  }
}

/// [date] como `dd/MM/yyyy`.
String dayMonthYear(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
