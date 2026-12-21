import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/password_reset_ticket.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';

part 'password_recovery_dtos.freezed.dart';
part 'password_recovery_dtos.g.dart';

// Contratos de `auth-service/recuperacion-de-clave`, tal como estan en
// `origin/develop` de core-backend (edf80b6, 2026-10-28: sin el paso de
// preguntas). El identify y el envio del codigo usan los mismos cuerpos que
// la recuperacion de datos: `IdentifyRequestDto` y `OtpRequestDto`.

/// Respuesta 200 de `POST /api/user/password-recovery/identify`.
///
/// La misma forma para una cuenta real y para una sesion senuelo (backend,
/// 2026-12-04). `fullName` sigue en el JSON pero siempre llega `null`, y la
/// app no lo lee: mostrar al titular confirmaria que la cuenta existe.
@freezed
abstract class PasswordRecoveryStartedDto with _$PasswordRecoveryStartedDto {
  /// Crea la respuesta.
  const factory PasswordRecoveryStartedDto({
    /// Token de la sesion, 15 minutos.
    required String recoveryToken,

    /// Correo enmascarado, o `null` si el padron no tiene.
    String? maskedEmail,

    /// Celular enmascarado, o `null` si el padron no tiene.
    String? maskedPhone,

    /// Vencimiento de la sesion en ISO 8601. La app no lo muestra.
    String? expiresAt,
  }) = _PasswordRecoveryStartedDto;

  /// Deserializa desde JSON.
  factory PasswordRecoveryStartedDto.fromJson(Map<String, dynamic> json) =>
      _$PasswordRecoveryStartedDtoFromJson(json);
}

/// Mapeo de [PasswordRecoveryStartedDto] al dominio.
extension PasswordRecoveryStartedDtoMapper on PasswordRecoveryStartedDto {
  /// Convierte a la entity.
  PasswordRecoveryStart toEntity() => PasswordRecoveryStart(
    token: recoveryToken,
    maskedEmail: maskedEmail,
    maskedPhone: maskedPhone,
  );
}

/// Respuesta 200 de `POST /api/user/password-recovery/otp`.
@freezed
abstract class PasswordCodeSentDto with _$PasswordCodeSentDto {
  /// Crea la respuesta.
  const factory PasswordCodeSentDto({
    /// `EMAIL` o `SMS`.
    required String channel,

    /// Destino del padron, enmascarado.
    required String maskedDestination,

    /// Vencimiento del codigo en ISO 8601.
    String? expiresAt,

    /// Intentos de validar que le quedan a la sesion. La app no lo muestra:
    /// el servidor lo dice en el error.
    int? attemptsLeft,

    /// Reenvios que quedan.
    int? resendsLeft,

    /// Desde cuando se puede pedir otro, en ISO 8601.
    String? resendAvailableAt,
  }) = _PasswordCodeSentDto;

  /// Deserializa desde JSON.
  factory PasswordCodeSentDto.fromJson(Map<String, dynamic> json) =>
      _$PasswordCodeSentDtoFromJson(json);
}

/// Mapeo de [PasswordCodeSentDto] al dominio.
extension PasswordCodeSentDtoMapper on PasswordCodeSentDto {
  /// Convierte a la entity. Un canal desconocido se trata como SMS y una
  /// fecha ilegible como desconocida.
  CodeDelivery toEntity() => CodeDelivery(
    channel: channel.toUpperCase() == RecoveryChannel.email.code
        ? RecoveryChannel.email
        : RecoveryChannel.sms,
    destination: maskedDestination,
    expiresAt: _dateOf(expiresAt),
    resendsLeft: resendsLeft,
    resendAvailableAt: _dateOf(resendAvailableAt),
  );
}

/// Cuerpo de `POST /api/user/password-recovery/otp/validate`.
@freezed
abstract class PasswordCodeValidateRequestDto
    with _$PasswordCodeValidateRequestDto {
  /// Crea el request.
  const factory PasswordCodeValidateRequestDto({
    /// Token del paso 1.
    required String recoveryToken,

    /// El canal del **ultimo** envio. Otro canal da "no se envio por ese
    /// canal" sin gastar intento.
    required String channel,

    /// Seis digitos.
    required String code,
  }) = _PasswordCodeValidateRequestDto;

  /// Deserializa desde JSON.
  factory PasswordCodeValidateRequestDto.fromJson(Map<String, dynamic> json) =>
      _$PasswordCodeValidateRequestDtoFromJson(json);
}

/// Respuesta 200 de `otp/validate`: el permiso para cambiar la clave.
@freezed
abstract class PasswordResetTicketDto with _$PasswordResetTicketDto {
  /// Crea la respuesta.
  const factory PasswordResetTicketDto({
    /// Permiso de 5 minutos para el paso 4.
    required String passwordResetToken,

    /// Usuario cuya clave se va a fijar.
    String? username,

    /// Vencimiento del permiso en ISO 8601.
    String? expiresAt,
  }) = _PasswordResetTicketDto;

  /// Deserializa desde JSON.
  factory PasswordResetTicketDto.fromJson(Map<String, dynamic> json) =>
      _$PasswordResetTicketDtoFromJson(json);
}

/// Mapeo de [PasswordResetTicketDto] al dominio.
extension PasswordResetTicketDtoMapper on PasswordResetTicketDto {
  /// Convierte a la entity.
  PasswordResetTicket toEntity() => PasswordResetTicket(
    token: passwordResetToken,
    username: username,
    expiresAt: _dateOf(expiresAt),
  );
}

/// Cuerpo de `POST /api/user/password-recovery/password`.
@freezed
abstract class PasswordChangeRequestDto with _$PasswordChangeRequestDto {
  /// Crea el request.
  const factory PasswordChangeRequestDto({
    /// Permiso del paso 3.
    required String passwordResetToken,

    /// Clave nueva, con las reglas fuertes.
    required String password,

    /// Igual a `password`: la pantalla ya exige que coincidan.
    required String passwordConfirmation,
  }) = _PasswordChangeRequestDto;

  /// Deserializa desde JSON.
  factory PasswordChangeRequestDto.fromJson(Map<String, dynamic> json) =>
      _$PasswordChangeRequestDtoFromJson(json);
}

DateTime? _dateOf(String? value) =>
    value == null ? null : DateTime.tryParse(value);
