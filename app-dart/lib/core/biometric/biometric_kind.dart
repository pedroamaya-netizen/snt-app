import 'package:flutter/foundation.dart';

/// Como llama la app a la biometria del telefono en los textos.
///
/// El prototipo decide por plataforma (`Gd()`: Android -> huella, el resto ->
/// rostro). El plugin no dice con certeza que sensor usa el sistema, asi que
/// se sigue la misma regla.
enum BiometricKind {
  /// Huella.
  fingerprint('huella', 'la'),

  /// Rostro.
  face('rostro', 'lo');

  const BiometricKind(this.label, this.pronoun);

  /// Palabra para los textos: «Ingresar con tu huella».
  final String label;

  /// Pronombre que concuerda con [label]: «el SENIAT no la recibe» (huella),
  /// «no lo recibe» (rostro).
  final String pronoun;
}

/// El tipo de biometria que se nombra en [platform].
BiometricKind biometricKindFor(TargetPlatform platform) =>
    platform == TargetPlatform.android
    ? BiometricKind.fingerprint
    : BiometricKind.face;
