import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/company_invitations.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';

/// Lo que dice la pieza debajo de **Solicitudes e invitaciones**: primero lo
/// que pide respuesta («Una invitación por responder y una solicitud en
/// espera de aprobación»). `null` si no espera nada.
String? companyWaitingSummary({
  required int invitations,
  required int requests,
}) {
  final invited = invitations == 1
      ? 'una invitación'
      : '$invitations invitaciones';
  final sent = requests == 1 ? 'una solicitud' : '$requests solicitudes';
  final parts = [
    if (invitations > 0) '$invited por responder',
    if (requests > 0) '$sent en espera de aprobación',
  ];
  if (parts.isEmpty) return null;
  final text = parts.join(' y ');
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

/// **Solicitudes e invitaciones**, con el numero en rojo y la frase de lo
/// que espera, y **Vincular otra empresa**: el `AccionesEmpresas` del
/// diseño. Es la misma pieza al pie de la hoja «Cambiar de perfil» y en
/// Perfil › Mis empresas (DECISIONES §11).
///
/// Cuenta las invitaciones pendientes, sin las de empresas que ya son de la
/// persona, y las solicitudes enviadas que esperan aprobacion. Las claves
/// son `<keyPrefix>_requests`, `<keyPrefix>_waiting` y
/// `<keyPrefix>_link_company`.
class CompanyRequestsActions extends ConsumerWidget {
  /// Crea la pieza.
  const CompanyRequestsActions({
    required this.keyPrefix,
    required this.onRequests,
    required this.onLinkCompany,
    super.key,
  });

  /// Prefijo de las claves.
  final String keyPrefix;

  /// Abre Solicitudes e invitaciones.
  final VoidCallback onRequests;

  /// Abre Vincular otra empresa.
  final VoidCallback onLinkCompany;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = ref.watch(sessionLinksProvider).companies;
    final invitations = ref
        .watch(companyInvitationsProvider)
        .where(
          (invitation) =>
              invitation.isPending &&
              !own.any((company) => company.rif == rawRif(invitation.rif)),
        )
        .length;
    final requests = ref.watch(pendingCompanyRequestsProvider).length;
    final summary = companyWaitingSummary(
      invitations: invitations,
      requests: requests,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton.secondary(
          key: Key('${keyPrefix}_requests'),
          label: 'Solicitudes e invitaciones',
          icon: LucideIcons.mailOpen,
          size: AppButtonSize.md,
          badgeCount: invitations + requests,
          onPressed: onRequests,
        ),
        if (summary != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            summary,
            key: Key('${keyPrefix}_waiting'),
            textAlign: TextAlign.center,
            style: AppTypography.cardDescription,
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        AppButton.ghost(
          key: Key('${keyPrefix}_link_company'),
          label: 'Vincular otra empresa',
          icon: LucideIcons.plus,
          size: AppButtonSize.md,
          onPressed: onLinkCompany,
        ),
      ],
    );
  }
}
