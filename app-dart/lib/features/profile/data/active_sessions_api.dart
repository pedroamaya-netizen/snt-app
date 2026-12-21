import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/retry_interceptor.dart';

part 'active_sessions_api.g.dart';

/// Sesiones activas y avisos de dispositivo nuevo (`auth-service`).
///
/// Va con JWT. Los listados devuelven JSON crudo (`dynamic`): la lectura la
/// hace `ApiActiveSessionsRepository`, y con `List` retrofit_generator 10
/// emite codigo que no compila.
@RestApi()
abstract class ActiveSessionsApi {
  /// Crea el cliente sobre [dio].
  factory ActiveSessionsApi(Dio dio, {String? baseUrl}) = _ActiveSessionsApi;

  /// `GET /api/auth/sessions`: un arreglo de sesiones.
  @GET('/api/auth/sessions')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> sessions();

  /// `GET /api/auth/sessions/notices`: un arreglo de avisos.
  @GET('/api/auth/sessions/notices')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> notices();

  /// `DELETE /api/auth/sessions/{sid}`: 204. Sin reintento: repetirlo tras
  /// un timeout daria un 404 de una sesion que si se cerro.
  @DELETE('/api/auth/sessions/{sid}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> close(@Path('sid') String sid);

  /// `POST /api/auth/sessions/{sid}/recognition` con `{recognized}`: 204.
  @POST('/api/auth/sessions/{sid}/recognition')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> recognize(
    @Path('sid') String sid,
    @Body() Map<String, dynamic> body,
  );
}
