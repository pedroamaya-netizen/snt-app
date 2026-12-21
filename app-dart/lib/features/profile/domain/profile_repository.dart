import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';

/// Los datos de la cuenta de quien inicio sesion.
///
/// Es Dart puro y **nunca lanza**: todo error viaja como `Error<Failure>`.
///
/// **Ningun metodo recibe el perfil activo**, a diferencia de los repositorios
/// de la Cartelera y del Wallet. No es un olvido: Perfil habla siempre de la
/// persona que entro, y operar en nombre de una empresa no cambia quien sos ni
/// cuales son tus empresas. La ficha de una empresa vinculada
/// se pide aparte, y es informacion *sobre* la empresa, no *desde* ella.
///
/// Contrato:
///
/// | Metodo | Path |
/// |---|---|
/// | [profile] | `GET /api/taxpayers/profile/me` |
/// | [companies] | los vinculos de la sesion (claim `empresas`) |
/// | [companiesSince] | `GET /api/taxpayers/relationships/me` |
/// | [leaveCompany] | `POST /api/taxpayers/relationships/me/companies/{rif}/leave` |
abstract interface class ProfileRepository {
  /// Identidad digital de la persona.
  Future<Result<UserProfile>> profile();

  /// Empresas vinculadas, con su ficha.
  Future<Result<List<LinkedCompanyDetail>>> companies();

  /// Desde cuando la persona esta en cada empresa: el «Desde» de la ficha.
  ///
  /// Por RIF sin guiones. Con varias relaciones con la misma empresa, la mas
  /// antigua. Una empresa sin fecha no esta en el mapa.
  Future<Result<Map<String, DateTime>>> companiesSince();

  /// La persona sale de la empresa [rif] (B-06), sin motivo: el diseño no lo
  /// pide. No relee las empresas: eso lo hace quien llama.
  Future<Result<LeaveCompanyOutcome>> leaveCompany(String rif);
}
