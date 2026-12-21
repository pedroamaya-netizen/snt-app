import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'company_shareholders_api.g.dart';

/// Cliente REST de los accionistas de la empresa de la sesion, segun el
/// SAREN (`tax-payer`, por el gateway).
///
/// Devuelve el JSON crudo (`dynamic`): con `Map<String, dynamic>`
/// retrofit_generator 10 emite codigo que no compila (CLAUDE.md, seccion 7).
@RestApi()
// Un solo endpoint; retrofit necesita la clase abstracta igual.
// ignore: one_member_abstracts
abstract class CompanyShareholdersApi {
  /// Crea el cliente sobre [dio].
  factory CompanyShareholdersApi(Dio dio, {String? baseUrl}) =
      _CompanyShareholdersApi;

  /// `GET /api/taxpayers/companies/me/shareholders`, sin parametros.
  @GET('/api/taxpayers/companies/me/shareholders')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> shareholders();
}
