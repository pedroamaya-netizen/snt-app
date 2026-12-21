import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';

part 'taxpayer_update_api.g.dart';

/// Rutas de `tax-payer` que escriben el expediente de quien inicio sesion.
///
/// Todas van con el token de sesion —scope `taxpayer:read` las lecturas,
/// `taxpayer:write` las escrituras— y el contribuyente **sale del token**:
/// ninguna lleva su identificador. El domicilio fiscal lo resuelve el
/// servidor; las otras direcciones (B-30) llevan el `id` de la fila.
///
/// El correo y los telefonos ya no se escriben aca: backend retiro
/// `PUT email/me` y `GET`/`PATCH phones/me` el 2026-11-11. Se cambian con
/// codigo al dato nuevo en auth-service (`features/profile`).
///
/// Las escrituras van marcadas con [RetryInterceptor.noRetryFlag]: cada una
/// audita y la del domicilio ademas renueva el certificado electronico, asi
/// que repetirla ante un 5xx o un timeout no es inocuo aunque el metodo sea
/// `PUT`.
@RestApi()
abstract class TaxpayerUpdateApi {
  /// Crea el cliente sobre [dio].
  factory TaxpayerUpdateApi(Dio dio, {String? baseUrl}) = _TaxpayerUpdateApi;

  /// `GET /api/taxpayers/addresses/me`: todas las direcciones propias.
  @GET('/api/taxpayers/addresses/me')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<List<TaxpayerAddressDto>> addresses();

  /// `PUT /api/taxpayers/addresses/me`: reemplaza la ubicacion del domicilio
  /// fiscal y devuelve la direccion como quedo guardada.
  @PUT('/api/taxpayers/addresses/me')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<TaxpayerAddressDto> updateFiscalAddress(
    @Body() UpdateFiscalAddressRequestDto body,
  );

  /// `POST /api/taxpayers/addresses/me/others`: registra una direccion que
  /// no es el domicilio fiscal. Responde 201 con la direccion; la app no la
  /// lee, vuelve a pedir la lista.
  ///
  /// Un `POST` no se reintenta por defecto, asi que no hace falta marcarlo.
  @POST('/api/taxpayers/addresses/me/others')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<void> addOtherAddress(@Body() OtherAddressRequestDto body);

  /// `PUT /api/taxpayers/addresses/me/others/{id}`: reemplaza la direccion.
  @PUT('/api/taxpayers/addresses/me/others/{id}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> replaceOtherAddress(
    @Path('id') int id,
    @Body() OtherAddressRequestDto body,
  );

  /// `DELETE /api/taxpayers/addresses/me/others/{id}`: borra la fila del
  /// padron. No se puede deshacer.
  @DELETE('/api/taxpayers/addresses/me/others/{id}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> removeOtherAddress(@Path('id') int id);
}
