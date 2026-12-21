import 'package:flutter/material.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/status_tag.dart';

/// «Tus empresas» de «Activa tu cuenta» (`Empresas` de
/// `grupos/activar.tsx`): las empresas de la persona con su estado real
/// (B-35).
///
/// La usan «Tu cuenta» (con [withNotice]) y el final «Tu cuenta está
/// activa». Una empresa sin activar dice «Sin activar», nunca «Vinculada».
/// Sin empresas no pinta nada.
class PersonCompaniesSection extends StatelessWidget {
  /// Crea la seccion.
  const PersonCompaniesSection({
    required this.companies,
    this.withNotice = false,
    super.key,
  });

  /// Empresas ya leidas.
  final PersonCompanies companies;

  /// `true` para el aviso de donde salieron y donde se ven despues. Si
  /// alguna esta sin activar, dice tambien como activarla (Ezequiel,
  /// 2026-11-30).
  final bool withNotice;

  /// Aviso del diseno.
  static const notice =
      'Las encontramos en el SAREN con tu cédula. Al terminar, las ves en '
      '**Mis empresas** con tu rol.';

  /// Lo que se agrega al aviso si alguna esta sin activar.
  static const unactivatedNotice =
      ' Las que dicen **Sin activar** las activas desde **Mis empresas**.';

  @override
  Widget build(BuildContext context) {
    if (companies.items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Tus empresas', style: AppTypography.sectionTitle),
        const SizedBox(height: AppSpacing.sm),
        GroupedList(
          rows: [
            for (final company in companies.items)
              ListRow(
                icon: LucideIcons.building2,
                title: company.legalName,
                description: [
                  'RIF ${company.rif}',
                  if (company.roleLabel.isNotEmpty) company.roleLabel,
                ].join(', '),
                trailing: company.activated
                    ? const StatusTag(
                        label: 'Vinculada',
                        tone: StatusTone.success,
                      )
                    : const StatusTag(
                        label: 'Sin activar',
                        tone: StatusTone.neutral,
                      ),
              ),
          ],
        ),
        if (withNotice) ...[
          const SizedBox(height: AppSpacing.md),
          InfoBanner.info(
            message: companies.hasUnactivated
                ? notice + unactivatedNotice
                : notice,
          ),
        ],
      ],
    );
  }
}
