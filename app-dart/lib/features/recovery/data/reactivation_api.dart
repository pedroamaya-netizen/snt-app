import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/identity_process_api.dart';

part 'reactivation_api.g.dart';

/// Proceso de inscripcion de quien ya tiene RIF (`/api/onboarding/process`),
/// que es la reactivacion de "Ya tenía usuario del SENIAT".
///
/// Los pasos son publicos y sin JWT: no hay cuenta todavia. **Nada se
/// reintenta**: abrir consume el captcha, cada codigo cuenta para el tope por
/// hora, la validacion admite tres intentos y el cierre escribe la clave.
@RestApi()
abstract class ReactivationApi implements IdentityProcessApi {
  /// Crea el cliente sobre [dio].
  factory ReactivationApi(Dio dio, {String? baseUrl}) = _ReactivationApi;

  /// Abre o reabre el proceso. Consume el captcha.
  @POST('/api/onboarding/process')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<OpenProcessDto> open(@Body() OpenProcessRequestDto body);

  /// Entrada unica de «Activa tu cuenta» (B-34): decide el caso de la
  /// cedula y abre su proceso, de persona con cuenta o nueva. Consume el
  /// captcha como [open] y cuenta una sola apertura.
  @POST('/api/onboarding/process/entry')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<ProcessEntryDto> entry(@Body() OpenProcessRequestDto body);

  /// Domicilio fiscal actual de la persona del proceso (B-36), para precargar
  /// el formulario: `{direccion: {...}}` o `{direccion: null}`. Seguro de
  /// repetir. JSON crudo: un `Map` de retrofit no compila.
  @GET('/api/onboarding/process/address')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<dynamic> address(@Query('sessionToken') String sessionToken);

  /// Guarda el domicilio fiscal antes del cierre (B-36). Hasta 30 s en el
  /// gateway: [options] trae el `receiveTimeout` propio.
  @PUT('/api/onboarding/process/address')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<dynamic> saveAddress(
    @Body() Map<String, dynamic> body,
    @DioOptions() Options options,
  );

  /// Abre el proceso con la sesion de una empresa ya identificada, sin
  /// captcha (backend `fde0049d`). Gasta una de las aperturas del token.
  @POST('/api/onboarding/process/legal')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<OpenProcessDto> openForCompany(
    @Body() OpenLegalProcessRequestDto body,
  );

  /// Crea la verificacion facial atada a la referencia del proceso. Va
  /// firmada con HMAC, como el resto de `external-bridge-service`.
  @POST('/api/saime/certifications')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    HmacInterceptor.signFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<CertificationDto> startCertification(
    @Body() StartCertificationRequestDto body,
  );

  /// Confirma el rostro contra la certificacion de la referencia. Responde
  /// 409 mientras el SAIME no decide. Idempotente una vez aprobado.
  @POST('/api/onboarding/process/identity')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<ProcessIdentityDto> identity(@Body() ProcessTokenRequestDto body);

  /// Envia un codigo al correo o al celular. [options] trae el
  /// `receiveTimeout` propio.
  @POST('/api/onboarding/contacts/otp')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<ProcessOtpDto> sendCode(
    @Body() ProcessOtpRequestDto body,
    @DioOptions() Options options,
  );

  /// Valida el codigo. Se descarta la respuesta: el siguiente paso lo decide
  /// la app por los contactos que ya confirmo.
  @POST('/api/onboarding/contacts/otp/validate')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<void> verifyCode(@Body() ProcessOtpValidationRequestDto body);

  /// Fija la clave y devuelve el JWT. De hasta 30 s en el gateway: [options]
  /// trae el `receiveTimeout` propio.
  @POST('/api/onboarding/process/completion')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<CompleteProcessDto> complete(
    @Body() CompleteProcessRequestDto body,
    @DioOptions() Options options,
  );

  /// Abre el proceso de quien ya inicio sesion con el onboarding pendiente
  /// (backend `8c9c4e8d`, 2026-11-17). **Con el JWT, sin captcha**: la cedula
  /// sale de la cuenta, nunca del cuerpo. El cuerpo va vacio, pero va: un
  /// `POST` sin `Content-Type` JSON termina en 500 en el gateway.
  @POST('/api/onboarding/process/pending')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<OpenProcessDto> openPending(@Body() Map<String, dynamic> body);

  /// Cierra ese proceso **sin clave**: guarda los contactos verificados,
  /// marca el onboarding y devuelve un JWT nuevo. 50 s en el gateway:
  /// [options] trae el `receiveTimeout` propio.
  @POST('/api/onboarding/process/pending/completion')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<CompleteProcessDto> completePending(
    @Body() ProcessTokenRequestDto body,
    @DioOptions() Options options,
  );
}
