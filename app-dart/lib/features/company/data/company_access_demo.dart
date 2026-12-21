import 'package:seniat/features/company/domain/entities/company_access.dart';

/// Datos de prueba de los accesos: los del prototipo y el anexo C de la spec.
///
/// Dependen de **lo que se escribe**, asi que funcionan igual para cualquier
/// usuario real. Nada de lo que hay aca es un dato real.
abstract final class CompanyAccessDemo {
  /// Estado inicial.
  static const initial = CompanyAccess(
    members: [
      CompanyMember(
        id: 'mem-admin',
        name: 'Administrador de la empresa',
        document: 'Cuenta de la sesión',
        role: accessAdminRole,
        since: '16/10/2026',
        isSelf: true,
        accessAdmin: true,
        isLegalRepresentative: true,
        approvedRequestIds: [1],
      ),
      CompanyMember(
        id: 'mem-carlos',
        name: 'Carlos Rivas',
        document: 'V-11***111',
        role: accessAdminRole,
        since: '20/11/2019',
        accessAdmin: true,
        isLegalRepresentative: true,
        approvedRequestIds: [1],
      ),
      CompanyMember(
        id: 'mem-mariana',
        name: 'Mariana Salas',
        document: 'V-33***333',
        role: accessDefaultRole,
        since: '28/07/2026',
        approvedRequestIds: [1],
        canChangeCargo: true,
        changeableRoleCode: '06',
      ),
    ],
    requests: [
      AccessEntry(
        id: 'sol-elena',
        person: 'V-55555555',
        name: 'Elena Suárez',
        document: 'V-55***555',
        role: accessDefaultRole,
        date: '16/10/2026',
      ),
    ],
    invitations: [],
  );

  /// Personas de prueba: cedula, nombre y si termino su registro.
  static const people = <String, (String, bool)>{
    'V-11111111': ('Andrea Méndez', true),
    'V-22222222': ('Bruno Salcedo', false),
    'V-33333333': ('Carla Villarroel', true),
    'V-44444444': ('Diego Zamora', false),
    'V-55555555': ('Elena Suárez', true),
    'V-66666666': ('Fabio Contreras', true),
  };

  /// Quien ya tiene acceso, por cedula.
  static const withAccess = {'V-11111111'};

  /// Revisa a quien se quiere invitar.
  static InviteCheck check(String document, CompanyAccess access) {
    final person = people[document];
    if (person == null) return InviteCheck.noAccount;
    if (!person.$2) return InviteCheck.pendingActivation;
    if (withAccess.contains(document) ||
        access.members.any((m) => m.isActive && m.person == document)) {
      return InviteCheck.hasAccess;
    }
    if (access.invitations.any((i) => i.person == document)) {
      return InviteCheck.invited;
    }
    if (access.requests.any((r) => r.person == document)) {
      return InviteCheck.hasRequest;
    }
    return InviteCheck.canInvite;
  }
}
