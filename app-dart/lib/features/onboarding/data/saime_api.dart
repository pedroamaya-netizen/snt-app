import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/saime_dtos.dart';

part 'saime_api.g.dart';

/// Cliente REST de la verificacion facial de `external-bridge-service`.
///
/// **Los dos endpoints van firmados con HMAC y sin JWT**, que es al reves que
/// el resto de la API. El backend protegio estas rutas con firma de cliente
/// justamente porque la verificacion de identidad ocurre durante la activacion
/// de la cuenta, cuando todavia no hay sesion. Ver `docs/backend-api.md`.
@RestApi()
abstract class SaimeApi {
  /// Crea el cliente sobre [dio].
  factory SaimeApi(Dio dio, {String? baseUrl}) = _SaimeApi;

  /// Crea una verificacion facial y devuelve la transaccion.
  ///
  /// El `code` de la respuesta es lo que abre la camara del SDK de BCS.
  ///
  /// Va marcado como idempotente para el `RetryInterceptor`: **no lo es**, pero
  /// tampoco se reintenta, porque el interceptor solo reintenta lo que se marca
  /// y este flag no esta puesto. Se deja constancia para que nadie lo agregue
  /// sin pensarlo: un reintento crearia una segunda transaccion en SAIME.
  @POST('/api/saime/verifications')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    HmacInterceptor.signFlag: true,
  })
  Future<SaimeTransactionDto> startVerification(
    @Body() StartFaceVerificationRequestDto body,
  );

  /// Consulta el estado de una verificacion ya creada.
  @GET('/api/saime/verifications/{code}')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    HmacInterceptor.signFlag: true,
  })
  Future<SaimeTransactionDto> verification(@Path('code') String code);
}
