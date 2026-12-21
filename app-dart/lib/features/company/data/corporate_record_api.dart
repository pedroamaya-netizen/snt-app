import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'corporate_record_api.g.dart';

/// Cliente REST del expediente societario de la empresa de la sesion
/// (`tax-payer`, por el gateway).
///
/// Devuelve el JSON crudo (`dynamic`): con `Map<String, dynamic>`
/// retrofit_generator 10 emite codigo que no compila (CLAUDE.md, seccion 7).
@RestApi()
// Un solo endpoint; retrofit necesita la clase abstracta igual.
// ignore: one_member_abstracts
abstract class CorporateRecordApi {
  /// Crea el cliente sobre [dio].
  factory CorporateRecordApi(Dio dio, {String? baseUrl}) = _CorporateRecordApi;

  /// `GET /api/taxpayers/companies/me/corporate-record`, sin parametros.
  @GET('/api/taxpayers/companies/me/corporate-record')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> record();
}
