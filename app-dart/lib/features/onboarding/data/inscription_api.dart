import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';

part 'inscription_api.g.dart';

/// Padron temporal que usa el onboarding: busqueda por RIF. Anonimo en el
/// borde.
///
/// Los catalogos del domicilio viven en `CatalogApi` (`core/taxpayer`): el
/// formulario tambien se usa desde Perfil.
@RestApi()
// Un solo endpoint: la busqueda por RIF. El cliente sigue siendo retrofit.
// ignore: one_member_abstracts
abstract class InscriptionApi {
  /// Crea el cliente sobre [dio].
  factory InscriptionApi(Dio dio, {String? baseUrl}) = _InscriptionApi;

  /// `GET /api/v1/inscripciones/busqueda?rifPrevio=`.
  @GET('/api/v1/inscripciones/busqueda')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<PreregistrationSearchDto> searchByPreviousRif(
    @Query('rifPrevio') String rif,
  );
}
