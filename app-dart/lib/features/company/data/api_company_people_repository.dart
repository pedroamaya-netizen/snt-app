import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationship_format.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/features/company/domain/company_people_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

/// Codigo del cargo de representante legal: el unico que cuenta para no
/// dejar a la empresa sin administrador (T1, D6).
const _legalRepresentativeCode = '01';

/// Una persona sin RIF no se puede cambiar.
const _missingPerson = ValidationFailure(
  message: 'No pudimos identificar a la persona. Actualiza e intenta de nuevo.',
);

/// Una solicitud sin id del backend no se puede responder.
const _missingRequest = ValidationFailure(
  message: 'No pudimos identificar la solicitud. Actualiza e intenta de nuevo.',
);

/// Una cedula que no es V o E de 1 a 8 digitos: la pantalla no deberia
/// dejarla pasar.
const _invalidDocument = ValidationFailure(
  message: 'Revisa la cédula: V o E y hasta 8 dígitos.',
);

/// Accesos de la empresa leidos de la API de relaciones.
class ApiCompanyPeopleRepository implements CompanyPeopleRepository {
  /// Crea el repositorio.
  const ApiCompanyPeopleRepository(this._source, {required this.links});

  final RelationshipsSource _source;

  /// Vinculos de la sesion: de ahi sale el RIF de quien esta mirando.
  final SessionLinks links;

  @override
  Future<Result<CompanyAccess>> load(String rif) async {
    // La empresa la pone el token de la sesion (`relationships/company`,
    // `relationship-requests/company`), no [rif]: ese solo separa la cache
    // por empresa en `companyAccessProvider`. No pasar otro RIF esperando
    // leer otra empresa.
    final relations = await _source.companyRelationships();
    if (relations case Error(:final failure)) return Error(failure);
    final approved = await _source.companyRequests(
      [RelationshipStatus.approved],
    );
    if (approved case Error(:final failure)) return Error(failure);
    final pending = await _source.companyRequests(
      [RelationshipStatus.pending],
    );
    if (pending case Error(:final failure)) return Error(failure);

    final approvedByRelation = <int, int>{
      for (final request in approved.valueOrNull!)
        if (request.relationId != null) request.relationId!: request.requestId,
    };
    final groups = <String, List<RelationshipDto>>{};
    for (final relation in relations.valueOrNull!) {
      final personRif = relation.counterpart.rif;
      if (personRif == null) continue;
      groups.putIfAbsent(rawRif(personRif), () => []).add(relation);
    }
    final selfRif = links.origin?.rif;
    final own = selfRif == null ? null : rawRif(selfRif);

    return Success(
      CompanyAccess(
        members: [
          for (final MapEntry(:key, :value) in groups.entries)
            _member(key, value, approvedByRelation, isSelf: key == own),
        ],
        // La bandeja trae mezcladas las solicitudes de las personas y las
        // invitaciones de la empresa (`origin`): estas no se aprueban, las
        // responde la persona.
        requests: [
          for (final request in pending.valueOrNull!)
            if (!request.isInvitation) _entry(request),
        ],
        invitations: [
          for (final request in pending.valueOrNull!)
            if (request.isInvitation) _entry(request),
        ],
      ),
    );
  }

  @override
  Future<Result<void>> approve(AccessEntry request) async {
    final id = request.requestId;
    if (id == null) return const Error(_missingRequest);
    return _source.approve(id);
  }

  @override
  Future<Result<void>> reject(AccessEntry request, {String? reason}) async {
    final id = request.requestId;
    if (id == null) return const Error(_missingRequest);
    return _source.reject(id, reason: reason);
  }

  @override
  Future<Result<void>> revoke(CompanyMember member) async {
    for (final id in member.approvedRequestIds) {
      final result = await _source.revoke(id);
      if (result case Error(:final failure)) return Error(failure);
    }
    return const Success(null);
  }

  @override
  Future<Result<List<RoleOption>>> invitableRoles() async {
    final result = await _source.roles(purpose: RolePurpose.invite);
    return switch (result) {
      Success(:final value) => Success([
        for (final role in value)
          RoleOption(
            code: role.code,
            label: companyCargoName(role.description),
            summary: role.summary,
            preselected: role.preselected,
          ),
      ]),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<void>> changeMember(
    CompanyMember member, {
    RoleOption? role,
    bool? accessAdmin,
  }) async {
    final rif = member.rif;
    if (rif == null) return const Error(_missingPerson);
    final result = await _source.changeMember(
      rif,
      relationCode: role?.code,
      accessAdmin: accessAdmin,
    );
    return switch (result) {
      Success() => const Success(null),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<InviteResult>> invite({
    required String document,
    required RoleOption role,
  }) async {
    final personRif = personRifOf(document);
    if (personRif == null) return const Error(_invalidDocument);
    final result = await _source.invite(
      personRif: personRif,
      relationCode: role.code,
    );
    return switch (result) {
      Success(value: InvitationSent(:final invitation)) => Success(
        InviteSent(_entry(invitation)),
      ),
      Success(value: InvitationAlreadyPending()) => const Success(
        InviteRefused(InviteCheck.invited),
      ),
      Success(value: InvitationAlreadyAuthorized()) => const Success(
        InviteRefused(InviteCheck.hasAccess),
      ),
      Success(value: InvitedPersonNotFound()) => const Success(
        InviteRefused(InviteCheck.noAccount),
      ),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<CancelInvitationResult>> cancelInvitation(
    AccessEntry invitation,
  ) async {
    final id = invitation.requestId;
    if (id == null) return const Error(_missingRequest);
    final result = await _source.cancelInvitation(id);
    return switch (result) {
      Success(value: RequestCancelled()) => const Success(
        CancelInvitationResult.cancelled,
      ),
      Success(value: RequestNoLongerPending()) => const Success(
        CancelInvitationResult.noLongerPending,
      ),
      Error(:final failure) => Error(failure),
    };
  }

  CompanyMember _member(
    String rif,
    List<RelationshipDto> relations,
    Map<int, int> approvedByRelation, {
    required bool isSelf,
  }) {
    final first = relations.first;
    final roles = [
      for (final r in relations) companyCargoName(r.role.description),
    ];
    final dates = [
      for (final r in relations)
        if (r.startedOn != null) r.startedOn!,
    ]..sort();
    final document = personDocumentOfRif(rif);
    final appRelations = [
      for (final r in relations)
        if (approvedByRelation[r.relationId] != null) r,
    ];
    return CompanyMember(
      id: 'rel-$rif',
      rif: rif,
      name: first.counterpart.name ?? rif,
      document: document == null ? rif : maskDocument(document),
      role: roles.join(', '),
      since: dates.isEmpty ? '' : _date(dates.first),
      isSelf: isSelf,
      accessAdmin: relations.any((r) => r.accessAdmin),
      isLegalRepresentative: relations.any(
        (r) => r.role.code == _legalRepresentativeCode,
      ),
      // El backend cambia el cargo de la unica relacion creada en la app;
      // con dos no sabe cual (409).
      canChangeCargo: appRelations.length == 1,
      changeableRoleCode: appRelations.length == 1
          ? appRelations.single.role.code
          : null,
      approvedRequestIds: [
        for (final r in relations)
          if (approvedByRelation[r.relationId] != null)
            approvedByRelation[r.relationId]!,
      ],
      hasRegistryRoles: relations.any(
        (r) => !approvedByRelation.containsKey(r.relationId),
      ),
    );
  }

  AccessEntry _entry(RelationshipRequestDto request) {
    final document = personDocumentOfRif(request.solicitant.rif);
    final selfRif = links.origin?.rif;
    final solicitantRif = request.solicitant.rif;
    return AccessEntry(
      id: '${request.requestId}',
      requestId: request.requestId,
      person: document ?? request.solicitant.rif ?? '',
      name: request.solicitant.name ?? '',
      document: document == null ? '' : maskDocument(document),
      role: companyCargoName(request.role.description),
      date: request.requestedAt == null ? '' : _date(request.requestedAt!),
      roleCode: request.role.code,
      isOwn:
          selfRif != null &&
          solicitantRif != null &&
          rawRif(selfRif) == rawRif(solicitantRif),
    );
  }

  /// `2026-11-06...` pasa a `06/11/2026`.
  static String _date(String iso) {
    final day = iso.length >= 10 ? iso.substring(0, 10) : iso;
    final parts = day.split('-');
    if (parts.length != 3) return iso;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }
}
