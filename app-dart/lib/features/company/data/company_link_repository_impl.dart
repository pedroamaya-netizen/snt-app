import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationship_errors.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/features/company/domain/company_link_repository.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

/// [CompanyLinkRepository] real, sobre la API de relaciones.
class ApiCompanyLinkRepository implements CompanyLinkRepository {
  /// Crea el repositorio.
  const ApiCompanyLinkRepository(this._source);

  final RelationshipsSource _source;

  @override
  Future<Result<List<RoleOption>>> roles() async {
    final result = await _source.roles(purpose: RolePurpose.request);
    return switch (result) {
      Success(:final value) => Success([
        for (final role in value)
          RoleOption(
            code: role.code,
            label: companyRoleLabel([role.description]),
            summary: role.summary,
            preselected: role.preselected,
          ),
      ]),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<CompanyLookup>> lookup(String rif) async {
    final result = await _source.companyForRequest(rif);
    return switch (result) {
      Success(value: CompanyFound(:final company)) => Success(
        CompanyLookupFound(name: company.name, relation: _relationOf(company)),
      ),
      Success(value: CompanyNotActivated()) => const Success(
        CompanyLookupNotActivated(),
      ),
      Success(value: CompanyNotFound()) => const Success(
        CompanyLookupNotFound(),
      ),
      Error(:final failure) => Error(failure),
    };
  }

  /// Un cargo autorizado es acceso. Si no, lo pendiente: una solicitud de la
  /// persona antes que una invitacion, como hacia la app con lo que sabia.
  /// Una relacion abierta sin autorizar no es acceso: puede pedir.
  static LinkRelation _relationOf(CompanyForRequestDto company) {
    if (company.relationships.any((r) => r.authorized)) {
      return LinkRelation.member;
    }
    final pending = company.pendingRequests;
    if (pending.any((r) => !r.isInvitation)) return LinkRelation.requested;
    if (pending.any((r) => r.isInvitation)) return LinkRelation.invited;
    return LinkRelation.none;
  }

  @override
  Future<Result<LinkRequestResult>> request({
    required String rif,
    required RoleOption role,
  }) async {
    final result = await _source.createRequest(
      companyRif: rawRif(rif),
      relationCode: role.code,
    );
    return switch (result) {
      Success(value: RequestCreated(:final request)) => Success(
        LinkRequestSent(requestId: request.requestId, role: role.label),
      ),
      Success(value: RequestAlreadyPending()) => const Success(
        LinkRequestAlreadyPending(),
      ),
      Success(value: RoleAlreadyAuthorized()) => const Success(
        LinkRequestAlreadyAuthorized(),
      ),
      // Se activo entre la verificacion y el envio, o al reves.
      Error(:final failure)
          when RelationshipErrors.isCompanyNotActivated(
            failure,
          ) =>
        const Success(LinkCompanyNotActivated()),
      Error(:final failure) => Error(failure),
    };
  }
}

/// [CompanyLinkRepository] de demo (`USE_FAKE_AUTH`): responde segun el RIF
/// escrito. Nada de lo que hay aca es un dato real.
class DemoCompanyLinkRepository implements CompanyLinkRepository {
  /// Crea el repositorio.
  const DemoCompanyLinkRepository();

  /// RIF de prueba de una empresa que no esta activada.
  static const notActivatedRif = 'J999999990';

  /// Como backend desde el 2026-11-26: solo el 06.
  static const _roles = [
    RoleOption(
      code: '06',
      label: 'Autorizado',
      summary: 'Consulta la empresa y descarga sus documentos.',
      preselected: true,
    ),
  ];

  @override
  Future<Result<List<RoleOption>>> roles() async => const Success(_roles);

  /// Razon social de cualquier empresa de la demo.
  static const demoName = 'EMPRESA DE DEMOSTRACIÓN, C.A.';

  @override
  Future<Result<CompanyLookup>> lookup(String rif) async => Success(
    rawRif(rif) == rawRif(notActivatedRif)
        ? const CompanyLookupNotActivated()
        : const CompanyLookupFound(name: demoName, relation: LinkRelation.none),
  );

  @override
  Future<Result<LinkRequestResult>> request({
    required String rif,
    required RoleOption role,
  }) async => Success(LinkRequestSent(requestId: 1, role: role.label));
}
