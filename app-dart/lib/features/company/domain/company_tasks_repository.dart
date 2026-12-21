import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/company_checklist.dart';

/// Lo que le falta hacer a la empresa de la sesion.
///
/// La empresa sale del token: solo la cuenta de la empresa o su
/// representante legal, tras `signin-switch`, reciben respuesta; el resto,
/// 403. **Nunca lanza.**
// Un solo metodo, como el resto de los repositorios de la app.
// ignore: one_member_abstracts
abstract interface class CompanyTasksRepository {
  /// `GET /api/taxpayers/companies/me/tasks`.
  Future<Result<CompanyChecklist>> checklist();
}
