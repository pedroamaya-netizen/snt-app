import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';

part 'auth_api.g.dart';

/// Cliente REST de autenticacion del servicio `ve.gov.seniat.auth`.
///
/// Las rutas llevan el prefijo `/api` porque en el ambiente desplegado todos
/// los servicios cuelgan del mismo gateway y se distinguen por el path; los
/// puertos `9101`/`8080` de la coleccion Bruno son para correr los servicios en
/// local y no aplican aca. Ver `docs/backend-api.md`.
///
/// El token es opaco y no se renueva: no hay `refresh` (backend, 2026-12-04).
/// Solo `signin-switch` y `signin-back` entregan uno nuevo, y el anterior deja
/// de servir en el acto.
@RestApi()
abstract class AuthApi {
  /// Crea el cliente sobre [dio].
  factory AuthApi(Dio dio, {String? baseUrl}) = _AuthApi;

  /// Intercambia credenciales por un token de sesion opaco.
  ///
  /// Va marcado con `skipAuth`: si saliera con un `Authorization` vencido, un
  /// 401 de credenciales incorrectas dispararia el camino de sesion caida, y el
  /// usuario veria "sesion expirada" en vez de "clave incorrecta".
  @POST('/api/auth/signin')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<SignInResponseDto> signIn(@Body() SignInRequestDto body);

  /// Dice si [user] tiene una sesion abierta en [channel], que un `signin`
  /// en ese canal cerraria. Publico: no pide token ni captcha.
  ///
  /// Va con `skipAuth` por la misma razon que [signIn], y **sin reintentos**:
  /// la consulta solo sirve para avisar antes de entrar, y si falla la app
  /// sigue al `signin` sin aviso. Tres intentos contra un 503 solo
  /// demorarian el ingreso.
  @GET('/api/auth/session/active')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<SessionActiveResponseDto> sessionActive(
    @Query('user') String user,
    @Query('channel') String channel,
  );

  /// Cierra en el servidor la sesion del token [bearer] (`Bearer ...`). 204
  /// sin cuerpo, idempotente.
  ///
  /// Va por un cliente sin `AuthInterceptor` y con el header explicito: un
  /// 401 aca no puede disparar el `forceLogout` que vuelve a llamar aca, y
  /// asi tambien sirve para cerrar una sesion cuyo token la app no guardo.
  @POST('/api/auth/logout')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<void> logout(@Header('Authorization') String bearer);

  /// Devuelve el usuario de la sesion activa, leido de la base en cada
  /// llamada. `documentoIdentidad` y los correos llegan enmascarados.
  @GET('/api/auth/me')
  Future<MeResponseDto> me();

  /// Cambia la sesion a una empresa asociada. Devuelve un token a nombre de
  /// la empresa, cuyo `/me` trae `origen` y `origenUsername`; el actual deja
  /// de servir.
  ///
  /// **No** se marca idempotente: cada intento se audita (`session.switch`) y
  /// el `RetryInterceptor` no reintenta POST. Lleva
  /// [AuthInterceptor.rotatesFlag]: es la rotacion que las demas requests
  /// esperan.
  @POST('/api/auth/signin/switch')
  @Extra({AuthInterceptor.rotatesFlag: true})
  Future<SignInResponseDto> switchSession(
    @Body() SwitchSessionRequestDto body,
  );

  /// Vuelve al usuario de origen. Solo sirve con un token de switch, que
  /// deja de servir. Lleva [AuthInterceptor.rotatesFlag], como
  /// [switchSession].
  @POST('/api/auth/signin/back')
  @Extra({AuthInterceptor.rotatesFlag: true})
  Future<SignInResponseDto> restoreSession();

  /// `GET /api/auth/me` con un token que **todavia no** esta guardado.
  ///
  /// Va con `skipAuth` y el header explicito: asi el switch puede confirmar
  /// quien es la identidad nueva antes de reemplazar la sesion, y un 401 aca
  /// no dispara la expulsion del `AuthInterceptor`.
  @GET('/api/auth/me')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<MeResponseDto> meWith(@Header('Authorization') String authorization);
}
