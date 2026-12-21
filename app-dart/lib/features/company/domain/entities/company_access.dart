import 'package:flutter/foundation.dart';
import 'package:seniat/core/relationships/relationship_format.dart';

/// Rol que administra los accesos de la empresa.
const accessAdminRole = 'Administrador de accesos';

/// Rol que se propone por defecto.
const accessDefaultRole = 'Autorizado';

/// Una persona con acceso a la empresa.
@immutable
class CompanyMember {
  /// Crea el acceso.
  const CompanyMember({
    required this.id,
    required this.name,
    required this.document,
    required this.role,
    required this.since,
    this.person,
    this.isActive = true,
    this.isSelf = false,
    this.rif,
    this.approvedRequestIds = const [],
    this.hasRegistryRoles = false,
    this.accessAdmin = false,
    this.isLegalRepresentative = false,
    this.canChangeCargo = false,
    this.changeableRoleCode,
  });

  /// Identificador estable.
  final String id;

  /// Cedula completa, para no invitar a quien ya entro. `null` en los accesos
  /// de partida, que `CompanyAccessDemo` conoce por su lista.
  final String? person;

  /// Nombre.
  final String name;

  /// Cedula, enmascarada.
  final String document;

  /// Rol.
  final String role;

  /// Fecha de vinculacion, ya formateada.
  final String since;

  /// `false` si se revoco.
  final bool isActive;

  /// `true` si es quien administra en esta sesion.
  final bool isSelf;

  /// RIF sin guiones de la persona, si se conoce (datos reales).
  final String? rif;

  /// Solicitudes aprobadas que dieron origen a sus cargos: lo que se revoca.
  final List<int> approvedRequestIds;

  /// `true` si tiene cargos del padron, que no nacieron de una solicitud y
  /// por eso la app no puede revocar.
  final bool hasRegistryRoles;

  /// `true` si tiene la marca de administrador de accesos (`accessAdmin`, T1
  /// MR 2): invita, aprueba, cancela y revoca.
  final bool accessAdmin;

  /// `true` si tiene el cargo 01 (representante legal). Es el unico que
  /// cuenta para no dejar a la empresa sin administrador.
  final bool isLegalRepresentative;

  /// `true` si su cargo se puede cambiar desde la app: tiene exactamente una
  /// relacion creada por una solicitud o invitacion aprobada. Los cargos del
  /// padron, del SAREN o del onboarding son legales. La marca de
  /// administrador se puede cambiar siempre.
  final bool canChangeCargo;

  /// Codigo del cargo de la relacion que se puede cambiar (`06`), con
  /// [canChangeCargo]. Sirve para marcar el cargo actual y no mandar un
  /// «cambio» al mismo: [role] une todos sus cargos.
  final String? changeableRoleCode;

  /// `true` si administra los accesos de la empresa: el 01 o la marca.
  bool get administers => isLegalRepresentative || accessAdmin;

  /// Sus cargos y, si tiene la marca, «Administrador de accesos», para
  /// mostrar.
  String get roleWithAccess => accessAdmin && !role.contains(accessAdminRole)
      ? (role.isEmpty ? accessAdminRole : '$role, $accessAdminRole')
      : role;

  /// `true` si hay al menos una solicitud aprobada que revocar.
  bool get canRevoke => approvedRequestIds.isNotEmpty;

  /// Copia con otro rol, otra marca o con el acceso revocado.
  CompanyMember copyWith({String? role, bool? isActive, bool? accessAdmin}) =>
      CompanyMember(
        id: id,
        person: person,
        name: name,
        document: document,
        role: role ?? this.role,
        since: since,
        isActive: isActive ?? this.isActive,
        isSelf: isSelf,
        rif: rif,
        approvedRequestIds: approvedRequestIds,
        hasRegistryRoles: hasRegistryRoles,
        accessAdmin: accessAdmin ?? this.accessAdmin,
        isLegalRepresentative: isLegalRepresentative,
        canChangeCargo: canChangeCargo,
        changeableRoleCode: changeableRoleCode,
      );
}

/// Solicitud de acceso recibida o invitacion enviada.
@immutable
class AccessEntry {
  /// Crea la entrada.
  const AccessEntry({
    required this.id,
    required this.person,
    required this.name,
    required this.document,
    required this.role,
    required this.date,
    this.requestId,
    this.isOwn = false,
    this.roleCode,
  });

  /// Identificador estable.
  final String id;

  /// Cedula completa (`V-33333333`).
  final String person;

  /// Nombre.
  final String name;

  /// Cedula, enmascarada.
  final String document;

  /// Rol.
  final String role;

  /// Fecha, ya formateada.
  final String date;

  /// Identificador de la solicitud en el backend (datos reales).
  final int? requestId;

  /// Codigo del cargo (`06`), si se conoce (datos reales).
  final String? roleCode;

  /// `true` si solo se puede rechazar: una solicitud de 01 de antes del
  /// 26/11/2026 (ver `RelationshipRoles.legalRepresentative`).
  bool get onlyRejectable => roleCode == '01';

  /// `true` si la pidio quien esta mirando. Nadie resuelve su propia
  /// solicitud: el backend responde 409 `RELATIONSHIP_RESOLVE_OWN_REQUEST`.
  final bool isOwn;
}

/// Los accesos de la empresa.
///
/// Solo lo pendiente: una solicitud resuelta o una invitacion cancelada sale
/// de la lista.
@immutable
class CompanyAccess {
  /// Crea los accesos.
  const CompanyAccess({
    required this.members,
    required this.requests,
    required this.invitations,
  });

  /// Personas con acceso, activas o revocadas.
  final List<CompanyMember> members;

  /// Solicitudes pendientes.
  final List<AccessEntry> requests;

  /// Invitaciones por aceptar.
  final List<AccessEntry> invitations;

  /// Las personas con acceso vigente.
  List<CompanyMember> get activeMembers =>
      members.where((member) => member.isActive).toList();

  /// Lo que ya se sabe de [document] (`V-13854622`) con lo cargado: si ya
  /// tiene acceso, una invitacion o una solicitud pendiente. Sin nada de eso
  /// es [InviteCheck.canInvite]; si tiene cuenta lo dice el backend al
  /// invitar.
  ///
  /// Compara por RIF: en los datos reales la cedula del miembro viene
  /// enmascarada, y `V-1234567` es la misma persona que `V-01234567`.
  InviteCheck checkInvite(String document) {
    final rif = _rawRifOf(document);
    if (rif == null) return InviteCheck.canInvite;
    bool same(String? other) => other != null && _rawRifOf(other) == rif;
    if (activeMembers.any((m) => same(m.person) || m.rif == rif)) {
      return InviteCheck.hasAccess;
    }
    if (invitations.any((i) => same(i.person))) return InviteCheck.invited;
    if (requests.any((r) => same(r.person))) return InviteCheck.hasRequest;
    return InviteCheck.canInvite;
  }

  static String? _rawRifOf(String document) =>
      personRifOf(document)?.replaceAll('-', '');

  /// `true` si [member] es el unico representante legal (01) vigente. Para
  /// no dejar a la empresa sin administrador solo cuenta el 01 (T1, D6):
  /// quitar la marca de administrador nunca bloquea.
  bool isOnlyLegalRepresentative(CompanyMember member) =>
      member.isLegalRepresentative &&
      activeMembers.where((m) => m.isLegalRepresentative).length == 1;
}

/// Que pasa al invitar a una cedula: los casos del anexo C de la spec.
enum InviteCheck {
  /// Se puede invitar.
  canInvite,

  /// No tiene cuenta personal activa.
  noAccount,

  /// Su activacion sigue pendiente.
  pendingActivation,

  /// Ya tiene acceso.
  hasAccess,

  /// Ya tiene una invitacion pendiente.
  invited,

  /// Tiene una solicitud pendiente.
  hasRequest,
}

/// Desenlace de invitar a una persona.
sealed class InviteResult {
  const InviteResult();
}

/// La invitacion quedo enviada, por aceptar.
@immutable
final class InviteSent extends InviteResult {
  /// Crea el desenlace.
  const InviteSent(this.invitation);

  /// La invitacion, con el nombre de la persona.
  final AccessEntry invitation;
}

/// No se envio: [reason] dice por que (nunca [InviteCheck.canInvite]).
@immutable
final class InviteRefused extends InviteResult {
  /// Crea el desenlace.
  const InviteRefused(this.reason);

  /// Por que no se envio.
  final InviteCheck reason;
}

/// Desenlace de cancelar una invitacion.
enum CancelInvitationResult {
  /// Quedo cancelada.
  cancelled,

  /// Ya no estaba pendiente: la persona la respondio o ya no existe.
  noLongerPending,
}

/// Enmascara [document]: `V-33333333` pasa a `V-33***333`.
String maskDocument(String document) {
  final parts = document.split('-');
  final number = parts.last;
  return '${parts.first}-${number.substring(0, 2)}***'
      '${number.substring(number.length - 3)}';
}
