import 'package:flutter/foundation.dart';

/// `POST /api/auth/biometric/credentials`.
@immutable
class BiometricRegisterRequestDto {
  /// Crea el cuerpo.
  const BiometricRegisterRequestDto({
    required this.publicKey,
    required this.deviceName,
    required this.password,
  });

  /// Llave publica EC P-256, SubjectPublicKeyInfo DER en base64.
  final String publicKey;

  /// Nombre del equipo (hasta 100 caracteres).
  final String deviceName;

  /// Clave actual de la cuenta.
  final String password;

  /// JSON del cuerpo.
  Map<String, dynamic> toJson() => {
    'publicKey': publicKey,
    'deviceName': deviceName,
    'password': password,
  };
}

/// Un equipo, tal como lo devuelven el registro y la lista.
@immutable
class BiometricCredentialDto {
  /// Crea el DTO.
  const BiometricCredentialDto({
    required this.credentialId,
    required this.status,
    required this.createdAt,
    this.deviceName,
    this.lastUsedAt,
  });

  /// Lee el DTO desde JSON.
  factory BiometricCredentialDto.fromJson(Map<String, dynamic> json) =>
      BiometricCredentialDto(
        credentialId: json['credentialId'] as String,
        deviceName: json['deviceName'] as String?,
        status: json['status'] as String,
        createdAt: json['createdAt'] as String,
        lastUsedAt: json['lastUsedAt'] as String?,
      );

  /// `credentialId`.
  final String credentialId;

  /// `deviceName`.
  final String? deviceName;

  /// `ACTIVE` o `BLOCKED`.
  final String status;

  /// ISO 8601 en UTC.
  final String createdAt;

  /// ISO 8601 en UTC, o `null`.
  final String? lastUsedAt;

  /// Valor de [status] de un equipo bloqueado.
  static const blockedStatus = 'BLOCKED';
}

/// `POST /api/auth/biometric/challenge`.
@immutable
class BiometricChallengeRequestDto {
  /// Crea el cuerpo.
  const BiometricChallengeRequestDto({required this.credentialId});

  /// `credentialId` del equipo.
  final String credentialId;

  /// JSON del cuerpo.
  Map<String, dynamic> toJson() => {'credentialId': credentialId};
}

/// Respuesta de `POST /api/auth/biometric/challenge`.
@immutable
class BiometricChallengeDto {
  /// Crea el DTO.
  const BiometricChallengeDto({
    required this.challengeId,
    required this.nonce,
    required this.expiresAt,
  });

  /// Lee el DTO desde JSON.
  factory BiometricChallengeDto.fromJson(Map<String, dynamic> json) =>
      BiometricChallengeDto(
        challengeId: json['challengeId'] as String,
        nonce: json['nonce'] as String,
        expiresAt: json['expiresAt'] as String,
      );

  /// `challengeId`.
  final String challengeId;

  /// `nonce`.
  final String nonce;

  /// ISO 8601: el reto vence a los 60 segundos.
  final String expiresAt;
}

/// `POST /api/auth/biometric/signin`.
@immutable
class BiometricSignInRequestDto {
  /// Crea el cuerpo.
  const BiometricSignInRequestDto({
    required this.credentialId,
    required this.challengeId,
    required this.signature,
  });

  /// `credentialId`.
  final String credentialId;

  /// `challengeId`.
  final String challengeId;

  /// Firma DER en base64 del mensaje del reto.
  final String signature;

  /// JSON del cuerpo.
  Map<String, dynamic> toJson() => {
    'credentialId': credentialId,
    'challengeId': challengeId,
    'signature': signature,
  };
}

/// Respuesta de `POST /api/auth/biometric/signin`.
@immutable
class BiometricSignInResponseDto {
  /// Crea el DTO.
  const BiometricSignInResponseDto({required this.token});

  /// Lee el DTO desde JSON.
  factory BiometricSignInResponseDto.fromJson(Map<String, dynamic> json) =>
      BiometricSignInResponseDto(token: json['token'] as String);

  /// JWT de una sesion `MOBILE` nueva.
  final String token;
}
