import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/recovery/data/dtos/password_recovery_dtos.dart';
import 'package:seniat/features/recovery/data/dtos/recovery_dtos.dart';

part 'password_recovery_api.g.dart';

/// Los cuatro pasos de "Olvidé mi contraseña" (`/api/user/password-recovery`).
///
/// Son publicos y **nunca se reintentan**: repetir un paso gasta un envio,
/// un intento de codigo o de respuestas.
@RestApi()
abstract class PasswordRecoveryApi {
  /// Crea el cliente sobre [dio].
  factory PasswordRecoveryApi(Dio dio, {String? baseUrl}) =
      _PasswordRecoveryApi;

  /// Paso 1: identifica la cuenta por su usuario y abre la sesion de 15
  /// minutos. Consume el captcha. El cuerpo con `username` es un contrato
  /// propuesto: ver [IdentifyRequestDto].
  @POST('/api/user/password-recovery/identify')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<PasswordRecoveryStartedDto> identify(@Body() IdentifyRequestDto body);

  /// Paso 2: envia el codigo. Llamarlo otra vez es el reenvio. Es sincrono
  /// con el proveedor y puede tardar.
  @POST('/api/user/password-recovery/otp')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<PasswordCodeSentDto> sendOtp(@Body() OtpRequestDto body);

  /// Paso 3: valida el ultimo codigo y recibe el permiso de cambio.
  @POST('/api/user/password-recovery/otp/validate')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<PasswordResetTicketDto> validateOtp(
    @Body() PasswordCodeValidateRequestDto body,
  );

  /// Paso 4: fija la clave nueva. Responde `{message}`, que no se usa.
  @POST('/api/user/password-recovery/password')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<void> changePassword(@Body() PasswordChangeRequestDto body);
}
