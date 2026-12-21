/// Avisos que devuelven los pasos que abren o cierran un proceso de
/// inscripcion (la cedula, la identidad, la clave), para que la pantalla los
/// muestre donde corresponde.
library;

/// Lo que la pantalla muestra despues de un intento fallido.
sealed class IdentityCheckFeedback {
  const IdentityCheckFeedback(this.message);

  /// Texto a mostrar.
  final String message;
}

/// El codigo no coincide con la imagen: va bajo el campo del captcha.
final class CaptchaFeedback extends IdentityCheckFeedback {
  /// Crea el aviso.
  const CaptchaFeedback(super.message);
}

/// Cualquier otro fallo: va en el banner.
final class BannerFeedback extends IdentityCheckFeedback {
  /// Crea el aviso.
  const BannerFeedback(super.message);
}

/// La cedula ya esta inscrita en el RIF: va en el banner, y la pantalla que
/// lo sepa ofrecer agrega el camino al login.
///
/// Extiende [BannerFeedback] para que una pantalla que no lo conoce igual
/// muestre el mensaje.
final class AlreadyRegisteredFeedback extends BannerFeedback {
  /// Crea el aviso.
  const AlreadyRegisteredFeedback(super.message);
}

/// El usuario elegido ya existe: va bajo el campo del usuario, con las
/// [suggestions] del servidor.
final class UsernameTakenFeedback extends IdentityCheckFeedback {
  /// Crea el aviso.
  const UsernameTakenFeedback({this.suggestions = const []})
    : super('Ese usuario ya existe. Prueba con otro.');

  /// Usuarios libres que propone el servidor.
  final List<String> suggestions;
}

/// El cierre dijo que el usuario elegido no cumple las reglas: va bajo el
/// campo del usuario.
final class UsernameInvalidFeedback extends IdentityCheckFeedback {
  /// Crea el aviso.
  const UsernameInvalidFeedback()
    : super('Usa de 6 a 20 letras o números, sin espacios y sin tu cédula.');
}
