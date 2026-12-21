import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'home_carousel_api.g.dart';

/// Cliente REST del carrusel de Inicio (`tax-account-service`, por el
/// gateway).
///
/// Devuelve JSON crudo (`dynamic`): la lectura estricta la hace
/// `ApiHomeCarouselRepository`, y con `Map<String, dynamic>`
/// retrofit_generator 10 emite codigo que no compila.
@RestApi()
// Un solo endpoint; retrofit necesita la clase abstracta igual.
// ignore: one_member_abstracts
abstract class HomeCarouselApi {
  /// Crea el cliente sobre [dio].
  factory HomeCarouselApi(Dio dio, {String? baseUrl}) = _HomeCarouselApi;

  /// `{ "cards": [...] }`. Sin parametros: el contribuyente sale del token.
  @GET('/api/home/carousel')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> carousel();
}
