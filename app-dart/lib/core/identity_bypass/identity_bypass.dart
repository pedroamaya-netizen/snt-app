import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/error_interceptor.dart';

/// Atajo de pruebas que da por verificada la identidad de una inscripcion o
/// una recuperacion abiertas, sin pasar por la prueba de vida de SAIME.
///
/// **Solo existe en el flavor dev.** Quien lo use tiene que ponerlo detras de
/// `AppConfig.identityBypassIncluded`, primero en la condicion, para que el
/// compilador lo elimine de staging y prod.
///
/// La inscripcion de quien ya tiene usuario, "Soy nuevo" y la reactivacion
/// abren una fila de `/api/onboarding/process` ([forceVerified]); "Recuperar
/// mis datos" tiene su propia sesion, de `/api/recovery`
/// ([forceRecoveryVerified]).
///
/// Vive en `core` porque lo usan dos features (onboarding y recovery).
/// **Nunca lanza.**
abstract interface class IdentityBypass {
  /// Lleva a `IDENTITY_VERIFIED` la inscripcion de [nationalId]
  /// (`V-12345678`).
  ///
  /// Devuelve `true` si la forzo en esta llamada y `false` si ya estaba
  /// verificada. Falla si no hay inscripcion abierta (404), si la sesion de 30
  /// minutos vencio o la fila esta en otro estado (409), o si la cedula esta
  /// mal formada (400); el mensaje es el del servidor.
  Future<Result<bool>> forceVerified(String nationalId);

  /// Lleva a `IDENTITY_VERIFIED` la recuperacion de [sessionToken]
  /// (`/api/recovery`), con el correo y el celular del padron sin confirmar.
  ///
  /// Va con el token y no con la cedula porque su sesion solo se encuentra
  /// por el. Falla si la sesion vencio (400), si cambio mientras se forzaba o
  /// ya se esta guardando la clave (409).
  Future<Result<bool>> forceRecoveryVerified(String sessionToken);
}

/// Implementacion contra `auth-service`.
class ApiIdentityBypass implements IdentityBypass {
  /// Crea el atajo sobre [_dio].
  const ApiIdentityBypass(this._dio);

  final Dio _dio;

  @override
  Future<Result<bool>> forceVerified(String nationalId) => _force(
    '/api/test-support/force-identity-verified',
    {'nationalId': nationalId},
  );

  @override
  Future<Result<bool>> forceRecoveryVerified(String sessionToken) => _force(
    '/api/test-support/force-recovery-identity-verified',
    {'sessionToken': sessionToken},
  );

  Future<Result<bool>> _force(String path, Map<String, String> body) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: body,
        // Es publico: estos flujos todavia no tienen sesion.
        options: Options(extra: {AuthInterceptor.skipAuthFlag: true}),
      );
      return Success(response.data?['changed'] == true);
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// Version sin red para `USE_FAKE_AUTH`, donde las inscripciones tambien son
/// falsas y no hay fila que forzar en el servidor.
class FakeIdentityBypass implements IdentityBypass {
  /// Crea el atajo falso.
  const FakeIdentityBypass();

  @override
  Future<Result<bool>> forceVerified(String nationalId) async =>
      const Success(true);

  @override
  Future<Result<bool>> forceRecoveryVerified(String sessionToken) async =>
      const Success(true);
}
