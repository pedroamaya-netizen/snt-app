import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/identity_process_api.dart';

part 'identity_recovery_api.g.dart';

/// "Recuperar mis datos" (`/api/recovery`): quien ya completo la inscripcion
/// con verificacion de identidad y perdio el acceso.
///
/// Los pasos son publicos y sin JWT: quien recupera no puede iniciar sesion.
/// **Nada se reintenta**: abrir consume el captcha, cada codigo cuenta para el
/// tope por hora, la validacion admite tres intentos y el cierre escribe la
/// clave y los contactos.
@RestApi()
abstract class IdentityRecoveryApi implements IdentityProcessApi {
  /// Crea el cliente sobre [dio].
  factory IdentityRecoveryApi(Dio dio, {String? baseUrl}) =
      _IdentityRecoveryApi;

  /// Abre la recuperacion. Consume el captcha.
  @POST('/api/recovery/open')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<OpenProcessDto> open(@Body() OpenProcessRequestDto body);

  /// Abre la recuperacion con la sesion de una empresa ya identificada, sin
  /// captcha (backend `fde0049d`). Gasta una de las aperturas del token.
  @POST('/api/recovery/open/legal')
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
  @POST('/api/recovery/identity')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<RecoveryIdentityDto> identity(@Body() ProcessTokenRequestDto body);

  /// Envia un codigo al correo o al celular. [options] trae el
  /// `receiveTimeout` propio.
  @POST('/api/recovery/contacts/otp')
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
  @POST('/api/recovery/contacts/otp/validate')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  @override
  Future<void> verifyCode(@Body() ProcessOtpValidationRequestDto body);

  /// Escribe en el padron el correo y el telefono confirmados, fija la clave
  /// y devuelve el JWT. De hasta 30 s en el gateway: [options]
  /// trae el `receiveTimeout` propio.
  @POST('/api/recovery/password')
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
}
