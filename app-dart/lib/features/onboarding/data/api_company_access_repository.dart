import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';

/// [CompanyAccessRepository] real: lee las relaciones y solicitudes de la
/// persona en `tax-payer` y envia la solicitud de cargo.
class ApiCompanyAccessRepository implements CompanyAccessRepository {
  /// Crea el repositorio sobre la fuente de relaciones.
  const ApiCompanyAccessRepository(this._source);

  final RelationshipsSource _source;

  @override
  CompanyAccessStanding? standingFor(String number) => null;

  @override
  CompanyTestPerson? testPersonFor(String number) => null;

  @override
  Future<Result<List<CatalogOption>>> requestableRoles() async {
    // Desde el 2026-11-26 (T1 MR 2) la persona solo pide el 06: otro cargo
    // responde 400 `RELATIONSHIP_ROLE_NOT_REQUESTABLE`.
    final result = await _source.roles(purpose: RolePurpose.request);
    return switch (result) {
      Success(:final value) => Success([
        for (final role in value)
          CatalogOption(
            code: role.code,
            label: companyCargoName(role.description),
          ),
      ]),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<CompanyStanding>> standingIn(String companyRif) async {
    final rif = rawRif(companyRif);
    bool ofCompany(RelationshipPartyDto party) =>
        party.rif != null && rawRif(party.rif!) == rif;

    final relations = await _source.myRelationships();
    switch (relations) {
      case Error(:final failure):
        return Error(failure);
      case Success(:final value):
        final linked = value.any(
          (r) => r.authorized && ofCompany(r.counterpart),
        );
        if (linked) {
          return const Success(CompanyStanding(CompanyAccessStanding.linked));
        }
    }

    final requests = await _source.myRequests(const [
      RelationshipStatus.pending,
      RelationshipStatus.rejected,
    ]);
    switch (requests) {
      case Error(:final failure):
        return Error(failure);
      case Success(:final value):
        // Una invitacion pendiente de la empresa gana: la persona la puede
        // resolver sola, sin esperar a nadie.
        for (final request in value) {
          if (request.isInvitation &&
              request.status == RelationshipStatus.pending &&
              ofCompany(request.company)) {
            return Success(
              CompanyStanding(
                CompanyAccessStanding.invitationPending,
                role: companyCargoName(request.role.description),
                requestId: request.requestId,
              ),
            );
          }
        }
        // Solo lo que pidio la persona: una invitacion de la empresa viene
        // en la misma lista y no es una solicitud suya.
        final mine = value
            .where((r) => !r.isInvitation && ofCompany(r.company))
            .toList();
        for (final (status, standing) in [
          (RelationshipStatus.pending, CompanyAccessStanding.requestPending),
          (RelationshipStatus.rejected, CompanyAccessStanding.requestRejected),
        ]) {
          for (final request in mine) {
            if (request.status == status) {
              return Success(
                CompanyStanding(
                  standing,
                  role: companyCargoName(request.role.description),
                ),
              );
            }
          }
        }
        return const Success(CompanyStanding(CompanyAccessStanding.unlinked));
    }
  }

  @override
  Future<Result<AccessRequestResult>> requestAccess({
    required String companyRif,
    required CatalogOption role,
  }) async {
    final result = await _source.createRequest(
      companyRif: rawRif(companyRif),
      relationCode: role.code,
    );
    return switch (result) {
      Success(:final value) => Success(switch (value) {
        RequestCreated() => AccessRequestSent(role.label),
        RequestAlreadyPending() => const AccessRequestAlreadyPending(),
        RoleAlreadyAuthorized() => const AccessRequestAlreadyAuthorized(),
      }),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<InvitationAnswer>> answerInvitation(
    int requestId, {
    required bool accept,
  }) async {
    final result = accept
        ? await _source.acceptInvitation(requestId)
        : await _source.rejectInvitation(requestId);
    return switch (result) {
      Success(value: InvitationAnswered()) => const Success(
        InvitationAnswer.answered,
      ),
      Success(value: InvitationNoLongerPending()) => const Success(
        InvitationAnswer.noLongerPending,
      ),
      Error(:final failure) => Error(failure),
    };
  }
}
