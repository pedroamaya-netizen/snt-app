import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'company_tasks_api.g.dart';

/// Cliente REST de las tareas de la empresa de la sesion (`tax-payer`, por
/// el gateway).
///
/// Devuelve el JSON crudo (`dynamic`): con `Map<String, dynamic>`
/// retrofit_generator 10 emite codigo que no compila (CLAUDE.md, seccion 7).
@RestApi()
// Un solo endpoint; retrofit necesita la clase abstracta igual.
// ignore: one_member_abstracts
abstract class CompanyTasksApi {
  /// Crea el cliente sobre [dio].
  factory CompanyTasksApi(Dio dio, {String? baseUrl}) = _CompanyTasksApi;

  /// `GET /api/taxpayers/companies/me/tasks`: que le falta hacer a la
  /// empresa. Sin parametros: la empresa sale del token. El gateway corta a
  /// los 5 s y la respuesta es `no-store`.
  @GET('/api/taxpayers/companies/me/tasks')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> tasks();
}
