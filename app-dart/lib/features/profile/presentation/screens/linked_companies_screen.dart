import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/cancel_pending_request_sheet.dart';
import 'package:seniat/core/profile/company_invitations.dart';
import 'package:seniat/core/profile/identity_retry.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';

/// Las dos vistas de Empresas.
enum CompaniesView {
  /// Empresas vinculadas.
  companies('Mis empresas'),

  /// Solicitudes e invitaciones.
  requests('Solicitudes');

  const CompaniesView(this.label);

  /// Rotulo del selector.
  final String label;
}

/// Empresas: el `EmpresasPersona` del prototipo v3.
///
/// Las empresas son las reales de la sesion. Las invitaciones tambien
/// (2026-11-18): aceptar crea la relacion y renueva la sesion para que la
/// empresa llegue a la lista; si la renovacion falla, la aceptada se muestra
/// igual, sin «Ir a la empresa», hasta el proximo inicio de sesion.
class LinkedCompaniesScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const LinkedCompaniesScreen({
    super.key,
    this.onBack,
    this.onSwitchProfile,
    this.initialView = CompaniesView.companies,
  });

  /// Vuelve a Perfil.
  final VoidCallback? onBack;

  /// Cambia al perfil de la empresa, por RIF.
  final ValueChanged<String>? onSwitchProfile;

  /// Vista con la que abre.
  final CompaniesView initialView;

  @override
  ConsumerState<LinkedCompaniesScreen> createState() =>
      _LinkedCompaniesScreenState();
}

class _LinkedCompaniesScreenState extends ConsumerState<LinkedCompaniesScreen> {
  late CompaniesView _view = widget.initialView;

  @override
  void initState() {
    super.initState();
    // La persona no recibe aviso de una invitacion nueva, y una solicitud
    // aprobada tiene que renovar la sesion: se vuelven a pedir al entrar,
    // porque los almacenes viven toda la sesion.
    unawaited(ref.read(companyInvitationsProvider.notifier).refresh());
    unawaited(ref.read(pendingCompanyRequestsProvider.notifier).refresh());
  }

  Future<void> _showCompany(LinkedCompanyDetail company) async {
    await showAppBottomSheet<void>(
      context,
      title: 'Detalle de empresa',
      footer: Builder(
        builder: (sheet) => AppButton.primary(
          key: const Key('company_detail_go'),
          label: 'Ir a la empresa',
          showArrow: true,
          onPressed: () {
            Navigator.of(sheet).pop();
            widget.onSwitchProfile?.call(company.rif);
          },
        ),
      ),
      child: DataList(
        rows: [
          ('Empresa', company.legalName),
          ('RIF', company.rif),
          ('Rol', company.role),
          ('Estado', company.status),
        ],
      ),
    );
  }

  Future<void> _showInvitation(CompanyInvitation invitation) async {
    final answer = await showAppBottomSheet<bool>(
      context,
      title: 'Invitación empresarial',
      footer: invitation.isPending
          ? _AnswerButtons(canAccept: !invitation.onlyRejectable)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          DataList(
            rows: [
              ('Empresa', invitation.legalName),
              ('RIF', invitation.rif),
              ('Rol', invitation.role),
              ('Estado', invitation.status.detail),
            ],
          ),
          // Una invitacion de 01 de antes del 26/11 se rechaza, no se acepta
          // (409 `RELATIONSHIP_ROLE_NOT_OFFERABLE`).
          if (invitation.isPending && invitation.onlyRejectable)
            const InfoBanner.info(
              message: RelationshipRoles.legacyLegalRepresentativeMessage,
            ),
        ],
      ),
    );
    if (answer != null && mounted) await _confirm(invitation, accept: answer);
  }

  Future<void> _confirm(
    CompanyInvitation invitation, {
    required bool accept,
  }) async {
    final notifier = ref.read(companyInvitationsProvider.notifier);
    await showAppBottomSheet<void>(
      context,
      title: accept
          ? '¿Aceptar esta invitación?'
          : '¿Rechazar esta invitación?',
      // Mientras espera no se cierra arrastrando ni tocando fuera:
      // «Cancelar» la cierra.
      enableDrag: false,
      isDismissible: false,
      child: _AnswerSheet(
        invitation: invitation,
        accept: accept,
        onAnswer: () =>
            accept ? notifier.accept(invitation) : notifier.reject(invitation),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(linkedCompaniesProvider);
    final invitations = ref.watch(companyInvitationsProvider);
    final requests = ref.watch(pendingCompanyRequestsProvider);

    return InternalScaffold(
      title: 'Empresas',
      subtitle: 'Consulta tus empresas y gestiona tus autorizaciones.',
      onBack: widget.onBack,
      children: [
        SegmentedChoice<CompaniesView>(
          options: [
            for (final view in CompaniesView.values) (view, view.label),
          ],
          selected: _view,
          keyOf: (view) => 'companies_view_${view.name}',
          onSelected: (view) => setState(() => _view = view),
        ),
        if (_view == CompaniesView.companies) ...[
          ...switch (companies) {
            AsyncLoading() => const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(child: SeniatLoader(width: 72)),
              ),
            ],
            AsyncError(:final error) => [
              EmptyStateView(
                icon: LucideIcons.cloudOff,
                iconColor: AppColors.error,
                title: 'No pudimos cargar tus empresas',
                message: failureOf(error).message,
              ),
              AppButton.primary(
                key: const Key('linked_companies_retry_button'),
                label: 'Reintentar',
                onPressed: () {
                  retryFailedIdentity(ref);
                  ref.invalidate(linkedCompaniesProvider);
                },
              ),
            ],
            AsyncData(:final value) => _companies(value, invitations),
          },
          // Sin «Vincular otra empresa» aqui (diseño del 21/11): vive en la
          // pieza de Perfil y de la hoja «Cambiar de perfil».
        ] else ...[
          TabSection(
            title: 'Solicitudes enviadas',
            child: requests.isEmpty
                ? const AppCard(
                    child: Text(
                      'No tienes solicitudes enviadas.',
                      textAlign: TextAlign.center,
                      style: AppTypography.optionTitle,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, request) in requests.indexed) ...[
                        if (index > 0) const SizedBox(height: AppSpacing.sm),
                        ListRow(
                          key: Key('linked_companies_request_${request.rif}'),
                          icon: LucideIcons.send,
                          tone: IconTone.warning,
                          title: request.companyLabel,
                          description: request.legalName == null
                              ? 'Rol ${request.role.toLowerCase()}'
                              : 'RIF ${request.rif}, rol '
                                    '${request.role.toLowerCase()}',
                          trailing: const StatusTag(
                            label: 'Pendiente',
                            tone: StatusTone.warning,
                          ),
                          // Sin id (registrada en el alta y sin cargar del
                          // backend) no se puede cancelar.
                          onTap: request.canCancel
                              ? () => unawaited(
                                  showCancelPendingRequestSheet(
                                    context,
                                    ref,
                                    request,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ],
                  ),
          ),
          // Sin invitaciones no hay seccion, como en el diseño.
          if (invitations.isNotEmpty)
            TabSection(
              title: 'Invitaciones recibidas',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final invitation in invitations)
                    _InvitationCard(
                      invitation: invitation,
                      onDetail: () => unawaited(_showInvitation(invitation)),
                      onAnswer: (accept) =>
                          unawaited(_confirm(invitation, accept: accept)),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  List<Widget> _companies(
    List<LinkedCompanyDetail> companies,
    List<CompanyInvitation> invitations,
  ) {
    final accepted = invitations.where(
      (i) =>
          i.status == CompanyInvitationStatus.accepted &&
          !companies.any((c) => c.rif == i.rif),
    );
    if (companies.isEmpty && accepted.isEmpty) {
      return const [
        EmptyStateView(
          icon: LucideIcons.building2,
          iconColor: AppColors.textSecondary,
          title: 'Aún no tienes empresas vinculadas',
          message:
              'Cuando una empresa apruebe tu solicitud o aceptes una '
              'invitación, aparecerá aquí.',
        ),
      ];
    }
    return [
      GroupedList(
        rows: [
          for (final company in companies)
            ListRow(
              key: Key('linked_company_${company.rif}'),
              icon: LucideIcons.building2,
              title: company.legalName,
              description: '${company.rif}. Rol: ${company.role}',
              trailing: StatusTag(
                label: company.status,
                tone: StatusTone.success,
              ),
              onTap: () => unawaited(_showCompany(company)),
            ),
          for (final invitation in accepted)
            ListRow(
              key: Key('linked_company_${invitation.rif}'),
              icon: LucideIcons.building2,
              title: invitation.legalName,
              description: '${invitation.rif}. Rol: ${invitation.role}',
              trailing: const StatusTag(
                label: 'Activo',
                tone: StatusTone.success,
              ),
            ),
        ],
      ),
    ];
  }
}

/// Confirmacion de aceptar o rechazar una invitacion, contra la API.
///
/// Rechazar va sin motivo, como el diseño SeniatApp 3: la API lo hace
/// opcional desde el 2026-12-04 (antes lo exigia, y la hoja lo pedia).
/// Mientras espera, los botones quedan apagados. Un fallo se queda en la
/// hoja con el texto del servidor, para reintentar; lo que termino se avisa
/// y cierra la hoja.
class _AnswerSheet extends StatefulWidget {
  const _AnswerSheet({
    required this.invitation,
    required this.accept,
    required this.onAnswer,
  });

  final CompanyInvitation invitation;
  final bool accept;
  final Future<Result<AnswerInvitationOutcome>> Function() onAnswer;

  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState extends State<_AnswerSheet> {
  bool _sending = false;
  String? _error;

  Future<void> _send() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await widget.onAnswer();
    if (!mounted) return;
    switch (result) {
      // El aviso antes de cerrar: vive en el `Overlay` raiz y sobrevive a la
      // hoja, pero despues de cerrarla este `context` ya no sirve.
      case Success(value: InvitationAnswered()):
        if (widget.accept) {
          showAppToast(
            context,
            'Invitación aceptada',
            text: 'La empresa ya está disponible en Mis empresas.',
          );
        } else {
          showAppToast(
            context,
            'Invitación rechazada',
            text: 'No se habilitó acceso empresarial.',
          );
        }
        Navigator.of(context).pop();
      case Success(value: InvitationNoLongerPending()):
        showAppToast(
          context,
          'La invitación ya no está pendiente',
          text: 'La empresa la canceló o ya fue respondida.',
        );
        Navigator.of(context).pop();
      case Error(:final failure):
        setState(() {
          _sending = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final invitation = widget.invitation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DataList(
          rows: [
            ('Empresa', invitation.legalName),
            ('RIF', invitation.rif),
            ('Rol ofrecido', invitation.role),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          widget.accept
              ? 'El acceso será personal y trazable. La empresa aparecerá en '
                    'Mis empresas.'
              : 'No se creará una vinculación ni se dará acceso empresarial.',
          style: AppTypography.cardDescription,
        ),
        if (_error case final message?) ...[
          const SizedBox(height: AppSpacing.sm),
          InfoBanner.error(
            key: const Key('invitation_error'),
            message: message,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (widget.accept)
          AppButton.primary(
            key: const Key('invitation_confirm'),
            label: 'Confirmar',
            isLoading: _sending,
            onPressed: _sending ? null : () => unawaited(_send()),
          )
        else
          AppButton.error(
            key: const Key('invitation_confirm'),
            label: 'Confirmar',
            isLoading: _sending,
            onPressed: _sending ? null : () => unawaited(_send()),
          ),
        const SizedBox(height: AppSpacing.xs),
        AppButton.ghost(
          key: const Key('invitation_back'),
          label: 'Cancelar',
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Aceptar o rechazar, en la hoja de la invitacion. Devuelve la respuesta.
class _AnswerButtons extends StatelessWidget {
  const _AnswerButtons({required this.canAccept});

  /// `false` con una invitacion de 01 de antes del 26/11: solo se rechaza.
  final bool canAccept;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (canAccept) ...[
          Expanded(
            child: AppButton.primary(
              key: const Key('invitation_sheet_accept'),
              label: 'Aceptar',
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Expanded(
          child: AppButton.destructiveGhost(
            key: const Key('invitation_sheet_reject'),
            label: 'Rechazar',
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
      ],
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    required this.invitation,
    required this.onDetail,
    required this.onAnswer,
  });

  final CompanyInvitation invitation;
  final VoidCallback onDetail;
  final ValueChanged<bool> onAnswer;

  StatusTone get _tone => switch (invitation.status) {
    CompanyInvitationStatus.pending => StatusTone.warning,
    CompanyInvitationStatus.accepted => StatusTone.success,
    CompanyInvitationStatus.rejected => StatusTone.error,
  };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invitation.legalName,
                      style: AppTypography.optionTitle,
                    ),
                    Text(
                      '${invitation.rif}, ${invitation.role}',
                      style: AppTypography.cardDescription,
                    ),
                    Text(
                      'Invitación: ${invitation.date}',
                      style: AppTypography.cardDescription,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: StatusTag(label: invitation.status.label, tone: _tone),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: AppTextLink(
              key: const Key('invitation_detail'),
              label: 'Ver detalle',
              onPressed: onDetail,
            ),
          ),
          if (invitation.isPending)
            Row(
              children: [
                if (!invitation.onlyRejectable) ...[
                  Expanded(
                    child: AppButton.primary(
                      key: const Key('invitation_accept'),
                      label: 'Aceptar',
                      size: AppButtonSize.md,
                      onPressed: () => onAnswer(true),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: AppButton.destructiveGhost(
                    key: const Key('invitation_reject'),
                    label: 'Rechazar',
                    onPressed: () => onAnswer(false),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
