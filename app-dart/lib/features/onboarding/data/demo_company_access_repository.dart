import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/data/company_access_demo_source.dart';
import 'package:seniat/features/onboarding/domain/company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';

/// [CompanyAccessRepository] simulado, en todos los flavors.
class DemoCompanyAccessRepository implements CompanyAccessRepository {
  /// Crea el repositorio. [delay] imita la espera del prototipo.
  const DemoCompanyAccessRepository({
    this.delay = const Duration(milliseconds: 900),
  });

  /// Cuanto tarda en responder una solicitud.
  final Duration delay;

  @override
  CompanyAccessStanding? standingFor(String number) =>
      CompanyAccessDemoSource.standings[int.tryParse(number.trim())];

  @override
  CompanyTestPerson? testPersonFor(String number) =>
      CompanyAccessDemoSource.people[int.tryParse(number.trim())];

  /// Como `relationships/roles?purpose=REQUEST` desde el 2026-11-26: solo
  /// el 06.
  static const _roles = [
    CatalogOption(code: '06', label: 'Autorizado uso internet'),
  ];

  @override
  Future<Result<List<CatalogOption>>> requestableRoles() async =>
      const Success(_roles);

  @override
  Future<Result<CompanyStanding>> standingIn(String companyRif) async =>
      const Success(CompanyStanding(CompanyAccessStanding.unlinked));

  @override
  Future<Result<AccessRequestResult>> requestAccess({
    required String companyRif,
    required CatalogOption role,
  }) async {
    await Future<void>.delayed(delay);
    return Success(AccessRequestSent(role.label));
  }

  @override
  Future<Result<InvitationAnswer>> answerInvitation(
    int requestId, {
    required bool accept,
  }) async {
    await Future<void>.delayed(delay);
    return const Success(InvitationAnswer.answered);
  }
}
