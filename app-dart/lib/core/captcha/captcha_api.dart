import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/captcha/captcha_dtos.dart';
import 'package:seniat/core/network/auth_interceptor.dart';

part 'captcha_api.g.dart';

/// Captcha de `auth-service`: lo piden el login, la apertura de la sesion de
/// onboarding y, mas adelante, el alta de usuario.
///
/// Vive en `core` porque lo consumen dos features que no pueden importarse
/// entre si. Los tres pasos van sin `Authorization`: son publicos.
@RestApi()
abstract class CaptchaApi {
  /// Crea el cliente sobre [dio].
  factory CaptchaApi(Dio dio, {String? baseUrl}) = _CaptchaApi;

  /// Paso 1: pide un token nuevo.
  ///
  /// Devuelve el **UUID pelado en texto plano**, no un JSON. De ahi el
  /// `ResponseType.plain`: con el default, dio intentaria parsear un cuerpo que
  /// no es JSON.
  @GET('/api/captcha/token')
  @DioResponseType(ResponseType.plain)
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<String> captchaToken();

  /// Paso 2: baja la imagen del desafio.
  ///
  /// Responde un `image/png`. **Este request es el que genera el codigo**: sin
  /// el, verificar siempre falla con `captcha invalido`.
  @GET('/api/captcha')
  @DioResponseType(ResponseType.bytes)
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<List<int>> captchaImage(@Query('token') String token);

  /// Paso 3: verifica el codigo que escribio el usuario.
  ///
  /// Responde un booleano crudo (`true` / `false`), **no** un objeto JSON.
  /// `false` significa codigo incorrecto, no error: el token sigue vivo.
  @POST('/api/captcha')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<bool> verifyCaptcha(@Body() VerifyCaptchaRequestDto body);
}
