import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/company_session/company_session_unavailable.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/widgets/company_scaffold.dart';

/// Aviso de solo lectura en Usuarios autorizados.
const _readOnly =
    'Tu cargo en la empresa te permite consultar. Aprobar, invitar y revocar '
    'accesos depende del cargo de cada persona.';

/// Aviso en la hoja de la propia solicitud.
const _ownRequest = 'Es tu solicitud: la aprueba otra persona de la empresa.';

/// Reporta el resultado de una operacion sobre la API: [success] si salio
/// bien y, si no, el mensaje del fallo.
void _report(
  BuildContext context,
  Result<void> result, {
  required String success,
  String? text,
}) {
  switch (result) {
    case Success():
      showAppToast(context, success, text: text);
    case Error(:final failure):
      showAppToast(
        context,
        'No se pudo completar',
        text: failure.message,
        tone: AppToastTone.error,
      );
  }
}

/// Estado de la hoja de [_confirmRemote]: el motivo y si espera respuesta.
class _RemoteSheetState extends ChangeNotifier {
  final reason = TextEditingController();
  bool busy = false;

  void setBusy({required bool value}) {
    busy = value;
    notifyListeners();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }
}

/// Hoja de confirmacion de algo que llama a la API.
///
/// La hoja sigue abierta mientras [run] espera, con los botones apagados, y
/// se cierra con su resultado. Con [askReason] ofrece «Motivo (opcional)»,
/// hasta 250 caracteres: [run] recibe `null` si quedo en blanco (la API lo
/// hace opcional desde el 2026-12-04). Devuelve `null` si se cancela.
Future<Result<void>?> _confirmRemote(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
  required Future<Result<void>> Function(String? reason) run,
  bool destructive = false,
  bool askReason = false,
  String? footnote,
}) async {
  final form = _RemoteSheetState();
  final result = await showAppBottomSheet<Result<void>>(
    context,
    title: title,
    // Mientras espera no se puede cerrar: ni arrastrando ni por la barrera.
    enableDrag: false,
    isDismissible: false,
    footer: Builder(
      builder: (sheet) => ListenableBuilder(
        listenable: form,
        builder: (_, _) {
          final enabled = !form.busy;
          Future<void> go() async {
            if (form.busy) return;
            form.setBusy(value: true);
            final reason = form.reason.text.trim();
            final outcome = await run(reason.isEmpty ? null : reason);
            if (sheet.mounted) Navigator.of(sheet).pop(outcome);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (destructive)
                AppButton.error(
                  key: const Key('people_confirm'),
                  label: action,
                  isLoading: form.busy,
                  onPressed: enabled ? () => unawaited(go()) : null,
                )
              else
                AppButton.primary(
                  key: const Key('people_confirm'),
                  label: action,
                  isLoading: form.busy,
                  onPressed: enabled ? () => unawaited(go()) : null,
                ),
              const SizedBox(height: AppSpacing.xs),
              AppButton.secondary(
                key: const Key('people_cancel'),
                label: 'Volver',
                onPressed: form.busy ? null : () => Navigator.of(sheet).pop(),
              ),
            ],
          );
        },
      ),
    ),
    child: _DisposeWith(
      form: form,
      child: ListenableBuilder(
        listenable: form,
        builder: (_, _) => PopScope(
          canPop: !form.busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(text, style: AppTypography.paragraph),
              if (askReason) ...[
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  key: const Key('people_reason'),
                  label: 'Motivo (opcional)',
                  controller: form.reason,
                  enabled: !form.busy,
                  maxLines: 3,
                  maxLength: 250,
                ),
              ],
              if (footnote != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(footnote, style: AppTypography.cardDescription),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  return result;
}

/// Libera [form] cuando la hoja sale del arbol, no cuando se llama a `pop`:
/// la animacion de cierre sigue usando el campo.
class _DisposeWith extends StatefulWidget {
  const _DisposeWith({required this.form, required this.child});

  final _RemoteSheetState form;
  final Widget child;

  @override
  State<_DisposeWith> createState() => _DisposeWithState();
}

class _DisposeWithState extends State<_DisposeWith> {
  @override
  void dispose() {
    widget.form.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Pinta [access] con datos, en carga o con el error y su Reintentar.
List<Widget> _accessStates(
  WidgetRef ref,
  AsyncValue<CompanyAccess> access,
  String scope,
  List<Widget> Function(CompanyAccess access) data,
) {
  // `hasError` va primero: con un error, `value` conserva el dato anterior.
  final value = access.value;
  if (value != null && !access.hasError) return data(value);
  if (access.hasError) {
    return [
      EmptyStateView(
        icon: LucideIcons.users,
        iconColor: AppColors.error,
        title: 'No pudimos cargar los accesos',
        message: failureOf(access.error!).message,
      ),
      AppButton.primary(
        key: const Key('people_retry'),
        label: 'Reintentar',
        onPressed: () => ref.invalidate(companyAccessProvider(scope)),
      ),
    ];
  }
  return const [SeniatLoadingView()];
}

/// Hoja de confirmacion. Devuelve `true` si se confirma.
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
  bool destructive = false,
}) async {
  final confirmed = await showAppBottomSheet<bool>(
    context,
    title: title,
    footer: Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (destructive)
            AppButton.error(
              key: const Key('people_confirm'),
              label: action,
              onPressed: () => Navigator.of(sheet).pop(true),
            )
          else
            AppButton.primary(
              key: const Key('people_confirm'),
              label: action,
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
          const SizedBox(height: AppSpacing.xs),
          AppButton.secondary(
            label: 'Volver',
            onPressed: () => Navigator.of(sheet).pop(false),
          ),
        ],
      ),
    ),
    child: Text(text, style: AppTypography.paragraph),
  );
  return confirmed ?? false;
}

/// Lo que se pide cambiar de un miembro: su cargo, su marca de administrador
/// de accesos o los dos. `null` es «no se toca».
typedef _MemberChange = ({RoleOption? role, bool? accessAdmin});

/// Hoja «Cambiar rol» (T1 MR 2): la marca de administrador de accesos para
/// cualquiera y, si [CompanyMember.canChangeCargo], los cargos que la empresa
/// puede ofrecer (`purpose=INVITE`) con lo que hace cada uno. Devuelve solo lo
/// que cambio, o `null` si no cambio nada.
Future<_MemberChange?> _chooseMemberChange(
  BuildContext context,
  CompanyMember member,
) {
  var admin = member.accessAdmin;
  RoleOption? role;
  return showAppBottomSheet<_MemberChange>(
    context,
    title: 'Cambiar rol',
    child: Consumer(
      builder: (context, ref, _) => StatefulBuilder(
        builder: (sheet, setState) {
          final roles = member.canChangeCargo
              ? ref.watch(companyInvitableRolesProvider)
              : null;
          final options = roles?.value;
          // Por codigo: `member.role` une todos sus cargos.
          final current =
              role ??
              options
                  ?.where((o) => o.code == member.changeableRoleCode)
                  .firstOrNull;
          final roleChanged =
              role != null && role!.code != member.changeableRoleCode;
          final changed = admin != member.accessAdmin || roleChanged;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              AppCheckbox(
                key: const Key('people_access_admin'),
                value: admin,
                label: 'Administra los accesos',
                onChanged: (value) => setState(() => admin = value),
              ),
              const Text(
                'Invita, aprueba, cancela invitaciones y revoca accesos. No '
                'cambia los datos de la empresa ni paga.',
                style: AppTypography.cardDescription,
              ),
              if (roles != null) ...[
                const SizedBox(height: AppSpacing.xs),
                const Text('Cargo', style: AppTypography.optionTitle),
                if (roles.hasError)
                  InfoBanner.error(message: failureOf(roles.error!).message)
                else if (options == null)
                  const Center(child: SeniatLoader(width: 56))
                else
                  for (final option in options)
                    ChoiceRadioCard(
                      key: Key('people_change_role_${option.code}'),
                      title: option.label,
                      description: option.summary,
                      selected: option.code == current?.code,
                      onTap: () => setState(() => role = option),
                    ),
              ],
              const SizedBox(height: AppSpacing.xs),
              AppButton.primary(
                key: const Key('people_change_save'),
                label: 'Guardar cambios',
                onPressed: changed
                    ? () => Navigator.of(sheet).pop((
                        role: roleChanged ? role : null,
                        accessAdmin: admin == member.accessAdmin ? null : admin,
                      ))
                    : null,
              ),
            ],
          );
        },
      ),
    ),
  );
}

enum _PeopleTab { users, requests }

/// Usuarios autorizados: las `PersonasAccesos` del prototipo v3.
class AuthorizedUsersScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const AuthorizedUsersScreen({
    super.key,
    this.onBack,
    this.onInvite,
    this.onMember,
    this.showRequests = false,
  });

  /// Vuelve al menu.
  final VoidCallback? onBack;

  /// Si abre en la pestaña Solicitudes y no en Usuarios: es a donde lleva el
  /// aviso de una solicitud de acceso nueva.
  final bool showRequests;

  /// Abre Invitar usuario.
  ///
  /// `null` deja el boton deshabilitado y oculta "Invitaciones por aceptar".
  /// Del 2026-11-17 al 2026-11-18 el router no lo pasaba: backend no tenia
  /// invitaciones.
  final VoidCallback? onInvite;

  /// Abre el detalle de una persona, por id.
  final ValueChanged<String>? onMember;

  @override
  ConsumerState<AuthorizedUsersScreen> createState() =>
      _AuthorizedUsersScreenState();
}

class _AuthorizedUsersScreenState extends ConsumerState<AuthorizedUsersScreen> {
  late _PeopleTab _tab = widget.showRequests
      ? _PeopleTab.requests
      : _PeopleTab.users;

  CompanyAccessNotifier get _notifier =>
      ref.read(companyAccessProvider(ref.read(companyScopeProvider)).notifier);

  @override
  void initState() {
    super.initState();
    // Al entrar se vuelve a leer: los accesos viven toda la sesion, y sin
    // esto una solicitud que llego despues de la primera lectura no se
    // veria. La primera vez ya esta cargando y no se lee dos veces.
    final scope = ref.read(companyScopeProvider);
    if (!ref.read(companyAccessProvider(scope)).isLoading) {
      unawaited(_notifier.refresh());
    }
  }

  Future<void> _showRequest(AccessEntry request) async {
    if (request.isOwn) {
      await showAppBottomSheet<void>(
        context,
        title: request.name,
        footer: Builder(
          builder: (sheet) => AppButton.secondary(
            key: const Key('people_close_request'),
            label: 'Cerrar',
            onPressed: () => Navigator.of(sheet).pop(),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            _EntryDetail(
              entry: request,
              kind: 'Solicitud recibida',
              state: 'Pendiente',
            ),
            // Nadie resuelve su propia solicitud (409
            // `RELATIONSHIP_RESOLVE_OWN_REQUEST`).
            const InfoBanner.info(message: _ownRequest),
          ],
        ),
      );
      return;
    }
    // Una solicitud de 01 de antes del 26/11 se rechaza, no se aprueba (409
    // `RELATIONSHIP_ROLE_NOT_OFFERABLE`).
    final onlyReject = request.onlyRejectable;
    final approve = await showAppBottomSheet<bool>(
      context,
      title: request.name,
      footer: Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!onlyReject) ...[
              AppButton.primary(
                key: const Key('people_approve'),
                label: 'Aprobar',
                icon: LucideIcons.check,
                onPressed: () => Navigator.of(sheet).pop(true),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            AppButton.destructiveGhost(
              key: const Key('people_reject'),
              label: 'Rechazar',
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          _EntryDetail(
            entry: request,
            kind: 'Solicitud recibida',
            state: 'Pendiente',
          ),
          if (onlyReject)
            const InfoBanner.info(
              message: RelationshipRoles.legacyLegalRepresentativeMessage,
            ),
        ],
      ),
    );
    if (approve == null || !mounted) return;

    if (approve) {
      final result = await _confirmRemote(
        context,
        title: '¿Aprobar esta solicitud?',
        text: 'La persona tendrá un vínculo activo con el rol solicitado.',
        action: 'Aprobar',
        run: (_) => _notifier.approve(request),
      );
      if (result == null || !mounted) return;
      _report(
        context,
        result,
        success: 'Solicitud aprobada',
        text: '${request.name} ya tiene acceso a la empresa.',
      );
    } else {
      final result = await _confirmRemote(
        context,
        title: '¿Rechazar esta solicitud?',
        text: 'La acción queda registrada en el historial.',
        action: 'Rechazar',
        destructive: true,
        askReason: true,
        run: (reason) => _notifier.reject(request, reason: reason),
      );
      if (result == null || !mounted) return;
      _report(context, result, success: 'Solicitud rechazada');
    }
  }

  Future<void> _showInvitation(AccessEntry invitation) async {
    final canCancel = ref.read(
      companyCanProvider(CompanyAction.cancelInvitations),
    );
    final cancel = await showAppBottomSheet<bool>(
      context,
      title: invitation.name,
      footer: Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canCancel) ...[
              AppButton.destructiveGhost(
                key: const Key('people_cancel_invitation'),
                label: 'Cancelar invitación',
                onPressed: () => Navigator.of(sheet).pop(true),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            AppButton.secondary(
              key: const Key('people_close_invitation'),
              label: 'Cerrar',
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      ),
      child: _EntryDetail(
        entry: invitation,
        kind: 'Invitación enviada',
        state: 'Pendiente de aceptación',
      ),
    );
    if (!(cancel ?? false) || !mounted) return;
    CancelInvitationResult? outcome;
    final result = await _confirmRemote(
      context,
      title: '¿Cancelar esta invitación?',
      text: 'La acción queda registrada en el historial.',
      action: 'Cancelar invitación',
      destructive: true,
      run: (_) async {
        final cancelled = await _notifier.cancelInvitation(invitation);
        return switch (cancelled) {
          Success(:final value) => () {
            outcome = value;
            return const Success<void>(null);
          }(),
          Error(:final failure) => Error<void>(failure),
        };
      },
    );
    if (result == null || !mounted) return;
    if (outcome == CancelInvitationResult.noLongerPending) {
      showAppToast(
        context,
        'La invitación ya no estaba pendiente',
        text: 'La persona ya la respondió.',
      );
      return;
    }
    _report(context, result, success: 'Invitación cancelada');
  }

  Future<void> _reset() async {
    final confirmed = await _confirm(
      context,
      title: '¿Restablecer los datos de la demo?',
      text: 'Se restauran las invitaciones, solicitudes y vínculos de prueba.',
      action: 'Restablecer',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    _notifier.reset();
    showAppToast(context, 'Datos restablecidos');
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(companyScopeProvider);
    final accessState = ref.watch(companyAccessProvider(scope));
    final canApprove = ref.watch(
      companyCanProvider(CompanyAction.approveAccessRequests),
    );
    final canInvite = ref.watch(companyCanProvider(CompanyAction.inviteUsers));
    final canRevoke = ref.watch(companyCanProvider(CompanyAction.revokeUsers));
    // Ve a todos quien administra algo; el resto, solo su propia fila.
    final admin = canApprove || canInvite || canRevoke;
    final session = ref.watch(companySessionProvider);
    // Sin los permisos todavia no se sabe que mostrar: «solo lectura» seria
    // mentira para quien administra.
    if (session.isLoading) {
      return CompanyScaffold(
        title: 'Usuarios autorizados',
        onBack: widget.onBack,
        childrenBuilder: (context, workspace) => const [SeniatLoadingView()],
      );
    }
    final sessionFailed = session.hasError;

    return CompanyScaffold(
      title: 'Usuarios autorizados',
      onBack: widget.onBack,
      childrenBuilder: (context, workspace) => _accessStates(
        ref,
        accessState,
        scope,
        (access) {
          final requests = access.requests.length;
          final members = access.activeMembers
              .where((m) => admin || m.isSelf)
              .toList();

          return [
            if (sessionFailed)
              const CompanySessionUnavailable()
            else if (!admin)
              const InfoBanner.info(
                title: 'Vista de solo lectura',
                // Los permisos salen de los cargos vigentes (T1): cada
                // cargo puede cosas distintas, asi que no se nombra quien.
                message: _readOnly,
              ),
            SegmentedChoice<_PeopleTab>(
              options: [
                (_PeopleTab.users, 'Usuarios'),
                (
                  _PeopleTab.requests,
                  canApprove && requests > 0
                      ? 'Solicitudes ($requests)'
                      : 'Solicitudes',
                ),
              ],
              selected: _tab,
              keyOf: (tab) => 'people_tab_${tab.name}',
              onSelected: (tab) => setState(() => _tab = tab),
            ),
            if (canInvite)
              AppButton.secondary(
                key: const Key('people_invite_button'),
                label: 'Invitar usuario',
                icon: LucideIcons.userPlus,
                onPressed: widget.onInvite,
              ),
            ...switch (_tab) {
              _PeopleTab.users => _users(
                members,
                access,
                admin: admin,
                canInvite: canInvite,
              ),
              _PeopleTab.requests =>
                sessionFailed
                    ? const <Widget>[]
                    : _requests(access, admin: canApprove),
            },
          ];
        },
      ),
    );
  }

  List<Widget> _users(
    List<CompanyMember> members,
    CompanyAccess access, {
    required bool admin,
    required bool canInvite,
  }) {
    return [
      TabSection(
        title: 'Usuarios activos (${members.length})',
        child: members.isEmpty
            ? const EmptyStateView(
                icon: LucideIcons.users,
                iconColor: AppColors.textSecondary,
                title: 'Aún no hay usuarios autorizados',
                message: 'Cuando alguien tenga acceso, aparecerá aquí.',
              )
            : GroupedList(
                rows: [
                  for (final member in members)
                    ListRow(
                      key: Key('people_member_${member.id}'),
                      leading: AppInitialsAvatar.soft(fullName: member.name),
                      title: member.name,
                      description:
                          '${member.roleWithAccess}, ${member.document}',
                      trailing: member.isSelf && admin
                          ? const StatusTag(label: 'Tú', dot: false)
                          : null,
                      onTap: () => widget.onMember?.call(member.id),
                    ),
                ],
              ),
      ),
      if (canInvite && widget.onInvite != null)
        TabSection(
          title: 'Invitaciones por aceptar (${access.invitations.length})',
          child: access.invitations.isEmpty
              ? AppCard(
                  child: Column(
                    children: [
                      const Text(
                        'No hay invitaciones pendientes',
                        textAlign: TextAlign.center,
                        style: AppTypography.optionTitle,
                      ),
                      AppTextLink(
                        label: 'Invitar usuario',
                        onPressed: widget.onInvite,
                      ),
                    ],
                  ),
                )
              : GroupedList(
                  rows: [
                    for (final invitation in access.invitations)
                      ListRow(
                        key: Key('people_invitation_${invitation.id}'),
                        leading: AppInitialsAvatar.soft(
                          fullName: invitation.name,
                        ),
                        title: invitation.name,
                        description:
                            '${invitation.role}, ${invitation.document}. '
                            'Enviada el ${invitation.date}',
                        trailing: const StatusTag(label: 'Por aceptar'),
                        onTap: () => unawaited(_showInvitation(invitation)),
                      ),
                  ],
                ),
        ),
    ];
  }

  List<Widget> _requests(CompanyAccess access, {required bool admin}) {
    if (!admin) {
      return const [
        EmptyStateView(
          icon: LucideIcons.shield,
          iconColor: AppColors.textSecondary,
          title: 'Las aprueba la empresa',
          message:
              'Aquí verás las solicitudes cuando tu rol permita '
              'aprobarlas.',
        ),
      ];
    }
    return [
      TabSection(
        title: 'Solicitudes recibidas',
        child: access.requests.isEmpty
            ? const AppCard(
                child: Text(
                  'Sin solicitudes por revisar',
                  textAlign: TextAlign.center,
                  style: AppTypography.optionTitle,
                ),
              )
            : GroupedList(
                rows: [
                  for (final request in access.requests)
                    ListRow(
                      key: Key('people_request_${request.id}'),
                      leading: AppInitialsAvatar.soft(fullName: request.name),
                      title: request.name,
                      description:
                          '${request.document}, '
                          '${request.role.toLowerCase()}. Solicitud del '
                          '${request.date}',
                      trailing: const StatusTag(
                        label: 'Pendiente',
                        tone: StatusTone.warning,
                      ),
                      onTap: () => unawaited(_showRequest(request)),
                    ),
                ],
              ),
      ),
      if (AppConfig.demoCodeIncluded && ref.watch(demoHelpersEnabledProvider))
        Center(
          child: AppTextLink(
            key: const Key('people_reset'),
            label: 'Demo: restablecer los datos de prueba',
            onPressed: () => unawaited(_reset()),
          ),
        ),
    ];
  }
}

class _EntryDetail extends StatelessWidget {
  const _EntryDetail({
    required this.entry,
    required this.kind,
    required this.state,
  });

  final AccessEntry entry;

  /// «Solicitud recibida» o «Invitación enviada», sobre los datos.
  final String kind;
  final String state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(kind, style: AppTypography.cardDescription),
        const SizedBox(height: AppSpacing.xs),
        DataList(
          rows: [
            ('Identificación', entry.document),
            ('Rol', entry.role),
            ('Fecha', entry.date),
            ('Estado', state),
          ],
        ),
      ],
    );
  }
}

/// Invitar usuario: el `InvitarOperador` del prototipo v3, con
/// `juridica/06-invitar-persona`.
///
/// Cedula y cargo del catalogo, y «Enviar invitación» directo: no hay como
/// consultar a la persona antes, asi que no hay «Verificar usuario» ni se
/// muestra su nombre hasta enviarla; tampoco mensaje, que la API no recibe
/// (Ezequiel, 2026-11-18). Antes de enviar se revisa lo ya cargado (ya
/// tiene acceso, ya invitada, solicitud pendiente); lo demas lo dice el
/// backend.
class InviteUserScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const InviteUserScreen({super.key, this.onBack});

  /// Vuelve a Usuarios autorizados.
  final VoidCallback? onBack;

  @override
  ConsumerState<InviteUserScreen> createState() => _InviteUserScreenState();
}

class _InviteUserScreenState extends ConsumerState<InviteUserScreen> {
  final _number = TextEditingController();
  String _type = 'V';
  RoleOption? _role;
  bool _sending = false;

  /// Por que no se envio, si se intento.
  InviteCheck? _refused;

  /// Mensaje de un fallo del servidor o de red.
  String? _error;

  /// La invitacion enviada y su cargo: cambia a la vista de resultado.
  (AccessEntry, RoleOption)? _sent;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  String get _document => '$_type-${_number.text.trim()}';

  bool get _validFormat => RegExp(r'^\d{6,8}$').hasMatch(_number.text.trim());

  /// El cargo propuesto: el que marca backend (el 06), o el primero.
  static RoleOption _defaultRole(List<RoleOption> roles) =>
      RoleOption.preselectedOf(roles);

  /// Cambiar la cedula o el cargo borra el aviso anterior.
  void _changed(VoidCallback change) {
    setState(() {
      change();
      _refused = null;
      _error = null;
    });
  }

  /// Los accesos de la empresa, esperando la carga si todavia no llego (se
  /// puede abrir la pantalla sin pasar por la lista). Si no cargan, `null`:
  /// se envia igual y decide el backend.
  Future<CompanyAccess?> _loaded() async {
    try {
      return await ref.read(
        companyAccessProvider(ref.read(companyScopeProvider)).future,
      );
    } on Object {
      return null;
    }
  }

  Future<void> _send(RoleOption role) async {
    if (_sending) return;
    final document = _document;
    setState(() {
      _sending = true;
      _refused = null;
      _error = null;
    });
    final local = (await _loaded())?.checkInvite(document);
    if (!mounted) return;
    if (local != null && local != InviteCheck.canInvite) {
      setState(() {
        _sending = false;
        _refused = local;
      });
      return;
    }
    final result = await ref
        .read(companyAccessProvider(ref.read(companyScopeProvider)).notifier)
        .invite(document: document, role: role);
    if (!mounted) return;
    setState(() {
      _sending = false;
      switch (result) {
        case Success(value: InviteSent(:final invitation)):
          _sent = (invitation, role);
        case Success(value: InviteRefused(:final reason)):
          _refused = reason;
        case Error(:final failure):
          _error = failure.message;
      }
    });
  }

  Future<void> _pickRole(List<RoleOption> roles, RoleOption selected) {
    return showAppBottomSheet<RoleOption>(
      context,
      title: 'Elige el cargo',
      child: Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final role in roles) ...[
              ChoiceRadioCard(
                key: Key('people_invite_role_${role.code}'),
                title: role.label,
                description: role.summary,
                selected: role.code == selected.code,
                onTap: () => Navigator.of(sheet).pop(role),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          ],
        ),
      ),
    ).then((role) {
      if (role != null && mounted) _changed(() => _role = role);
    });
  }

  @override
  Widget build(BuildContext context) {
    return CompanyScaffold(
      title: _sent == null ? 'Invitar usuario' : 'Invitación enviada',
      onBack: widget.onBack,
      childrenBuilder: (context, workspace) {
        final session = ref.watch(companySessionProvider);
        if (session.isLoading) return const [SeniatLoadingView()];
        if (session.hasError) return const [CompanySessionUnavailable()];
        if (!ref.watch(companyCanProvider(CompanyAction.inviteUsers))) {
          return const [
            EmptyStateView(
              icon: LucideIcons.shield,
              iconColor: AppColors.textSecondary,
              title: 'Sin permisos de administración',
              message: 'Tu cargo en la empresa no permite invitar usuarios.',
            ),
          ];
        }
        if (_sent case (final invitation, final role)) {
          return _sentView(workspace, invitation, role);
        }
        final roles = ref.watch(companyInvitableRolesProvider);
        // `hasError` primero: con un error, `value` conserva el anterior.
        if (roles.hasError) {
          return [
            EmptyStateView(
              icon: LucideIcons.userCheck,
              iconColor: AppColors.error,
              title: 'No pudimos cargar los cargos',
              message: failureOf(roles.error!).message,
            ),
            AppButton.primary(
              key: const Key('people_invite_roles_retry'),
              label: 'Reintentar',
              onPressed: () => ref.invalidate(companyInvitableRolesProvider),
            ),
          ];
        }
        final options = roles.value;
        if (options == null) return const [SeniatLoadingView()];
        if (options.isEmpty) {
          return const [
            EmptyStateView(
              icon: LucideIcons.userCheck,
              iconColor: AppColors.textSecondary,
              title: 'No hay cargos para ofrecer',
              message: 'Intenta de nuevo más tarde.',
            ),
          ];
        }
        return _form(options);
      },
    );
  }

  List<Widget> _sentView(
    CompanyWorkspace workspace,
    AccessEntry invitation,
    RoleOption role,
  ) {
    return [
      OutcomeView(
        tone: OutcomeTone.info,
        title: 'Invitación enviada',
        message:
            '${invitation.name} la verá en Mis empresas, desde su cuenta '
            'personal, y podrá aceptar el acceso como '
            '${role.label.toLowerCase()}.',
      ),
      DataList(
        rows: [
          ('Persona', invitation.name),
          ('Identificación', invitation.document),
          ('Empresa', workspace.legalName),
          ('Cargo', role.label),
          ('Estado', 'Pendiente de aceptación'),
        ],
      ),
      AppButton.primary(
        key: const Key('people_invite_done'),
        label: 'Volver a usuarios autorizados',
        showArrow: true,
        onPressed: widget.onBack,
      ),
    ];
  }

  List<Widget> _form(List<RoleOption> roles) {
    final role = _role ?? _defaultRole(roles);
    final refused = _refused;
    final error = _error;

    return [
      DocumentNumberField(
        key: const Key('people_invite_number'),
        label: 'Número de cédula',
        type: _type,
        types: const ['V', 'E'],
        maxLength: 8,
        controller: _number,
        enabled: !_sending,
        helperText: 'Solo números, sin puntos ni guiones.',
        onTypeChanged: (type) => _changed(() => _type = type),
        onChanged: (_) => _changed(() {}),
      ),
      ListRow(
        key: const Key('people_invite_role'),
        icon: LucideIcons.userCheck,
        title: role.label,
        description: 'Cargo que se ofrece',
        onTap: _sending ? null : () => unawaited(_pickRole(roles, role)),
      ),
      if (refused != null) _CheckBanner(check: refused),
      if (error != null)
        InfoBanner.error(
          key: const Key('people_invite_error'),
          title: 'No se pudo enviar la invitación',
          message: error,
        ),
      const AppCard(
        child: Text(
          'La invitación no habilita el acceso hasta que la persona la '
          'acepte.',
          style: AppTypography.cardDescription,
        ),
      ),
      AppButton.primary(
        key: const Key('people_invite_send'),
        label: 'Enviar invitación',
        icon: LucideIcons.send,
        isLoading: _sending,
        onPressed: _validFormat && !_sending
            ? () => unawaited(_send(role))
            : null,
      ),
      if (AppConfig.useFakeAuth)
        const Text(
          'Demo: 33333333 o 66666666 (se puede invitar), 11111111 (ya tiene '
          'acceso), 22222222 (activación pendiente), 55555555 (solicitud '
          'pendiente).',
          style: AppTypography.cardDescription,
        ),
    ];
  }
}

class _CheckBanner extends StatelessWidget {
  const _CheckBanner({required this.check});

  final InviteCheck check;

  @override
  Widget build(BuildContext context) {
    return switch (check) {
      InviteCheck.noAccount => const InfoBanner.warning(
        title: 'No encontramos una cuenta personal activa con esta cédula',
        message:
            'La persona debe activar primero su cuenta de persona natural.',
      ),
      InviteCheck.pendingActivation => const InfoBanner.warning(
        title: 'Activación personal pendiente',
        message:
            'Esta persona debe completar la activación de su cuenta personal '
            'antes de aceptar una invitación.',
      ),
      InviteCheck.hasAccess => const InfoBanner.info(
        message: 'Este usuario ya tiene acceso a la empresa.',
      ),
      InviteCheck.invited => const InfoBanner.info(
        message: 'Ya existe una invitación pendiente para esta persona.',
      ),
      InviteCheck.hasRequest => const InfoBanner.warning(
        title: 'Esta persona tiene una solicitud pendiente',
        message: 'Revísala en Solicitudes para evitar duplicados.',
      ),
      InviteCheck.canInvite => const SizedBox.shrink(),
    };
  }
}

/// Detalle de un acceso: el `OperadorDetalle` del prototipo v3.
class MemberDetailScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const MemberDetailScreen({required this.memberId, super.key, this.onBack});

  /// Id de la persona.
  final String memberId;

  /// Vuelve a Usuarios autorizados.
  final VoidCallback? onBack;

  static const _lastAdmin =
      'No puedes revocar este acceso: la empresa quedaría sin representante '
      'legal.';

  static const _self = 'No puedes revocar tu propio acceso.';

  static const _registryAccess =
      'Este acceso viene del registro del SENIAT y no se puede revocar desde '
      'la app.';

  Future<void> _changeMember(
    BuildContext context,
    WidgetRef ref,
    CompanyMember member,
  ) async {
    final change = await _chooseMemberChange(context, member);
    if (change == null || !context.mounted) return;
    final (:role, :accessAdmin) = change;
    if (role == null && accessAdmin == null) return;
    final what = [
      if (role != null) 'pasará a ser ${role.label.toLowerCase()}',
      if (accessAdmin == true) 'administrará los accesos',
      if (accessAdmin == false) 'dejará de administrar los accesos',
    ].join(' y ');
    final result = await _confirmRemote(
      context,
      title: 'Cambiar rol',
      text:
          '${member.name} $what. La persona verá sus nuevos permisos la '
          'próxima vez que entre a la empresa.',
      action: 'Cambiar rol',
      run: (_) => ref
          .read(companyAccessProvider(ref.read(companyScopeProvider)).notifier)
          .changeMember(member, role: role, accessAdmin: accessAdmin),
    );
    if (result == null || !context.mounted) return;
    _report(
      context,
      result,
      success: 'Rol actualizado',
      text: '${member.name} $what.',
    );
  }

  Future<void> _revoke(
    BuildContext context,
    WidgetRef ref,
    CompanyMember member,
    String legalName,
  ) async {
    final notifier = ref.read(
      companyAccessProvider(ref.read(companyScopeProvider)).notifier,
    );
    final result = await _confirmRemote(
      context,
      title: '¿Revocar el acceso a $legalName?',
      text:
          'Perderá el acceso a la empresa. Su cuenta personal y el historial '
          'se conservan.',
      action: 'Revocar acceso',
      destructive: true,
      footnote: member.hasRegistryRoles
          ? 'Los cargos que vienen del registro del SENIAT se mantienen.'
          : null,
      run: (_) => notifier.revoke(member),
    );
    if (result == null || !context.mounted) return;
    _report(
      context,
      result,
      success: 'Acceso revocado',
      text: '${member.name} ya no tiene acceso a la empresa.',
    );
    if (result is Success<void>) onBack?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(companyScopeProvider);
    final accessState = ref.watch(companyAccessProvider(scope));
    // «Administrar acceso» revoca y cambia el rol: los dos piden
    // `REVOKE_USERS`.
    final admin = ref.watch(companyCanProvider(CompanyAction.revokeUsers));
    final member = accessState.hasError
        ? null
        : accessState.value?.members.where((m) => m.id == memberId).firstOrNull;

    return CompanyScaffold(
      title: member?.name ?? 'Usuario',
      onBack: onBack,
      childrenBuilder: (context, workspace) => _accessStates(
        ref,
        accessState,
        scope,
        (access) {
          if (member == null) {
            return const [
              EmptyStateView(
                icon: LucideIcons.circleHelp,
                iconColor: AppColors.textSecondary,
                title: 'No encontramos este usuario',
                message: 'Puede que ya no tenga acceso a la empresa.',
              ),
            ];
          }
          final onlyLegal = access.isOnlyLegalRepresentative(member);
          final locked = member.isSelf || onlyLegal;

          return [
            DataList(
              rows: [
                ('Identificación', member.document),
                ('Rol', member.roleWithAccess),
                ('Fecha de vinculación', member.since),
                ('Estado', member.isActive ? 'Activo' : 'Revocado'),
              ],
            ),
            if (admin)
              TabSection(
                title: 'Administrar acceso',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (locked) ...[
                      InfoBanner.warning(
                        message: member.isSelf ? _self : _lastAdmin,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ] else if (!member.canRevoke) ...[
                      const InfoBanner.warning(message: _registryAccess),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    // Nadie cambia su propio rol (409
                    // `RELATIONSHIP_MEMBER_CHANGE_OWN`).
                    if (!member.isSelf) ...[
                      AppButton.secondary(
                        key: const Key('people_change_role'),
                        label: 'Cambiar rol',
                        icon: LucideIcons.userCheck,
                        onPressed: member.isActive
                            ? () => unawaited(
                                _changeMember(context, ref, member),
                              )
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    AppButton.destructiveGhost(
                      key: const Key('people_revoke'),
                      label: 'Revocar acceso',
                      onPressed: locked || !member.canRevoke || !member.isActive
                          ? null
                          : () => unawaited(
                              _revoke(
                                context,
                                ref,
                                member,
                                workspace.legalName,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            const InfoBanner.info(
              message:
                  'Revocar el acceso no elimina ni cambia la cuenta de persona '
                  'natural.',
            ),
          ];
        },
      ),
    );
  }
}
