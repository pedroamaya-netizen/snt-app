import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/legal_onboarding_dtos.dart';

part 'legal_onboarding_api.g.dart';

/// Inscripcion y activacion de empresas (`/api/onboarding/legal/**` de
/// `auth-service`).
///
/// Publica y **sin JWT**: la empresa todavia no puede iniciar sesion. Ir con
/// `skipAuth` evita ademas que un 401 del gateway cierre la sesion de la
/// persona que esta activando.
@RestApi()
abstract class LegalOnboardingApi {
  /// Crea el cliente sobre [dio].
  factory LegalOnboardingApi(Dio dio, {String? baseUrl}) = _LegalOnboardingApi;

  /// Valida usuario y clave de la empresa sin emitir JWT. Cuenta para el
  /// tope por usuario: nunca se reintenta.
  @POST('/api/onboarding/legal/identification-company')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<LegalIdentificationDto> identifyCompany(
    @Body() LegalCompanyCredentialsDto body,
  );

  /// Inscribe una empresa que no esta en el padron. Responde 202 y sigue en
  /// segundo plano. Exige firma HMAC. Nunca se reintenta: hay una sola
  /// inscripcion por RIF a la vez.
  @POST('/api/onboarding/legal/unregistered/identification-company')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    HmacInterceptor.signFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<InscriptionStatusDto> submitNewCompany(
    @Body() NewCompanyRequestDto body,
  );

  /// Estado de la inscripcion del [token]. El token va en la ruta.
  @GET('/api/onboarding/legal/unregistered/identification-company/{token}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<InscriptionStatusDto> inscriptionStatus(@Path('token') String token);

  /// Si la empresa del [rif] esta en la base nueva y si ya fue activada.
  /// Publica y de solo lectura. 404 si la empresa no esta.
  @GET('/api/onboarding/legal/company-activation/{rif}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<CompanyActivationStatusDto> companyActivation(
    @Path('rif') String rif,
  );

  /// Por donde sigue la persona de la cedula en el acceso de la empresa del
  /// token. Solo lee, pero gasta una de las 10 consultas del token: nunca se
  /// reintenta solo.
  @POST('/api/onboarding/legal/person-status')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<CompanyPersonStatusDto> personStatus(
    @Body() JoinPersonRequestDto body,
  );

  /// Vincula a una persona con la empresa. Escribe un vinculo que no se
  /// deshace: nunca se reintenta solo.
  @POST('/api/onboarding/legal/join-person')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<JoinPersonResponseDto> joinPerson(@Body() JoinPersonRequestDto body);

  /// Activa la empresa. Repetirla con la empresa activa vuelve a responder
  /// 200, asi que es seguro reintentarla.
  @POST('/api/onboarding/legal/activate-company')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.idempotentFlag: true,
  })
  Future<ActivateCompanyResponseDto> activateCompany(
    @Body() LegalTokenDto body,
  );
}
