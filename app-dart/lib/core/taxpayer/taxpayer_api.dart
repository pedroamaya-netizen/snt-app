import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

part 'taxpayer_api.g.dart';

/// Cliente REST del servicio `ve.gov.seniat.taxpayer`.
///
/// Solo expone `profile/me`. `GET /api/taxpayers/profile?identifier=` existe,
/// pero es **solo para funcionarios**: a un contribuyente le responde 403, asi
/// que no tiene sentido declararlo aca. Ver `docs/backend-api.md`.
@RestApi()
// Un solo metodo a proposito: es el unico endpoint que un contribuyente puede
// llamar, y retrofit necesita la clase abstracta para generar el cliente.
// ignore: one_member_abstracts
abstract class TaxpayerApi {
  /// Crea el cliente sobre [dio].
  factory TaxpayerApi(Dio dio, {String? baseUrl}) = _TaxpayerApi;

  /// Perfil del padron de quien inicio sesion.
  ///
  /// El contribuyente sale del token, no de la peticion. `Accept-Language` va
  /// explicito para que los mensajes de error lleguen en español aunque el
  /// servidor cambie su idioma por defecto.
  @GET('/api/taxpayers/profile/me')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<TaxpayerProfileDto> profileMe();
}
