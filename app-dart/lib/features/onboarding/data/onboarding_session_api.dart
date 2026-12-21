import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';

part 'onboarding_session_api.g.dart';

/// Sesion de inscripcion de `auth-service` (`/api/onboarding/**`).
///
/// Publica y **sin JWT**: quien se inscribe puede no tener cuenta, y un
/// usuario existente no necesita mandar la suya. Ir con `skipAuth` evita
/// ademas que un 401 de estas rutas dispare el cierre de sesion.
@RestApi()
abstract class OnboardingSessionApi {
  /// Crea el cliente sobre [dio].
  factory OnboardingSessionApi(Dio dio, {String? baseUrl}) =
      _OnboardingSessionApi;

  /// Pregunta si la cedula paso la verificacion facial y si ya tiene RIF.
  /// No abre nada ni lleva captcha. Tiene un tope por serial: nunca se
  /// reintenta.
  @POST('/api/onboarding/identification')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<IdentificationResponseDto> identify(
    @Body() IdentificationRequestDto body,
  );

  /// Pregunta si un contacto sirve. No envia nada.
  @POST('/api/onboarding/contacts/availability')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<ContactAvailabilityDto> availability(@Body() ContactRequestDto body);

  /// Envia un codigo. Nunca se reintenta: cada envio cuenta para el tope.
  @POST('/api/onboarding/contacts/otp')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<OtpChallengeDto> requestCode(@Body() ContactRequestDto body);

  /// Valida un codigo. La red nunca lo repite: cada error gasta uno de sus
  /// tres intentos.
  @POST('/api/onboarding/contacts/otp/validate')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<OtpValidationDto> validateCode(@Body() ValidateOtpRequestDto body);
}
