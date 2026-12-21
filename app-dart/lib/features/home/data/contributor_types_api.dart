import 'package:dio/dio.dart' hide Headers;
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:retrofit/retrofit.dart';

part 'contributor_types_api.freezed.dart';
part 'contributor_types_api.g.dart';

/// Una fila de `GET /api/types/contribuitor`.
@freezed
abstract class ContributorTypeDto with _$ContributorTypeDto {
  /// Crea la fila.
  const factory ContributorTypeDto({
    /// Codigo (`00`, `10`, `11`, `12`).
    String? codigoTipoContribuyente,

    /// Descripcion en mayusculas ("CONTRIBUYENTE ESPECIAL").
    String? descripcionTipoContribuyente,
  }) = _ContributorTypeDto;

  /// Deserializa desde JSON.
  factory ContributorTypeDto.fromJson(Map<String, dynamic> json) =>
      _$ContributorTypeDtoFromJson(json);
}

/// Catalogo de tipos de contribuyente de `auth-service`.
///
/// Ojo con la ruta: es `contribuitor`, asi esta mapeada en el backend.
@RestApi()
// Un solo metodo: el catalogo no tiene filtros, y retrofit necesita la clase
// abstracta para generar el cliente.
// ignore: one_member_abstracts
abstract class ContributorTypesApi {
  /// Crea el cliente sobre [dio].
  factory ContributorTypesApi(Dio dio, {String? baseUrl}) =
      _ContributorTypesApi;

  /// Tabla completa, sin filtros.
  @GET('/api/types/contribuitor')
  Future<List<ContributorTypeDto>> contributorTypes();
}
