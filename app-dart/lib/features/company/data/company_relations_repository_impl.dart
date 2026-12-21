import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/relationships/relationship_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/company/data/company_demo_workspace.dart';
import 'package:seniat/features/company/domain/company_relations_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';

/// [CompanyRelationsRepository] sobre `GET /api/taxpayers/profile/me`.
///
/// Con la sesion de la empresa, el perfil trae `legalRepresentative`. Usa la
/// cache de [TaxpayerProfileSource], la misma del Inicio y del RIF.
///
/// Los `shareholders` del perfil (socios, directivos y autorizados del
/// padron) ya no se leen: desde T4 (2026-12-07) los accionistas salen del
/// SAREN, decision de Ezequiel (`ApiCompanyShareholdersRepository`).
class ApiCompanyRelationsRepository implements CompanyRelationsRepository {
  /// Crea el repositorio.
  const ApiCompanyRelationsRepository(this._source);

  final TaxpayerProfileSource _source;

  /// Relacion que se muestra cuando el padron no la informa. El
  /// representante legal llega siempre sin ella.
  static const representativeRelation = 'Representante legal';

  @override
  Future<Result<CompanyRelations>> load() async {
    return switch (await _source.me()) {
      Success(:final value) => Success(relationsOf(value)),
      Error(:final failure) => Error(failure),
    };
  }

  /// Mapea el perfil al representante legal. Sin nombre ni documento no hay
  /// nada que mostrar de el.
  static CompanyRelations relationsOf(TaxpayerProfileDto profile) {
    final representative = profile.legalRepresentative;
    return CompanyRelations(
      legalRepresentative: representative == null
          ? null
          : _person(representative, fallbackRelation: representativeRelation),
    );
  }

  static CompanyRelatedPerson? _person(
    TaxpayerRelationDto dto, {
    required String fallbackRelation,
  }) {
    final rif = TaxpayerFormat.clean(dto.rif);
    final names = [
      TaxpayerFormat.clean(dto.firstName),
      TaxpayerFormat.clean(dto.lastName),
    ].nonNulls;
    final personDocument = personDocumentOfRif(rif);
    final document = personDocument != null
        ? maskDocument(personDocument)
        : (rif == null ? null : TaxpayerFormat.rif(rif));
    if (names.isEmpty && document == null) return null;

    final relation = TaxpayerFormat.clean(dto.relationDescription);
    return CompanyRelatedPerson(
      name: names.isEmpty ? document! : names.join(' '),
      document: document,
      relation: relation == null
          ? fallbackRelation
          : companyCargoName(relation),
    );
  }
}

/// [CompanyRelationsRepository] de demostracion, para `USE_FAKE_AUTH`.
///
/// El representante de la plantilla de [CompanyDemoWorkspace], recortado a
/// lo que el backend real informa: nombre, documento y relacion.
class DemoCompanyRelationsRepository implements CompanyRelationsRepository {
  /// Crea el repositorio.
  const DemoCompanyRelationsRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada. Cero en los tests.
  final Duration latency;

  @override
  Future<Result<CompanyRelations>> load() async {
    await Future<void>.delayed(latency);
    final structure = CompanyDemoWorkspace.workspace.structure;
    final representative = structure.representatives.firstOrNull;
    return Success(
      CompanyRelations(
        legalRepresentative: representative == null
            ? null
            : CompanyRelatedPerson(
                name: representative.name,
                document: representative.document,
                relation: ApiCompanyRelationsRepository.representativeRelation,
              ),
      ),
    );
  }
}
