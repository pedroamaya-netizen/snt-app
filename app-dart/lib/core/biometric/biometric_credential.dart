/// Equipo con biometria registrado en la cuenta (`auth-service`).
///
/// Una cuenta tiene uno solo: registrar otro revoca el anterior.
final class BiometricCredential {
  /// Crea el equipo.
  const BiometricCredential({
    required this.id,
    required this.blocked,
    required this.createdAt,
    this.deviceName,
    this.lastUsedAt,
  });

  /// `credentialId` del backend. Es lo que el telefono guarda.
  final String id;

  /// Nombre que mando la app al registrarlo.
  final String? deviceName;

  /// `true` si el backend lo bloqueo tras cinco firmas invalidas seguidas.
  /// Solo se desbloquea registrandolo de nuevo con la clave.
  final bool blocked;

  /// Cuando se registro.
  final DateTime createdAt;

  /// El ultimo ingreso con este equipo, o `null` si nunca se uso.
  final DateTime? lastUsedAt;
}

/// Reto de un solo uso para entrar con biometria. Vence a los 60 segundos.
final class BiometricChallenge {
  /// Crea el reto.
  const BiometricChallenge({required this.id, required this.nonce});

  /// `challengeId`.
  final String id;

  /// `nonce`: va dentro del mensaje que firma el telefono.
  final String nonce;
}
