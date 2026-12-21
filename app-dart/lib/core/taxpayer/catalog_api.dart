import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';

part 'catalog_api.g.dart';

/// Catalogos del padron que alimentan el formulario de domicilio fiscal.
///
/// Vive en `core` y no en el onboarding porque el formulario lo usan dos
/// features: el paso 7 del onboarding y la edicion desde Perfil. Es anonima
/// en el borde.
@RestApi()
// Un solo metodo a proposito: los catalogos son una ruta parametrizada por
// tipo, y retrofit necesita la clase abstracta para generar el cliente.
// ignore: one_member_abstracts
abstract class CatalogApi {
  /// Crea el cliente sobre [dio].
  factory CatalogApi(Dio dio, {String? baseUrl}) = _CatalogApi;

  /// `GET /api/v1/catalogos/{tipo}`. [parents] lleva los codigos padre que
  /// exigen los catalogos geograficos; faltar uno es 400.
  @GET('/api/v1/catalogos/{tipo}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<List<CatalogEntryDto>> catalog(
    @Path('tipo') String type,
    @Queries() Map<String, dynamic> parents,
  );
}
