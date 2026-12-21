/// Los `code` de auth-service que cambian lo que hace la app.
///
/// El resto de los errores se muestran con su `message`.
abstract final class BiometricErrors {
  /// 401 de `biometric/signin`: reto vencido o usado, credencial desconocida,
  /// bloqueada o revocada, o firma invalida. El telefono ya no puede entrar
  /// con esa llave.
  static const signinDenied = 'BIOMETRIC_SIGNIN_DENIED';

  /// 400 del registro: la clave no es la de la cuenta.
  static const wrongPassword = 'USER_INCORRECT_PASSWORD';

  /// 403: la sesion es un `signin-switch` (se opera como empresa).
  static const switchedSession = 'BIOMETRIC_SWITCHED_SESSION';

  /// 404 de la desactivacion: el equipo ya no existe o es ajeno.
  static const credentialNotFound = 'BIOMETRIC_CREDENTIAL_NOT_FOUND';
}
