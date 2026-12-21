import 'package:freezed_annotation/freezed_annotation.dart';

part 'recovery_dtos.freezed.dart';
part 'recovery_dtos.g.dart';

// Cuerpos que "Olvidé mi contraseña" comparte con `auth-service`.

/// Cuerpo de `POST /api/user/password-recovery/identify`.
///
/// **Contrato propuesto (2026-11-12)**: desde el diseno del 12/11 la persona
/// se identifica con su **usuario**, no con el RIF. Hoy el backend pide
/// `documentType` + `documentNumber` y este cuerpo falla hasta que acepte
/// `username`. Ver el flujo 7 de `docs/backend-pendientes.md`.
@freezed
abstract class IdentifyRequestDto with _$IdentifyRequestDto {
  /// Crea el request.
  const factory IdentifyRequestDto({
    /// Usuario del SENIAT, sin espacios en los extremos y con su caja (el
    /// backend lo compara exacto). El de la empresa en su acceso.
    required String username,

    /// UUID del captcha ya verificado. Se consume. Opcional desde el captcha
    /// por riesgo (2026-11-23): solo viaja cuando el backend lo pidio.
    @JsonKey(includeIfNull: false) String? captchaToken,
  }) = _IdentifyRequestDto;

  /// Deserializa desde JSON.
  factory IdentifyRequestDto.fromJson(Map<String, dynamic> json) =>
      _$IdentifyRequestDtoFromJson(json);
}

/// Cuerpo de `POST /api/user/password-recovery/otp`. **No lleva destino**: lo resuelve
/// el servidor desde el padron.
@freezed
abstract class OtpRequestDto with _$OtpRequestDto {
  /// Crea el request.
  const factory OtpRequestDto({
    /// Token del paso 2.
    required String recoveryToken,

    /// `EMAIL` o `SMS`.
    required String channel,

    /// UUID del captcha ya verificado, solo en un reenvio: desde el
    /// 2026-11-30 cada envio despues del primero correcto de la sesion lo
    /// exige, tambien si cambia de canal. Se consume.
    @JsonKey(includeIfNull: false) String? captchaToken,
  }) = _OtpRequestDto;

  /// Deserializa desde JSON.
  factory OtpRequestDto.fromJson(Map<String, dynamic> json) =>
      _$OtpRequestDtoFromJson(json);
}
