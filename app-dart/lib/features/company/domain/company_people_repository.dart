import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

/// Personas con acceso a una empresa y sus solicitudes.
abstract interface class CompanyPeopleRepository {
  /// Los accesos de la empresa con este [rif].
  Future<Result<CompanyAccess>> load(String rif);

  /// Aprueba la solicitud [request].
  Future<Result<void>> approve(AccessEntry request);

  /// Rechaza la solicitud [request], con [reason] si se escribio uno.
  Future<Result<void>> reject(AccessEntry request, {String? reason});

  /// Revoca el acceso de [member], sin motivo (diseño SeniatApp 3).
  Future<Result<void>> revoke(CompanyMember member);

  /// Cargos que se pueden ofrecer al invitar.
  Future<Result<List<RoleOption>>> invitableRoles();

  /// Cambia el cargo de [member] a [role] (solo si
  /// [CompanyMember.canChangeCargo]) o su marca de administrador de accesos
  /// ([accessAdmin]). Al menos uno no es `null`.
  Future<Result<void>> changeMember(
    CompanyMember member, {
    RoleOption? role,
    bool? accessAdmin,
  });

  /// Invita a la persona de [document] (`V-13854622`) al cargo [role].
  Future<Result<InviteResult>> invite({
    required String document,
    required RoleOption role,
  });

  /// Retira la invitacion [invitation], si sigue por aceptar.
  Future<Result<CancelInvitationResult>> cancelInvitation(
    AccessEntry invitation,
  );
}
