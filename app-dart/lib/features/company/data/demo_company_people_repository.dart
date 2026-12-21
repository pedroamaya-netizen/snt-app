import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/data/company_access_demo.dart';
import 'package:seniat/features/company/domain/company_people_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

/// Accesos simulados: viven en memoria, por empresa.
class DemoCompanyPeopleRepository implements CompanyPeopleRepository {
  /// Crea el repositorio, con los datos de partida.
  DemoCompanyPeopleRepository();

  final _byRif = <String, CompanyAccess>{};
  String _rif = '';

  CompanyAccess get _state => _byRif[_rif] ?? CompanyAccessDemo.initial;

  @override
  Future<Result<CompanyAccess>> load(String rif) async {
    _rif = rif;
    return Success(_state);
  }

  @override
  Future<Result<void>> approve(AccessEntry request) async {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final state = _state;
    _byRif[_rif] = CompanyAccess(
      members: [
        ...state.members,
        CompanyMember(
          id: 'mem-${request.id}',
          person: request.person,
          name: request.name,
          document: request.document,
          role: request.role,
          since: '${two(now.day)}/${two(now.month)}/${now.year}',
          accessAdmin: request.role == accessAdminRole,
          approvedRequestIds: const [1],
          canChangeCargo: true,
        ),
      ],
      requests: state.requests.where((r) => r.id != request.id).toList(),
      invitations: state.invitations,
    );
    return const Success(null);
  }

  @override
  Future<Result<void>> reject(AccessEntry request, {String? reason}) async {
    final state = _state;
    _byRif[_rif] = CompanyAccess(
      members: state.members,
      requests: state.requests.where((r) => r.id != request.id).toList(),
      invitations: state.invitations,
    );
    return const Success(null);
  }

  @override
  Future<Result<void>> revoke(CompanyMember member) async {
    final state = _state;
    _byRif[_rif] = CompanyAccess(
      members: [
        for (final m in state.members)
          if (m.id == member.id) m.copyWith(isActive: false) else m,
      ],
      requests: state.requests,
      invitations: state.invitations,
    );
    return const Success(null);
  }

  @override
  Future<Result<List<RoleOption>>> invitableRoles() async =>
      const Success(_invitableRoles);

  /// Como `relationships/roles?purpose=INVITE` (T1 MR 2): algunos de los 02
  /// a 09, con el 06 propuesto.
  static const _invitableRoles = [
    RoleOption(
      code: '02',
      label: 'Socio',
      summary:
          'Consulta la empresa, descarga sus documentos y aprueba o rechaza '
          'las solicitudes de acceso.',
    ),
    RoleOption(
      code: '06',
      label: accessDefaultRole,
      summary: 'Consulta la empresa y descarga sus documentos.',
      preselected: true,
    ),
    RoleOption(
      code: '07',
      label: 'Pagador autorizado',
      summary:
          'Consulta la empresa, descarga sus documentos y paga por '
          'internet.',
    ),
  ];

  @override
  Future<Result<void>> changeMember(
    CompanyMember member, {
    RoleOption? role,
    bool? accessAdmin,
  }) async {
    final state = _state;
    _byRif[_rif] = CompanyAccess(
      members: [
        for (final m in state.members)
          if (m.id == member.id)
            m.copyWith(role: role?.label, accessAdmin: accessAdmin)
          else
            m,
      ],
      requests: state.requests,
      invitations: state.invitations,
    );
    return const Success(null);
  }

  @override
  Future<Result<InviteResult>> invite({
    required String document,
    required RoleOption role,
  }) async {
    final state = _state;
    final check = CompanyAccessDemo.check(document, state);
    if (check != InviteCheck.canInvite) return Success(InviteRefused(check));
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final invitation = AccessEntry(
      id: 'inv-$document',
      person: document,
      name: CompanyAccessDemo.people[document]?.$1 ?? document,
      document: maskDocument(document),
      role: role.label,
      date: '${two(now.day)}/${two(now.month)}/${now.year}',
    );
    _byRif[_rif] = CompanyAccess(
      members: state.members,
      requests: state.requests,
      invitations: [...state.invitations, invitation],
    );
    return Success(InviteSent(invitation));
  }

  @override
  Future<Result<CancelInvitationResult>> cancelInvitation(
    AccessEntry invitation,
  ) async {
    final state = _state;
    _byRif[_rif] = CompanyAccess(
      members: state.members,
      requests: state.requests,
      invitations: [
        for (final i in state.invitations)
          if (i.id != invitation.id) i,
      ],
    );
    return const Success(CancelInvitationResult.cancelled);
  }
}
