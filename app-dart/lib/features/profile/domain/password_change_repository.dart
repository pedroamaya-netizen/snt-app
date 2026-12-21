import 'package:seniat/core/error/result.dart';

/// La clave de quien inicio sesion: cambiarla con la actual y cuando se
/// cambio por ultima vez.
///
/// Es Dart puro y **nunca lanza**: todo error viaja como `Error<Failure>`,
/// con el mensaje del servidor cuando lo hay (clave actual incorrecta,
/// demasiados intentos, clave igual a la actual o que no cumple las reglas).
///
/// | Metodo | Path |
/// |---|---|
/// | [change] | `PUT /api/user/password` |
/// | [lastChangedAt] | `GET /api/user/security` |
abstract interface class PasswordChangeRepository {
  /// Cambia la clave. El token no se renueva: la sesion sigue abierta.
  Future<Result<void>> change({
    required String currentPassword,
    required String newPassword,
  });

  /// Cuando se cambio la clave por ultima vez, en la hora del telefono, o
  /// `null` si nunca se cambio.
  Future<Result<DateTime?>> lastChangedAt();
}
