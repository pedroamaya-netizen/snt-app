import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/biometric/biometric_dtos.dart';
import 'package:seniat/core/network/auth_interceptor.dart';

part 'biometric_api.g.dart';

/// Cliente REST del ingreso biometrico de auth-service
/// (`docs/api-docs/auth-service/biometria` en core-backend).
///
/// Ningun POST se marca idempotente: el `RetryInterceptor` no los repite.
@RestApi()
abstract class BiometricApi {
  /// Crea el cliente sobre [dio].
  factory BiometricApi(Dio dio, {String? baseUrl}) = _BiometricApi;

  /// Registra la llave del telefono. Pide el JWT de un `signin` `MOBILE`
  /// propio y la clave actual.
  @POST('/api/auth/biometric/credentials')
  Future<BiometricCredentialDto> register(
    @Body() BiometricRegisterRequestDto body,
  );

  /// Pide un reto. **Publico**: va con `skipAuth`, como el resto del login,
  /// para que un token viejo no viaje ni un 401 dispare el cierre de sesion.
  @POST('/api/auth/biometric/challenge')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<BiometricChallengeDto> challenge(
    @Body() BiometricChallengeRequestDto body,
  );

  /// Entra con el reto firmado. **Publico**, con `skipAuth` por la misma
  /// razon que [challenge]: su 401 es «usa tu clave», no «sesion vencida».
  @POST('/api/auth/biometric/signin')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<BiometricSignInResponseDto> signIn(
    @Body() BiometricSignInRequestDto body,
  );

  /// El equipo de la cuenta del token (cero o uno).
  @GET('/api/auth/biometric/credentials')
  Future<List<BiometricCredentialDto>> credentials();

  /// Desactiva el equipo [credentialId]. 204 sin cuerpo.
  @DELETE('/api/auth/biometric/credentials/{credentialId}')
  Future<void> revoke(@Path('credentialId') String credentialId);

  /// Desactiva [credentialId] con un [authorization] (`Bearer ...`) explicito,
  /// sin pasar por `AuthInterceptor`: es el desvincular desde el login, que
  /// entra con la biometria solo para revocar.
  @DELETE('/api/auth/biometric/credentials/{credentialId}')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<void> revokeWith(
    @Path('credentialId') String credentialId,
    @Header('Authorization') String authorization,
  );
}
