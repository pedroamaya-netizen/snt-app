import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';

part 'new_person_api.g.dart';

/// Inscripcion de persona natural nueva
/// (`/api/onboarding/process/new-person`), mas la certificacion del SAIME
/// que la acompana.
///
/// Los pasos son publicos y sin JWT. **Nada se reintenta**: abrir consume el
/// captcha y el registro y el cierre escriben. Las respuestas llegan crudas
/// (`dynamic`) y las lee `ApiNewPersonRepository`: los errores traen campos
/// propios (`rif`, `nextAction`) que el mapeo general de errores descarta.
@RestApi()
abstract class NewPersonApi {
  /// Crea el cliente sobre [dio].
  factory NewPersonApi(Dio dio, {String? baseUrl}) = _NewPersonApi;

  /// Abre o retoma el proceso. Consume el captcha.
  @POST('/api/onboarding/process/new-person')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<dynamic> open(@Body() Map<String, dynamic> body);

  /// Crea la verificacion facial con la referencia del proceso. Firmada con
  /// HMAC, como el resto de `external-bridge-service`.
  @POST('/api/saime/certifications')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    HmacInterceptor.signFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<dynamic> startCertification(@Body() Map<String, dynamic> body);

  /// Confirma el rostro. 409 mientras el SAIME no decide; idempotente.
  @POST('/api/onboarding/process/new-person/identity')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<dynamic> identity(@Body() Map<String, dynamic> body);

  /// Donde quedo el proceso. Seguro de repetir.
  @GET('/api/onboarding/process/new-person')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<dynamic> status(@Query('sessionToken') String sessionToken);

  /// Guarda el domicilio fiscal. Hasta 60 s: [options] trae el timeout.
  @POST('/api/onboarding/process/new-person/registration')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<dynamic> register(
    @Body() Map<String, dynamic> body,
    @DioOptions() Options options,
  );

  /// Dice si un usuario sirve y propone otros. Responde 200 tambien cuando no
  /// sirve; cada llamada cuenta para el tope por hora.
  @POST('/api/onboarding/process/new-person/username-availability')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<dynamic> usernameAvailability(@Body() Map<String, dynamic> body);

  /// Asigna el RIF, crea la cuenta con el usuario elegido y abre la sesion.
  /// Hasta 60 s.
  @POST('/api/onboarding/process/new-person/completion')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<dynamic> complete(
    @Body() Map<String, dynamic> body,
    @DioOptions() Options options,
  );
}
