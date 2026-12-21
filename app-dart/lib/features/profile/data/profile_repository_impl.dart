import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/data/taxpayer_user_profile_mapper.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';

/// Implementacion de demostracion de [ProfileRepository].
class DemoProfileRepository implements ProfileRepository {
  /// Crea el repositorio.
  ///
  /// [latency] es cero en los tests: `pumpAndSettle` se cuelga esperando un
  /// timer real.
  const DemoProfileRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada de cada consulta.
  final Duration latency;

  @override
  Future<Result<UserProfile>> profile() async {
    await Future<void>.delayed(latency);
    return const Success(ProfileDemoSource.profile);
  }

  @override
  Future<Result<List<LinkedCompanyDetail>>> companies() async {
    await Future<void>.delayed(latency);
    return const Success(ProfileDemoSource.companies);
  }

  @override
  Future<Result<Map<String, DateTime>>> companiesSince() async {
    await Future<void>.delayed(latency);
    return Success(ProfileDemoSource.companiesSince);
  }

  /// La demo no sale de ninguna empresa: no hay vinculos que cambiar.
  @override
  Future<Result<LeaveCompanyOutcome>> leaveCompany(String rif) async {
    await Future<void>.delayed(latency);
    return const Error(
      UnknownFailure(message: 'No disponible en la demostración.'),
    );
  }
}

/// Implementacion de [ProfileRepository] sobre el padron.
///
/// [profile] sale del backend (`GET /api/taxpayers/profile/me`) y
/// [companies], de los vinculos de la sesion.
///
/// **Sin datos de demostracion** (decision de Ezequiel, 2026-11-23): sin
/// identidad de sesion es un error. La plantilla del prototipo ([demo]) solo
/// existe con `USE_FAKE_AUTH`.
class ProfileRepositoryImpl implements ProfileRepository {
  /// Crea el repositorio.
  const ProfileRepositoryImpl({
    required this._source,
    required this._identity,
    this.demo,
    this._links = SessionLinks.none,
    this._relationships,
  });

  final TaxpayerProfileSource _source;

  /// `relationships/me`. `null` con `USE_FAKE_AUTH`: el token falso no
  /// existe en dev y responde la demo.
  final RelationshipsSource? _relationships;
  final SessionLinks _links;
  final TaxpayerIdentity? _identity;

  /// La plantilla del prototipo, solo con `USE_FAKE_AUTH`.
  final ProfileRepository? demo;

  static const _unavailable = UnknownFailure(
    message: sessionTaxpayerUnavailableMessage,
  );

  @override
  Future<Result<UserProfile>> profile() async {
    if (_identity == null) {
      return demo?.profile() ?? Future.value(const Error(_unavailable));
    }

    return switch (await _source.me()) {
      Success(:final value) => Success(
        value.toUserProfile(),
      ),
      Error(:final failure) => Error<UserProfile>(failure),
    };
  }

  /// Las empresas reales de la sesion, sin la cuenta a la que se vuelve.
  ///
  /// Con sesion y sin identidad no hay lista: la demo mostraria empresas
  /// ajenas.
  @override
  Future<Result<List<LinkedCompanyDetail>>> companies() async {
    final identity = _identity;
    if (identity == null) {
      return demo?.companies() ?? Future.value(const Error(_unavailable));
    }
    final homeRif = _links.origin?.rif ?? identity.rif;
    return Success([
      for (final company in _links.selectable(homeRif: homeRif))
        LinkedCompanyDetail(
          legalName: company.legalName,
          rif: company.displayRif,
          status: 'Activo',
          role: company.roleLabel,
        ),
    ]);
  }

  @override
  Future<Result<Map<String, DateTime>>> companiesSince() async {
    final relationships = _relationships;
    if (_identity == null || relationships == null) {
      return demo?.companiesSince() ??
          Future.value(
            _identity == null
                ? const Error(_unavailable)
                : const Success(<String, DateTime>{}),
          );
    }
    return switch (await relationships.myRelationships()) {
      Success(:final value) => Success(companiesSinceOf(value)),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<LeaveCompanyOutcome>> leaveCompany(String rif) {
    final relationships = _relationships;
    if (_identity == null || relationships == null) {
      return demo?.leaveCompany(rif) ?? Future.value(const Error(_unavailable));
    }
    return relationships.leaveCompany(rif);
  }
}

/// La fecha mas antigua de cada empresa en [relations], por RIF sin
/// guiones. Sin RIF (la empresa no esta en la base nueva) o sin fecha, no
/// cuenta.
Map<String, DateTime> companiesSinceOf(Iterable<RelationshipDto> relations) {
  final since = <String, DateTime>{};
  for (final relation in relations) {
    final rif = rawRif(relation.counterpart.rif ?? '');
    final started = DateTime.tryParse(relation.startedOn ?? '');
    if (rif.isEmpty || started == null) continue;
    final known = since[rif];
    if (known == null || started.isBefore(known)) since[rif] = started;
  }
  return since;
}
