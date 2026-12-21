import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/company/domain/company_link_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';

/// Vincular otra empresa: el `VincularEmpresa` del prototipo v3, real desde
/// el 2026-11-18.
///
/// La persona natural escribe el RIF, confirma la empresa, elige el rol
/// (solo Autorizado o Representante legal, diseño del 21/11) y envia `POST
/// relationship-requests/me`. «Verificar empresa» consulta
/// `relationship-requests/me/company` (punto 5.6, 2026-11-19): la razon
/// social para «¿Es esta empresa?», si la empresa recibe solicitudes (solo
/// una activada en la base nueva) y lo que la persona ya tiene con ella
/// (cargo autorizado, solicitud o invitacion). La solicitud enviada queda en
/// `pendingCompanyRequestsProvider`, con su id para poder cancelarla.
class LinkCompanyScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const LinkCompanyScreen({
    super.key,
    this.onBack,
    this.onRequests,
    this.onEnterCompany,
    this.onActivateCompany,
    this.onBackToProfiles,
  });

  /// Sale desde el paso 1: a Perfil (DECISIONES §4).
  final VoidCallback? onBack;

  /// Abre las solicitudes e invitaciones.
  final VoidCallback? onRequests;

  /// **Ir a la empresa** cuando ya hay acceso: cambia a ella, por RIF, con
  /// «Cambiando a…».
  final ValueChanged<String>? onEnterCompany;

  /// La persona puede ser quien active la empresa; el router decide el
  /// camino A o B y conserva la sesion personal.
  final Future<void> Function(String rif)? onActivateCompany;

  /// **Volver a Cambiar de perfil** del resultado: el Inicio personal con
  /// la hoja abierta.
  final VoidCallback? onBackToProfiles;

  @override
  ConsumerState<LinkCompanyScreen> createState() => _LinkCompanyScreenState();
}

class _LinkCompanyScreenState extends ConsumerState<LinkCompanyScreen> {
  static const _process = 'Vincular otra empresa';
  static const _total = 4;

  /// El RIF no es de una empresa (`vincular-empresa-pn` del diseño).
  static const notFoundMessage = 'No encontramos esta empresa.';

  /// La empresa no recibe solicitudes.
  static const notActivatedMessage =
      'Esta empresa todavía no está activada en SeniatApp, así que no puede '
      'recibir solicitudes. Su representante legal debe activarla primero.';

  final _number = TextEditingController();
  String _type = 'J';
  String? _error;
  bool _checking = false;
  String? _notActivatedRif;
  bool _activating = false;
  int _step = 1;
  String _rif = '';
  String _name = '';
  LinkRelation _relation = LinkRelation.none;
  RoleOption? _role;
  bool _sending = false;
  String? _sendError;
  String _sentRole = '';

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  CompanyLinkRepository get _repository =>
      ref.read(companyLinkRepositoryProvider);

  Future<void> _verify() async {
    if (_checking || _activating) return;
    final digits = _number.text.trim();
    if (!RegExp(r'^\d{9}$').hasMatch(digits)) {
      setState(() => _error = 'Escribe los 9 dígitos del RIF.');
      return;
    }
    final rif = '$_type$digits';
    setState(() {
      _checking = true;
      _error = null;
      _notActivatedRif = null;
    });
    final result = await _repository.lookup(rif);
    if (!mounted) return;
    switch (result) {
      case Success(value: CompanyLookupFound(:final name, :final relation)):
        setState(() => _checking = false);
        _goToCompany(rif, relation, name);
      case Success(value: CompanyLookupNotActivated()):
        setState(() {
          _checking = false;
          if (widget.onActivateCompany == null) {
            _error = notActivatedMessage;
          } else {
            _notActivatedRif = rif;
          }
        });
      case Success(value: CompanyLookupNotFound()):
        setState(() {
          _checking = false;
          _error = notFoundMessage;
        });
      case Error(:final failure):
        setState(() {
          _checking = false;
          _error = failure.message;
        });
    }
  }

  Future<void> _activateCompany(String rif) async {
    final activate = widget.onActivateCompany;
    if (_activating || activate == null) return;
    setState(() => _activating = true);
    try {
      await activate(rif);
    } finally {
      if (mounted) setState(() => _activating = false);
    }
  }

  void _goToCompany(String rif, LinkRelation relation, String name) {
    setState(() {
      _error = null;
      _rif = rif;
      _relation = relation;
      _name = name;
      _step = 2;
    });
  }

  /// Quien pide: la persona natural de la sesion.
  (String name, String document) get _person {
    final identity = ref.read(sessionTaxpayerProvider);
    return (
      identity?.displayName ?? 'Tu cuenta',
      _cedulaOf(identity?.displayRif ?? ''),
    );
  }

  /// La cedula enmascarada, como en el diseño («V-00***001»). Una muy corta
  /// para enmascarar va tal cual.
  static String _masked(String document) {
    final number = document.split('-').last;
    return number.length < 6 ? document : maskDocument(document);
  }

  /// `V123456789` a `V-12345678`: lo que se guarda es la cedula.
  static String _cedulaOf(String rif) {
    final digits = rif.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    final number = digits.length == 9 ? digits.substring(0, 8) : digits;
    return '${rif[0]}-$number';
  }

  /// El rol propuesto: el que marca backend (el 06), o el primero.
  static RoleOption _defaultRole(List<RoleOption> roles) =>
      RoleOption.preselectedOf(roles);

  Future<void> _send(RoleOption role) async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    final result = await _repository.request(rif: _rif, role: role);
    if (!mounted) return;
    switch (result) {
      case Success(value: LinkRequestSent(:final requestId, role: final label)):
        ref
            .read(pendingCompanyRequestsProvider.notifier)
            .record(
              PendingCompanyRequest(
                rif: _rif,
                legalName: _name,
                document: _person.$2,
                role: label,
                requestId: requestId,
              ),
            );
        setState(() {
          _sending = false;
          _sentRole = label;
          _step = 5;
        });
      case Success(value: LinkRequestAlreadyPending()):
        // La lista de solicitudes la trae el servidor.
        unawaited(ref.read(pendingCompanyRequestsProvider.notifier).refresh());
        setState(() {
          _sending = false;
          _sendError =
              'Ya tienes una solicitud pendiente para ese rol en esta '
              'empresa.';
        });
      case Success(value: LinkRequestAlreadyAuthorized()):
        setState(() {
          _sending = false;
          _sendError = 'Ya tienes ese rol en esta empresa.';
        });
      case Success(value: LinkCompanyNotActivated()):
        setState(() {
          _sending = false;
          _sendError = notActivatedMessage;
        });
      case Error(:final failure):
        setState(() {
          _sending = false;
          _sendError = failure.message;
        });
    }
  }

  /// `true` si la sesion es la de una persona natural en su propio perfil:
  /// solo ella puede pedir acceso (la API responde 403 a una empresa).
  bool get _personalSession {
    if (AppConfig.useFakeAuth) return true;
    final identity = ref.watch(sessionTaxpayerProvider);
    return identity != null &&
        !identity.isLegalEntity &&
        !ref.watch(sessionLinksProvider).isSwitched;
  }

  @override
  Widget build(BuildContext context) {
    if (!_personalSession) {
      return ProcessScaffold(
        processName: _process,
        step: 1,
        totalSteps: _total,
        title: 'Vincular otra empresa',
        onBack: widget.onBack,
        children: const [
          InfoBanner.info(
            key: Key('link_personal_only'),
            title: 'Vuelve a tu perfil personal',
            message:
                'Solo puedes pedir acceso a una empresa desde tu cuenta de '
                'persona natural.',
          ),
        ],
      );
    }
    return switch (_step) {
      1 => _rifStep(),
      2 => _companyStep(),
      3 => _roleStep(),
      4 => _confirmStep(),
      _ => _resultStep(),
    };
  }

  Widget _rifStep() {
    final notActivatedRif = _notActivatedRif;
    return ProcessScaffold(
      key: const ValueKey(1),
      processName: _process,
      step: 1,
      totalSteps: _total,
      title: 'RIF de la empresa',
      subtitle: 'Elige la letra y escribe los 9 dígitos.',
      onBack: widget.onBack,
      children: [
        DocumentNumberField(
          key: const Key('link_rif'),
          label: 'RIF de la empresa',
          type: _type,
          types: const ['J', 'G'],
          controller: _number,
          enabled: !_checking && !_activating,
          hint: '123456789',
          errorText: _error,
          onTypeChanged: (type) => setState(() {
            _type = type;
            _error = null;
            _notActivatedRif = null;
          }),
          onChanged: (_) {
            if (_error != null || _notActivatedRif != null) {
              setState(() {
                _error = null;
                _notActivatedRif = null;
              });
            }
          },
        ),
        if (notActivatedRif != null) ...[
          const InfoBanner.info(
            key: Key('link_not_activated'),
            title: 'Esta empresa todavía no está activada',
            message:
                'Si eres su representante legal o accionista, puedes '
                'activarla ahora desde la app.',
          ),
          AppButton.primary(
            key: const Key('link_activate_company'),
            label: 'Activar esta empresa',
            showArrow: true,
            isLoading: _activating,
            onPressed: _activating
                ? null
                : () => unawaited(_activateCompany(notActivatedRif)),
          ),
        ],
        AppButton.primary(
          key: const Key('link_verify'),
          label: 'Verificar empresa',
          showArrow: true,
          isLoading: _checking,
          onPressed: _checking || _activating
              ? null
              : () => unawaited(_verify()),
        ),
        if (AppConfig.useFakeAuth)
          const Text(
            'Demo: cualquier RIF se puede pedir, salvo J 999999990 (no '
            'activada).',
            style: AppTypography.cardDescription,
          ),
      ],
    );
  }

  Widget _companyStep() {
    final relation = _relation;
    return ProcessScaffold(
      key: const ValueKey(2),
      processName: _process,
      step: 2,
      totalSteps: _total,
      title: '¿Es esta empresa?',
      subtitle: 'Confirma antes de seguir.',
      onBack: () => setState(() => _step = 1),
      children: [
        AppCard(
          child: Row(
            children: [
              const IconTile(icon: LucideIcons.building2, size: 48),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name,
                      key: const Key('link_company_name'),
                      style: AppTypography.optionTitle,
                    ),
                    Text(_rif, style: AppTypography.cardDescription),
                  ],
                ),
              ),
            ],
          ),
        ),
        ...switch (relation) {
          LinkRelation.member => [
            const InfoBanner.info(
              title: 'Ya tienes acceso a esta empresa',
              message: 'Puedes abrir tu perfil de empresa.',
            ),
            AppButton.primary(
              key: const Key('link_enter_company'),
              label: 'Ir a la empresa',
              showArrow: true,
              onPressed: () => widget.onEnterCompany?.call(_rif),
            ),
          ],
          LinkRelation.requested => [
            const InfoBanner.info(
              title: 'Ya tienes una solicitud pendiente',
              message: 'No se creó una solicitud duplicada.',
            ),
            AppButton.primary(
              key: const Key('link_view_requests'),
              label: 'Ver solicitud',
              showArrow: true,
              onPressed: widget.onRequests,
            ),
          ],
          LinkRelation.invited => [
            const InfoBanner.info(
              title: 'Tienes una invitación de esta empresa',
              message: 'Revísala antes de iniciar otra solicitud.',
            ),
            AppButton.primary(
              key: const Key('link_view_requests'),
              label: 'Ver invitación',
              showArrow: true,
              onPressed: widget.onRequests,
            ),
          ],
          LinkRelation.none => [
            AppButton.primary(
              key: const Key('link_confirm_company'),
              label: 'Confirmar empresa',
              showArrow: true,
              onPressed: () => setState(() => _step = 3),
            ),
          ],
        },
      ],
    );
  }

  Widget _roleStep() {
    final roles = ref.watch(companyLinkRolesProvider);
    // `hasError` primero: con un error, `value` conserva el anterior.
    final options = roles.hasError ? null : roles.value;
    final selected = switch (options) {
      [_, ...] => _role ?? _defaultRole(options),
      _ => null,
    };
    return ProcessScaffold(
      key: const ValueKey(3),
      processName: _process,
      step: 3,
      totalSteps: _total,
      title: 'Rol solicitado',
      // Quien aprueba desde T1 (D1, D10): el 01, el 02, el 05 y quien tiene
      // la marca de administrador de accesos.
      subtitle:
          'La aprueba el representante legal, un socio, el administrador o '
          'quien administra los accesos. Podrás actuar con este rol cuando la '
          'aprueben.',
      onBack: () => setState(() => _step = 2),
      children: [
        if (options != null && options.isEmpty)
          const EmptyStateView(
            icon: LucideIcons.userCheck,
            iconColor: AppColors.textSecondary,
            title: 'No hay roles para pedir',
            message: 'Intenta de nuevo más tarde.',
          )
        else if (roles.hasError) ...[
          InfoBanner.error(message: failureOf(roles.error!).message),
          AppButton.secondary(
            key: const Key('link_role_retry'),
            label: 'Reintentar',
            icon: LucideIcons.refreshCw,
            onPressed: () => ref.invalidate(companyLinkRolesProvider),
          ),
        ] else if (options == null)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          )
        else
          // Tarjetas con lo que hace cada cargo (`summary`), y no un
          // selector: desde el 2026-11-26 la persona pide solo el 06.
          for (final role in options) ...[
            ChoiceRadioCard(
              key: Key('link_role_${role.code}'),
              title: role.label,
              description: role.summary,
              selected: role.code == selected?.code,
              onTap: () => setState(() => _role = role),
            ),
          ],
        if (!(options != null && options.isEmpty)) ...[
          AppButton.primary(
            key: const Key('link_role_continue'),
            label: 'Continuar',
            showArrow: true,
            onPressed: selected == null
                ? null
                : () => setState(() {
                    _role = selected;
                    _sendError = null;
                    _step = 4;
                  }),
          ),
        ],
      ],
    );
  }

  Widget _confirmStep() {
    final (person, document) = _person;
    final role = _role;
    final error = _sendError;
    return ProcessScaffold(
      key: const ValueKey(4),
      processName: _process,
      step: 4,
      totalSteps: _total,
      title: 'Confirma la solicitud',
      subtitle: 'Revisa los datos antes de enviar.',
      onBack: _sending ? null : () => setState(() => _step = 3),
      children: [
        DataList(
          rows: [
            ('Empresa', _name),
            ('RIF', _rif),
            (
              'Persona',
              document.isEmpty ? person : '$person, ${_masked(document)}',
            ),
            if (role != null) ('Rol solicitado', role.label),
          ],
        ),
        if (error != null)
          InfoBanner.error(key: const Key('link_send_error'), message: error),
        AppButton.primary(
          key: const Key('link_send'),
          label: 'Enviar solicitud',
          icon: LucideIcons.send,
          isLoading: _sending,
          onPressed: role == null || _sending
              ? null
              : () => unawaited(_send(role)),
        ),
      ],
    );
  }

  Widget _resultStep() {
    final document = _person.$2;
    return ProcessScaffold(
      key: const ValueKey(5),
      processName: 'Autorización pendiente',
      step: _total + 1,
      totalSteps: _total,
      showsStepLabel: false,
      children: [
        const OutcomeView(
          tone: OutcomeTone.pending,
          title: 'Solicitud enviada',
          // Ver el subtitulo del paso 3: hoy la aprueba la cuenta de la
          // empresa o su representante legal.
          message:
              'Se envió a la empresa. La puede aprobar su representante legal '
              'o la cuenta de la empresa.',
        ),
        DataList(
          rows: [
            ('Empresa', _name),
            ('RIF', _rif),
            if (document.isNotEmpty) ('Cédula', _masked(document)),
            ('Rol solicitado', _sentRole),
          ],
          tagRows: const [
            (
              'Estado',
              StatusTag(
                label: 'Autorización pendiente',
                tone: StatusTone.warning,
              ),
            ),
          ],
        ),
        AppButton.primary(
          key: const Key('link_back_to_profiles'),
          label: 'Volver a Cambiar de perfil',
          showArrow: true,
          onPressed: widget.onBackToProfiles,
        ),
      ],
    );
  }
}
