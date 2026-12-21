import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';

/// Datos que necesita la pantalla de Inicio, en sus dos versiones.
///
/// Es Dart puro: no conoce `dio`, ni DTOs, ni Flutter.
///
/// **Nunca lanza.** Todo camino de error viaja como `Error<Failure>` dentro del
/// [Result], igual que `AuthRepository`. Ese es el contrato que permite que las
/// excepciones de `dio` mueran en `data`.
///
/// Son dos metodos y no uno con un parametro opcional porque devuelven cosas
/// distintas: el panel personal trae la lista de empresas vinculadas y el
/// empresarial trae tareas y vencimientos. Un metodo unico obligaria a un tipo
/// de retorno que fuera la union de los dos, con la mitad de los campos en
/// `null` en cada llamada.
///
/// No hay endpoints de dashboard: la identidad (nombre, RIF, correo,
/// telefono) sale de `GET /api/taxpayers/profile/me` y de la sesion; el resto
/// es de demostracion.
abstract interface class HomeRepository {
  /// Panel de la persona natural que inicio sesion.
  Future<Result<PersonalDashboard>> personalDashboard();

  /// Panel de la empresa con este [rif].
  ///
  /// Devuelve un `Error` si el RIF no corresponde a una empresa vinculada al
  /// usuario. Que la app pueda pedir cualquier RIF y el backend lo rechace es
  /// deliberado: la autorizacion la valida el servidor, nunca el cliente.
  Future<Result<CompanyDashboard>> companyDashboard(String rif);

  /// Empresas a las que el perfil puede cambiarse, para el selector.
  ///
  /// Salen de la sesion (claim `empresas` de `/api/auth/me`), no de un
  /// endpoint: por eso es sincrono y no devuelve `Result`.
  List<LinkedCompany> linkedCompanies();
}
