import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';

/// Vinculo de una persona con una empresa y sus solicitudes de acceso.
///
/// Es Dart puro. La implementacion real lee las relaciones y solicitudes del
/// backend; la demo (`USE_FAKE_AUTH`) simula las cedulas de prueba.
abstract interface class CompanyAccessRepository {
  /// Estado simulado de la cedula [number], o `null` si no es de prueba: esa
  /// sigue el camino real. La implementacion real siempre da `null`.
  CompanyAccessStanding? standingFor(String number);

  /// Nombre y contactos de demo de la cedula de prueba [number], o `null`
  /// si no es de prueba. La implementacion real siempre da `null`.
  CompanyTestPerson? testPersonFor(String number);

  /// Cargos que se pueden pedir en una empresa.
  Future<Result<List<CatalogOption>>> requestableRoles();

  /// Como esta la persona que entro respecto a la empresa [companyRif].
  Future<Result<CompanyStanding>> standingIn(String companyRif);

  /// Pide el cargo [role] en la empresa [companyRif].
  Future<Result<AccessRequestResult>> requestAccess({
    required String companyRif,
    required CatalogOption role,
  });

  /// Acepta ([accept]) o rechaza, sin motivo, la invitacion [requestId].
  Future<Result<InvitationAnswer>> answerInvitation(
    int requestId, {
    required bool accept,
  });
}
