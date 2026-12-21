import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/option_card.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/read_only_value.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_centered_result.dart';

/// Solicitud de acceso a una empresa (`acceso-autorizado-pj` de SeniatApp
/// 2). Los cargos y el envio son los del backend.
///
/// Muestra la razon social y el RIF: quien solicita entro con el usuario y
/// la clave de la empresa, y despues con su cuenta personal.
class CompanyAccessRequestScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyAccessRequestScreen({
    required this.process,
    required this.rif,
    required this.document,
    required this.roles,
    required this.onRetryRoles,
    required this.onSubmit,
    super.key,
    this.legalName,
    this.onBack,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// RIF formateado de la empresa.
  final String rif;

  /// Razon social, o `null` si no se conoce.
  final String? legalName;

  /// Cedula de quien solicita.
  final String document;

  /// Cargos que el backend deja solicitar.
  final AsyncValue<List<CatalogOption>> roles;

  /// Vuelve a pedir los cargos tras un error.
  final VoidCallback onRetryRoles;

  /// Envia la solicitud. Devuelve el mensaje si falla, o `null` si salio bien
  /// (el router ya navego).
  final Future<String?> Function(CatalogOption role) onSubmit;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<CompanyAccessRequestScreen> createState() =>
      _CompanyAccessRequestScreenState();
}

class _CompanyAccessRequestScreenState
    extends State<CompanyAccessRequestScreen> {
  CatalogOption? _role;
  bool _sending = false;
  String? _error;

  /// El cargo elegido o, si backend ofrece uno solo (el 06, desde T1 MR 2),
  /// ese.
  CatalogOption? get _selected =>
      _role ??
      switch (widget.roles.value) {
        [final only] => only,
        _ => null,
      };

  Future<void> _submit() async {
    final role = _selected;
    if (role == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final message = await widget.onSubmit(role);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Solicita acceso',
      subtitle: [?widget.legalName, widget.rif].join(', '),
      children: [
        const InfoBanner.success(
          title: 'Identidad personal verificada',
          message:
              'Puedes solicitar acceso a esta empresa con tu cuenta personal.',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xxs,
          children: [
            CatalogSelectField(
              fieldKey: 'company_access_request_roles',
              label: 'Rol solicitado',
              placeholder: 'Selecciona tu rol',
              options: widget.roles.value,
              isLoading: widget.roles.isLoading,
              errorMessage: widget.roles.hasError
                  ? failureOf(widget.roles.error!).message
                  : null,
              value: _selected,
              onChanged: _sending
                  ? null
                  : (role) => setState(() => _role = role),
              onRetry: widget.onRetryRoles,
            ),
            Text(
              // Quien aprueba desde T1 (D1, D10).
              'Se envía a la empresa; la aprueba el representante legal, un '
              'socio, el administrador o quien administra los accesos. '
              'Podrás actuar con este rol cuando la aprueben.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.neutral500,
              ),
            ),
          ],
        ),
        ReadOnlyValue(label: 'Cédula conservada', value: widget.document),
        if (_error case final message?) InfoBanner.error(message: message),
        AppButton.primary(
          key: const Key('company_request_submit'),
          label: 'Enviar solicitud de acceso',
          showArrow: true,
          isLoading: _sending,
          onPressed: _selected == null ? null : _submit,
        ),
      ],
    );
  }
}

/// La solicitud espera respuesta (`autorizacion-pendiente-pj`).
///
/// Sin proceso con [alreadySent]: la persona no acaba de enviar nada, solo
/// vio su estado.
class CompanyRequestPendingScreen extends StatelessWidget {
  /// Crea la pantalla.
  const CompanyRequestPendingScreen({
    required this.process,
    required this.rif,
    required this.document,
    required this.role,
    required this.alreadySent,
    required this.onGoHome,
    super.key,
    this.legalName,
    this.onCancel,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// RIF formateado de la empresa.
  final String rif;

  /// Razon social, o `null` si no se conoce: se muestra el RIF.
  final String? legalName;

  /// Cancela la solicitud. Sin el, el boton no se muestra: la solicitud
  /// todavia no tiene id, o se acaba de enviar.
  final VoidCallback? onCancel;

  /// Cedula de quien solicito.
  final String document;

  /// Rol solicitado.
  final String role;

  /// `true` si la solicitud se envio en una visita anterior.
  final bool alreadySent;

  /// Va al inicio de la persona.
  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) {
    final content = [
      OutcomeView(
        tone: OutcomeTone.pending,
        title: alreadySent
            ? 'Tu solicitud está pendiente'
            : 'Solicitud enviada a la empresa',
        message: alreadySent
            ? 'La aprueba la empresa o su representante legal. Recibirás '
                  'una notificación cuando la procesen.'
            : 'La aprueba la empresa o su representante legal. Mientras '
                  'tanto, puedes entrar a tu cuenta personal y ver su estado.',
      ),
      AppCard(
        child: Column(
          children: [
            // Sin razon social (camino B: la persona no probo que pertenezca
            // a la empresa), la fila Empresa lleva el RIF.
            if (legalName case final name?)
              KeyValueRow(label: 'Empresa', value: name)
            else
              KeyValueRow(label: 'Empresa', value: rif, keepsValueWhole: true),
            KeyValueRow(
              label: 'Cédula',
              value: document,
              keepsValueWhole: true,
            ),
            KeyValueRow(label: 'Rol solicitado', value: role),
            // Entera: con letra grande la etiqueta baja de linea en vez de
            // desbordar.
            const KeyValueRow(
              label: 'Estado',
              value: '',
              keepsValueWhole: true,
              trailing: StatusTag(
                label: 'Autorización pendiente',
                tone: StatusTone.warning,
              ),
            ),
          ],
        ),
      ),
      if (!alreadySent)
        const InfoBanner.info(
          message:
              'Podrás cambiar al perfil de la empresa cuando la empresa '
              'apruebe tu solicitud.',
        ),
      AppButton.primary(
        key: const Key('company_request_go_home'),
        label: 'Ir a mi inicio',
        showArrow: true,
        onPressed: onGoHome,
      ),
      if (onCancel case final cancel?)
        AppButton.secondary(
          key: const Key('company_request_cancel'),
          label: 'Cancelar solicitud',
          onPressed: cancel,
        ),
    ];
    if (alreadySent) return CompanyCenteredResult(children: content);
    // Se llega con `go`, sin nada detras: el atras del sistema cerraria la app.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onGoHome();
      },
      child: ProcessScaffold.at(
        process,
        showsStepLabel: false,
        children: content,
      ),
    );
  }
}

/// La solicitud fue rechazada (`solicitud-rechazada-pj`).
class CompanyRequestRejectedScreen extends StatelessWidget {
  /// Crea la pantalla.
  const CompanyRequestRejectedScreen({
    required this.rif,
    required this.document,
    required this.onGoHome,
    super.key,
    this.legalName,
  });

  /// RIF formateado de la empresa.
  final String rif;

  /// Razon social, o `null` si no se conoce: se nombra por el RIF.
  final String? legalName;

  /// Cedula de quien solicito.
  final String document;

  /// Va al inicio de la persona: su cuenta personal sigue completa
  /// (reunion del 05/11).
  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) => CompanyCenteredResult(
    children: [
      OutcomeView(
        tone: OutcomeTone.error,
        title: 'No fue posible aprobar la solicitud',
        message:
            'La solicitud a '
            '${legalName ?? 'la empresa con RIF ${formatRif(rif)}'} '
            'asociada a $document fue rechazada. No se habilitaron permisos '
            'de la empresa.',
      ),
      AppButton.primary(
        key: const Key('company_request_go_home'),
        label: 'Ir a mi inicio',
        showArrow: true,
        onPressed: onGoHome,
      ),
    ],
  );
}

/// La empresa invito a la persona y la invitacion espera su respuesta
/// (desde el 2026-11-18).
///
/// Aparece en el camino A cuando la persona entra por una empresa que ya la
/// invito: en vez de «Solicite acceso», la acepta o la rechaza ahi mismo.
/// Rechazar pide confirmacion, sin motivo (diseño SeniatApp 3; la API lo
/// hace opcional desde el 2026-12-04). [onAccept] y [onReject] devuelven el
/// mensaje de un fallo, o `null` si siguio: el fallo se queda en la pantalla
/// para reintentar.
class CompanyInvitationScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyInvitationScreen({
    required this.rif,
    required this.document,
    required this.role,
    required this.onAccept,
    required this.onReject,
    required this.onGoHome,
    super.key,
    this.legalName,
  });

  /// RIF formateado de la empresa.
  final String rif;

  /// Razon social, o `null` si no se conoce: se muestra el RIF.
  final String? legalName;

  /// Cedula de la persona invitada.
  final String document;

  /// Cargo ofrecido.
  final String role;

  /// Acepta la invitacion.
  final Future<String?> Function() onAccept;

  /// Rechaza la invitacion.
  final Future<String?> Function() onReject;

  /// Sale al inicio de la persona sin responder.
  final VoidCallback onGoHome;

  @override
  State<CompanyInvitationScreen> createState() =>
      _CompanyInvitationScreenState();
}

class _CompanyInvitationScreenState extends State<CompanyInvitationScreen> {
  bool _accepting = false;
  bool _rejecting = false;
  String? _error;

  bool get _busy => _accepting || _rejecting;

  Future<void> _accept() async {
    if (_busy) return;
    setState(() {
      _accepting = true;
      _error = null;
    });
    final error = await widget.onAccept();
    if (!mounted) return;
    setState(() {
      _accepting = false;
      _error = error;
    });
  }

  Future<void> _reject() async {
    if (_busy) return;
    final confirmed = await showAppBottomSheet<bool>(
      context,
      title: '¿Rechazar esta invitación?',
      child: const _RejectConfirmSheet(),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _rejecting = true;
      _error = null;
    });
    final error = await widget.onReject();
    if (!mounted) return;
    setState(() {
      _rejecting = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final company =
        widget.legalName ?? 'la empresa con RIF ${formatRif(widget.rif)}';
    // Se llega con `go`, sin nada detras: el atras del sistema cerraria la
    // app.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) widget.onGoHome();
      },
      child: CompanyCenteredResult(
        children: [
          OutcomeView(
            tone: OutcomeTone.info,
            title: 'Tienes una invitación de esta empresa',
            message:
                '$company te invitó como ${widget.role.toLowerCase()}. Si la '
                'aceptas, tendrás acceso a la empresa con tu cuenta personal.',
          ),
          AppCard(
            child: Column(
              children: [
                if (widget.legalName case final name?)
                  KeyValueRow(label: 'Empresa', value: name)
                else
                  KeyValueRow(
                    label: 'RIF de la empresa',
                    value: widget.rif,
                    keepsValueWhole: true,
                  ),
                KeyValueRow(
                  label: 'Cédula',
                  value: widget.document,
                  keepsValueWhole: true,
                ),
                KeyValueRow(label: 'Cargo ofrecido', value: widget.role),
                const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: StatusTag(label: 'Por aceptar'),
                ),
              ],
            ),
          ),
          if (_error case final message?)
            InfoBanner.error(
              key: const Key('company_invitation_error'),
              message: message,
            ),
          AppButton.primary(
            key: const Key('company_invitation_accept'),
            label: 'Aceptar invitación',
            isLoading: _accepting,
            onPressed: _busy ? null : _accept,
          ),
          AppButton.destructiveGhost(
            key: const Key('company_invitation_reject'),
            label: 'Rechazar invitación',
            isLoading: _rejecting,
            onPressed: _busy ? null : _reject,
          ),
          AppButton.secondary(
            key: const Key('company_request_go_home'),
            label: 'Ir a mi inicio',
            onPressed: _busy ? null : widget.onGoHome,
          ),
        ],
      ),
    );
  }
}

/// Confirma el rechazo: devuelve `true` si se confirma.
class _RejectConfirmSheet extends StatelessWidget {
  const _RejectConfirmSheet();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        const Text(
          'No se creará una vinculación ni se dará acceso empresarial.',
          style: AppTypography.paragraph,
        ),
        AppButton.error(
          key: const Key('company_invitation_reject_confirm'),
          label: 'Rechazar invitación',
          onPressed: () => Navigator.of(context).pop(true),
        ),
        AppButton.secondary(
          label: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
