/// La clave que la persona acaba de escribir en un flujo de alta, retenida
/// **solo en memoria** hasta el paso de biometria (D1 del diseno).
///
/// Existe para no pedirle la clave dos veces seguidas: en «Soy nuevo», en la
/// recuperacion y en el login del flujo `/activate`. Nunca va al disco ni al
/// Keychain y se entrega una sola vez ([take]). Pasado [defaultLifetime] ya no
/// se entrega: vence sola, aunque nadie la descarte.
///
/// El vencimiento se comprueba al pedirla y no con un `Timer`: un temporizador
/// de diez minutos quedaria vivo en cada flujo que termine antes del paso de
/// biometria.
class PendingBiometricPassword {
  /// Crea el holder. `now` se inyecta en los tests.
  PendingBiometricPassword({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Cuanto vive la clave retenida como maximo.
  static const defaultLifetime = Duration(minutes: 10);

  final DateTime Function() _now;
  String? _password;
  DateTime? _expiresAt;

  /// Retiene [password] en lugar de la anterior y reinicia el plazo.
  void hold(String password) {
    _password = password;
    _expiresAt = _now().add(defaultLifetime);
  }

  /// Devuelve la clave retenida y la descarta. `null` si no hay o vencio.
  String? take() {
    final password = _password;
    final expiresAt = _expiresAt;
    clear();
    if (expiresAt == null || _now().isAfter(expiresAt)) return null;
    return password;
  }

  /// Descarta la clave retenida.
  void clear() {
    _password = null;
    _expiresAt = null;
  }
}
