import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';

/// Operaciones de autenticacion que necesita la app.
///
/// Es Dart puro: no conoce `dio`, ni DTOs, ni Flutter. La implementacion vive
/// en `data/auth_repository_impl.dart`.
///
/// **Nunca lanza.** Todo camino de error viaja como `Error<Failure>` dentro del
/// [Result]. Ese es el contrato que permite que las excepciones de `dio` mueran
/// en `data`.
///
/// No hay `logout` aca: el cierre lo resuelve `SessionController`, que llama a
/// `POST /api/auth/logout` con `authSessionRevoker` y borra el token local:
/// lo necesita `core`, que no ve este repositorio.
abstract interface class AuthRepository {
  /// Intercambia credenciales por una sesion.
  ///
  /// Devuelve solo los tokens: `POST /api/auth/signin` responde `{token}` y
  /// nada mas. Para saber quien entro hay que llamar a [currentUser]
  /// **despues** de persistir la sesion, que es lo que hace `AuthNotifier`.
  ///
  /// [captchaToken] va solo si el backend lo pidio (captcha por riesgo, ver
  /// `CaptchaGate`), y verificado con `CaptchaRepository.verifyCaptcha`. Esta
  /// llamada lo consume: sirva o no, despues hay que pedir uno nuevo, salvo
  /// tras los `503` de `RiskCaptcha.keepsToken`.
  ///
  /// Devuelve `UnauthorizedFailure` si las credenciales son incorrectas y
  /// `ValidationFailure` si el backend rechaza el formato de los datos o el
  /// captcha, o lo pide (`CAPTCHA_REQUIRED`). Cualquier fallo puede traer
  /// `Failure.captchaRequired`.
  Future<Result<AuthTokens>> login({
    required String username,
    required String password,
    String? captchaToken,
  });

  /// Dice si [username] tiene una sesion abierta en la app, en este u otro
  /// telefono.
  ///
  /// Se consulta **antes** de [login]: un `signin` sobre una sesion viva la
  /// cierra, y la persona tiene que poder decidir si sigue. [username] va
  /// igual que a [login]. Un usuario que no existe responde `false`.
  ///
  /// Un `Error` es «no se sabe» y no «no hay sesion»: quien llama decide.
  /// `AuthNotifier` sigue al login sin aviso, porque la consulta solo sirve
  /// para avisar y `signin` funciona igual sin ella.
  Future<Result<bool>> hasActiveSession(String username);

  /// Devuelve el usuario de la sesion activa.
  ///
  /// Se usa al arrancar para reconstruir el perfil a partir del token
  /// persistido, sin obligar al usuario a volver a loguearse, y justo despues
  /// de un login para saber quien entro.
  Future<Result<User>> currentUser();

  /// Pide un token a nombre de la empresa [rif] (`signin-switch`). El
  /// actual deja de servir en cuanto el servidor responde.
  ///
  /// Acepta el RIF formateado o crudo: se manda sin guiones. **No guarda
  /// nada**: quien llama decide cuando reemplazar la sesion.
  Future<Result<AuthTokens>> switchTo(String rif);

  /// Pide un token del usuario de origen (`signin-back`). Tampoco guarda
  /// nada, y tambien invalida el actual.
  Future<Result<AuthTokens>> back();

  /// Devuelve el usuario que corresponde a [tokens], que todavia no estan
  /// guardados.
  ///
  /// Es lo que permite confirmar la identidad nueva antes de reemplazar la
  /// sesion: si falla, la sesion vieja sigue intacta.
  Future<Result<User>> userFor(AuthTokens tokens);
}
