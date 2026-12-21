import 'package:flutter/foundation.dart';
import 'package:seniat/core/profile/company_role.dart';

/// Lo que la persona puede hacer en la empresa de la sesion: los
/// `permissions` de `GET /companies/me/session` (T1, 2026-11-26).
enum CompanyAction {
  /// Aprobar y rechazar solicitudes de acceso.
  approveAccessRequests('APPROVE_ACCESS_REQUESTS'),

  /// Invitar usuarios.
  inviteUsers('INVITE_USERS'),

  /// Revocar accesos.
  revokeUsers('REVOKE_USERS'),

  /// Cancelar invitaciones.
  cancelInvitations('CANCEL_INVITATIONS'),

  /// Pagar en linea. Decide si el detalle de un compromiso ofrece «Pagar
  /// por internet» (2026-12-07); `pago-electronico` no lo exige, porque no
  /// paga nada.
  payOnline('PAY_ONLINE'),

  /// Descargar documentos.
  download('DOWNLOAD'),

  /// Sucursales, domicilio y sincronizacion con el SAREN.
  manageCompanyData('MANAGE_COMPANY_DATA');

  const CompanyAction(this.code);

  /// Codigo del backend.
  final String code;

  /// La accion de [code], o `null` si la app no la conoce.
  static CompanyAction? fromCode(Object? code) {
    for (final action in values) {
      if (action.code == code) return action;
    }
    return null;
  }
}

/// La sesion de la persona en la empresa: su rol y sus permisos.
///
/// Los permisos salen de los cargos vigentes que el backend lee en cada
/// peticion. **El rol es solo una etiqueta**: no decide nada (el claim
/// `cargo` del token trae solo el de menor codigo). Para decidir, [can].
@immutable
class CompanySession {
  /// Crea la sesion.
  const CompanySession({required this.roleLabel, required this.permissions});

  /// Lee el cuerpo de `/companies/me/session`. Tolera campos ausentes o con
  /// otro tipo: un permiso que no es un codigo conocido se descarta.
  factory CompanySession.fromJson(Map<String, dynamic> json) {
    final role = json['role'];
    final label = role is Map ? role['label'] : null;
    final permissions = json['permissions'];
    return CompanySession(
      roleLabel: label is String ? label : '',
      permissions: {
        if (permissions is List)
          for (final code in permissions) ?CompanyAction.fromCode(code),
      },
    );
  }

  /// La sesion del rol simulado con `USE_FAKE_AUTH`: quien administra
  /// personas puede todo; el resto, solo descargar.
  factory CompanySession.fromDemoRole(CompanyRole role) => CompanySession(
    roleLabel: role.label,
    permissions: role.can(CompanyPermission.people)
        ? CompanyAction.values.toSet()
        : const {CompanyAction.download},
  );

  /// Sin ningun permiso: quien no tiene cargo vigente en la empresa.
  static const none = CompanySession(roleLabel: '', permissions: {});

  /// `403` de `/session` para quien no tiene cargo vigente en la empresa.
  static const membersOnlyCode = 'COMPANY_SESSION_MEMBERS_ONLY';

  /// Etiqueta del rol mas alto, para mostrar.
  final String roleLabel;

  /// Lo que la persona puede hacer.
  final Set<CompanyAction> permissions;

  /// `true` si puede hacer [action].
  bool can(CompanyAction action) => permissions.contains(action);
}
