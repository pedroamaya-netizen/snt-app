import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/retry_interceptor.dart';

part 'password_change_api.g.dart';

/// Cuerpo de `PUT /api/user/password`, con los nombres del backend.
class ChangePasswordRequestDto {
  /// Crea el cuerpo.
  const ChangePasswordRequestDto({
    required this.currentPassword,
    required this.newPassword,
    required this.confirmation,
  });

  /// Clave con la que entro.
  final String currentPassword;

  /// Clave nueva.
  final String newPassword;

  /// La clave nueva otra vez. El servidor la compara con [newPassword].
  final String confirmation;

  /// Serializa al JSON del backend.
  Map<String, dynamic> toJson() => {
    'currentPassword': currentPassword,
    'newPassword': newPassword,
    'confirmation': confirmation,
  };
}

/// Clave de la cuenta de la sesion (`auth-service`): cambiarla y cuando se
/// cambio por ultima vez.
///
/// Va con JWT y la cuenta sale del token. El cambio va sin reintento
/// automatico: cada intento con la clave actual cuenta para el bloqueo del
/// servidor, y repetirlo tras un timeout podria gastar intentos o responder
/// "igual a la actual" a un cambio que ya se hizo.
@RestApi()
abstract class PasswordChangeApi {
  /// Crea el cliente sobre [dio].
  factory PasswordChangeApi(Dio dio, {String? baseUrl}) = _PasswordChangeApi;

  /// `PUT /api/user/password`: 204 sin cuerpo.
  @PUT('/api/user/password')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> change(@Body() ChangePasswordRequestDto body);

  /// `GET /api/user/security`: `{passwordChangedAt}` (2026-11-26). Con el
  /// token de una empresa, la fecha de la persona. JSON crudo: lo lee el
  /// repositorio.
  @GET('/api/user/security')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> security();
}
