import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_revoker.dart';
import 'package:seniat/features/auth/data/auth_api.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/data/auth_repository_impl.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';

part 'auth_providers.g.dart';

/// Cliente REST de auth sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
AuthApi authApi(Ref ref) => AuthApi(ref.watch(dioProvider));

/// Datasource en memoria, compartido por todo el que lo necesite.
///
/// Tiene que ser **una sola instancia**: guarda el usuario del login en
/// memoria, y dos instancias distintas verian sesiones distintas.
@Riverpod(keepAlive: true)
FakeAuthRemoteDataSource fakeAuthRemoteDataSource(Ref ref) =>
    FakeAuthRemoteDataSource();

/// Datasource activo, real o falso segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
/// el fake no puede colarse fuera de `dev`.
@Riverpod(keepAlive: true)
AuthRemoteDataSource authRemoteDataSource(Ref ref) {
  if (AppConfig.useFakeAuth) {
    return ref.watch(fakeAuthRemoteDataSourceProvider);
  }

  return ApiAuthRemoteDataSource(
    ref.watch(authApiProvider),
    device: ref.watch(deviceIdentityServiceProvider),
  );
}

/// Repositorio de autenticacion.
@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) =>
    AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider));

/// Implementacion de [SessionRevoker] para inyectar en el core.
///
/// `bootstrap()` sobreescribe `sessionRevokerProvider` con este: `core` no
/// puede importar la feature de auth, que es donde vive el endpoint.
///
/// Cierra la sesion con `POST /api/auth/logout`, por un cliente sin
/// `AuthInterceptor`. Con `USE_FAKE_AUTH` no hay sesion en el servidor: se da
/// por cerrada, para que la huella se comporte como contra el backend real.
@Riverpod(keepAlive: true)
SessionRevoker authSessionRevoker(Ref ref) {
  if (AppConfig.useFakeAuth) return (_) async => true;
  final api = AuthApi(buildBareDio());
  return (String token) async {
    try {
      await api.logout('Bearer $token');
      return true;
    } on DioException catch (error) {
      // Un 401 es "ese token ya no abre ninguna sesion": cerrada antes,
      // vencida, o reemplazada por otra. Para quien cierra es lo mismo que
      // un 204.
      return failureFrom(error) is UnauthorizedFailure;
    }
  };
}

/// Si el aviso de biometria ya no debe lanzarse solo en este proceso.
///
/// El aviso sale una vez por arranque en frio, al montar el login que sigue
/// al splash. Despues de «Cerrar sesion», de una sesion vencida o de un
/// rechazo solo queda el enlace: quien cierra sesion puede querer entrar con
/// otra cuenta.
///
/// `AuthNotifier.build` lo lee al arrancar: si la app abrio con la sesion
/// restaurada, nace en `true`, porque el primer login del proceso sera el de
/// «Cerrar sesion».
@Riverpod(keepAlive: true)
class BiometricAutoPrompt extends _$BiometricAutoPrompt {
  /// `true` si hay sesion abierta al crearse; si no, hasta que el login lo
  /// lance.
  @override
  bool build() =>
      ref.read(sessionControllerProvider).status == SessionStatus.authenticated;

  /// Lo marca como lanzado.
  void markUsed() => state = true;
}
