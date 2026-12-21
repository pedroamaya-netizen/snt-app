import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'company_session_api.g.dart';

/// Cliente REST de `GET /api/taxpayers/companies/me/session` (tax-payer, T1
/// MR 1, 2026-11-26).
///
/// Devuelve JSON crudo (`dynamic`): con `Map<String, dynamic>`
/// retrofit_generator 10 emite codigo que no compila (CLAUDE.md §7).
@RestApi()
// ignore: one_member_abstracts, retrofit necesita la clase abstracta
abstract class CompanySessionApi {
  /// Crea el cliente sobre [dio].
  factory CompanySessionApi(Dio dio, {String? baseUrl}) = _CompanySessionApi;

  /// Empresa, persona, rol y permisos de la sesion actual.
  @GET('/api/taxpayers/companies/me/session')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> session();
}
