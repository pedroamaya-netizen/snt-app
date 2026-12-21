import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

part 'onboarding_session_dtos.freezed.dart';
part 'onboarding_session_dtos.g.dart';

/// Cuerpo de `POST /api/onboarding/identification`.
///
/// Sin `captchaToken`: el backend lo saca de este endpoint, y el captcha de
/// la pantalla se reserva para abrir la sesion.
@freezed
abstract class IdentificationRequestDto with _$IdentificationRequestDto {
  /// Crea el request.
  const factory IdentificationRequestDto({
    /// `CI` para cedula (`V`/`E`), `P` para pasaporte.
    required String identificationCode,

    /// Letra + guion + documento: `V-17855550`, **no** la cedula pelada.
    required String identificationSerial,
  }) = _IdentificationRequestDto;

  /// Deserializa desde JSON.
  factory IdentificationRequestDto.fromJson(Map<String, dynamic> json) =>
      _$IdentificationRequestDtoFromJson(json);
}

/// Bloque `taxpayer` de la identificacion: el expediente en el padron.
@freezed
abstract class IdentifiedTaxpayerDto with _$IdentifiedTaxpayerDto {
  /// Crea el DTO.
  const factory IdentifiedTaxpayerDto({
    String? givenName,
    String? surname,
    String? rif,
  }) = _IdentifiedTaxpayerDto;

  /// Deserializa desde JSON.
  factory IdentifiedTaxpayerDto.fromJson(Map<String, dynamic> json) =>
      _$IdentifiedTaxpayerDtoFromJson(json);
}

/// Respuesta 200 de `POST /api/onboarding/identification`.
@freezed
abstract class IdentificationResponseDto with _$IdentificationResponseDto {
  /// Crea el DTO.
  const factory IdentificationResponseDto({
    /// Si la cedula existe como contribuyente en el padron.
    @Default(false) bool registered,

    /// Si paso la verificacion facial del onboarding.
    @Default(false) bool verified,

    /// Nombre y RIF. Solo viaja con `registered` y `verified` en `true`:
    /// nulo **no** significa que no este en el padron.
    IdentifiedTaxpayerDto? taxpayer,
  }) = _IdentificationResponseDto;

  /// Deserializa desde JSON.
  factory IdentificationResponseDto.fromJson(Map<String, dynamic> json) =>
      _$IdentificationResponseDtoFromJson(json);
}

/// Estado de un contacto en la respuesta de la sesion.
@freezed
abstract class ContactStatusDto with _$ContactStatusDto {
  /// Crea el DTO.
  const factory ContactStatusDto({
    /// "Se le mando un codigo", no "esta confirmado".
    @Default(false) bool confirmed,

    /// Contacto enmascarado, o `null` si todavia no hay.
    String? masked,

    /// Contacto completo, o `null` si todavia no hay.
    String? value,
  }) = _ContactStatusDto;

  /// Deserializa desde JSON.
  factory ContactStatusDto.fromJson(Map<String, dynamic> json) =>
      _$ContactStatusDtoFromJson(json);
}

/// Respuesta de `GET /api/onboarding/session` y la sesion que devuelve el
/// onboarding juridico.
@freezed
abstract class OnboardingSessionDto with _$OnboardingSessionDto {
  /// Crea el DTO.
  const factory OnboardingSessionDto({
    /// Token de la sesion. `null` en el `GET`: quien pregunta ya lo tiene.
    String? sessionToken,

    /// ISO-8601 en UTC.
    String? expiresAt,

    /// Estado del correo.
    ContactStatusDto? email,

    /// Estado del telefono.
    ContactStatusDto? phone,

    /// `CONFIRM_EMAIL`, `CONFIRM_PHONE` o `READY_TO_REGISTER`.
    String? nextStep,
  }) = _OnboardingSessionDto;

  /// Deserializa desde JSON.
  factory OnboardingSessionDto.fromJson(Map<String, dynamic> json) =>
      _$OnboardingSessionDtoFromJson(json);
}

/// Cuerpo de `availability` y de pedir el codigo: son iguales.
@freezed
abstract class ContactRequestDto with _$ContactRequestDto {
  /// Crea el request.
  const factory ContactRequestDto({
    /// Token de la sesion de inscripcion.
    required String sessionToken,

    /// `EMAIL` o `SMS`.
    required String channel,

    /// Correo o celular propuesto.
    required String destination,
  }) = _ContactRequestDto;

  /// Deserializa desde JSON.
  factory ContactRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ContactRequestDtoFromJson(json);
}

/// Respuesta de `POST /api/onboarding/contacts/availability`. Llega con 200
/// aunque el contacto no sirva.
@freezed
abstract class ContactAvailabilityDto with _$ContactAvailabilityDto {
  /// Crea el DTO.
  const factory ContactAvailabilityDto({
    /// Si el contacto sirve.
    required bool available,

    /// `INVALID_FORMAT`, `DISPOSABLE_DOMAIN`, `ALREADY_LINKED` o `null`.
    String? reason,
  }) = _ContactAvailabilityDto;

  /// Deserializa desde JSON.
  factory ContactAvailabilityDto.fromJson(Map<String, dynamic> json) =>
      _$ContactAvailabilityDtoFromJson(json);
}

/// El servidor documenta `verificationId` como texto, pero en otro flujo
/// llega como numero. Se acepta cualquiera y se guarda como texto opaco.
String _opaqueId(Object? value) => '$value';

/// Respuesta de `POST /api/onboarding/contacts/otp`.
@freezed
abstract class OtpChallengeDto with _$OtpChallengeDto {
  /// Crea el DTO.
  const factory OtpChallengeDto({
    /// Identificador que consume la validacion.
    @JsonKey(fromJson: _opaqueId) required String verificationId,

    /// `EMAIL` o `SMS`.
    String? channel,

    /// Destino enmascarado.
    String? maskedDestination,

    /// ISO-8601 en UTC.
    String? expiresAt,

    /// Intentos del codigo: 3 desde el 2026-11-23, antes 1.
    int? attemptsLeft,
  }) = _OtpChallengeDto;

  /// Deserializa desde JSON.
  factory OtpChallengeDto.fromJson(Map<String, dynamic> json) =>
      _$OtpChallengeDtoFromJson(json);
}

/// Cuerpo de `POST /api/onboarding/contacts/otp/validate`.
@freezed
abstract class ValidateOtpRequestDto with _$ValidateOtpRequestDto {
  /// Crea el request.
  const factory ValidateOtpRequestDto({
    /// Token de la sesion de inscripcion.
    required String sessionToken,

    /// El que devolvio pedir el codigo.
    required String verificationId,

    /// Seis digitos (`^\d{6}$`).
    required String code,
  }) = _ValidateOtpRequestDto;

  /// Deserializa desde JSON.
  factory ValidateOtpRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ValidateOtpRequestDtoFromJson(json);
}

/// Respuesta de validar el codigo.
@freezed
abstract class OtpValidationDto with _$OtpValidationDto {
  /// Crea el DTO.
  const factory OtpValidationDto({
    /// Siempre `true` en un 200.
    @Default(false) bool confirmed,

    /// Paso que falta despues de validar.
    String? nextStep,
  }) = _OtpValidationDto;

  /// Deserializa desde JSON.
  factory OtpValidationDto.fromJson(Map<String, dynamic> json) =>
      _$OtpValidationDtoFromJson(json);
}

/// Traduce el `nextStep` del servidor. Un valor desconocido no revienta.
OnboardingNextStep nextStepFrom(String? raw) => switch (raw) {
  'CONFIRM_EMAIL' => OnboardingNextStep.confirmEmail,
  'CONFIRM_PHONE' => OnboardingNextStep.confirmPhone,
  'READY_TO_REGISTER' => OnboardingNextStep.readyToRegister,
  _ => OnboardingNextStep.unknown,
};

/// Nombre del canal en el contrato.
String channelName(VerificationChannel channel) => switch (channel) {
  VerificationChannel.email => 'EMAIL',
  VerificationChannel.sms => 'SMS',
};

DateTime? _instant(String? raw) => raw == null ? null : DateTime.tryParse(raw);

/// Mapeo a la entity.
extension IdentificationResponseDtoMapper on IdentificationResponseDto {
  /// Consulta de dominio. Lo que dice si esta en el padron es `registered`,
  /// no que venga `taxpayer`. Un `taxpayer` presente tambien cuenta como
  /// inscrito, por si el servidor lo mandara sin la bandera.
  IdentityLookup toEntity() {
    final dto = taxpayer;
    return IdentityLookup(
      registered: registered || dto != null,
      verified: verified,
      taxpayer: dto == null
          ? null
          : IdentifiedTaxpayer(
              givenName: dto.givenName ?? '',
              surname: dto.surname ?? '',
              rif: dto.rif ?? '',
            ),
    );
  }
}

/// Mapeo a la entity.
extension OnboardingSessionDtoMapper on OnboardingSessionDto {
  /// Sesion de dominio. Lanza [FormatException] si falta el token: el
  /// repositorio lo convierte en un fallo de contrato.
  OnboardingSession toEntity() {
    final token = sessionToken;
    if (token == null || token.isEmpty) {
      throw const FormatException('La sesion llego sin sessionToken');
    }
    return OnboardingSession(
      token: token,
      expiresAt: _instant(expiresAt),
      email: _contact(email),
      phone: _contact(phone),
      nextStep: nextStepFrom(nextStep),
    );
  }

  static SessionContact _contact(ContactStatusDto? dto) => SessionContact(
    confirmed: dto?.confirmed ?? false,
    masked: dto?.masked,
    value: dto?.value,
  );
}

/// Mapeo a la entity.
extension OtpChallengeDtoMapper on OtpChallengeDto {
  /// Desafio de dominio. [requested] es el canal pedido: manda sobre el que
  /// informe la respuesta. [destination] se usa si no llega enmascarado.
  OtpChallenge toEntity(VerificationChannel requested, String destination) =>
      OtpChallenge(
        verificationId: verificationId,
        channel: requested,
        maskedDestination: maskedDestination ?? destination,
        expiresAt: _instant(expiresAt),
        attemptsLeft: attemptsLeft,
      );
}

/// Mapeo a la entity.
extension ContactAvailabilityDtoMapper on ContactAvailabilityDto {
  /// Disponibilidad de dominio.
  ContactAvailability toEntity() => available
      ? const ContactAvailability.available()
      : ContactAvailability.unavailable(switch (reason) {
          'INVALID_FORMAT' => ContactUnavailableReason.invalidFormat,
          'DISPOSABLE_DOMAIN' => ContactUnavailableReason.disposableDomain,
          'ALREADY_LINKED' => ContactUnavailableReason.alreadyLinked,
          _ => ContactUnavailableReason.unknown,
        });
}
