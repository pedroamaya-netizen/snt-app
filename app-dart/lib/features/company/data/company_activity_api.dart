import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'company_activity_api.g.dart';

/// Cliente REST del historial de actividad de la empresa de la sesion
/// (`tax-payer`, por el gateway).
///
/// Devuelve el JSON crudo (`dynamic`): con `Map<String, dynamic>`
/// retrofit_generator 10 emite codigo que no compila (CLAUDE.md, seccion 7).
@RestApi()
// Un solo endpoint; retrofit necesita la clase abstracta igual.
// ignore: one_member_abstracts
abstract class CompanyActivityApi {
  /// Crea el cliente sobre [dio].
  factory CompanyActivityApi(Dio dio, {String? baseUrl}) = _CompanyActivityApi;

  /// `GET /api/taxpayers/companies/me/activity`: una pagina del historial, de
  /// lo mas reciente a lo mas antiguo. [cursor] es el `nextCursor` de la
  /// pagina anterior, opaco; sin el, la primera.
  @GET('/api/taxpayers/companies/me/activity')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> page({
    @Query('size') required int size,
    @Query('cursor') String? cursor,
  });
}
