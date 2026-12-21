/// Codigo enviado a un contacto por un proceso con identidad, pendiente de
/// validar.
class SentContactCode {
  /// Crea el codigo.
  const SentContactCode({
    required this.verificationId,
    this.expiresAt,
    this.attemptsLeft,
  });

  /// Lo que pide la validacion.
  final String verificationId;

  /// Cuando vence (5 minutos desde el envio), o `null` si no se sabe.
  final DateTime? expiresAt;

  /// Intentos que admite, o `null` si no se sabe.
  final int? attemptsLeft;

  /// El mismo codigo despues de un intento fallido.
  SentContactCode withAttemptsLeft(int? left) => SentContactCode(
    verificationId: verificationId,
    expiresAt: expiresAt,
    attemptsLeft: left,
  );
}
