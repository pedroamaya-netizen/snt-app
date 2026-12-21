import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_recovery_dtos.freezed.dart';
part 'account_recovery_dtos.g.dart';

/// Cuerpo de `POST /api/onboarding/identification`.
@freezed
abstract class PersonLookupRequestDto with _$PersonLookupRequestDto {
  /// Crea el request.
  const factory PersonLookupRequestDto({
    /// `CI`: cedula con su letra.
    required String identificationCode,

    /// Letra, guion y documento: `V-12345678`.
    required String identificationSerial,
  }) = _PersonLookupRequestDto;

  /// Deserializa desde JSON.
  factory PersonLookupRequestDto.fromJson(Map<String, dynamic> json) =>
      _$PersonLookupRequestDtoFromJson(json);
}

/// Bloque `taxpayer` de la identificacion.
@freezed
abstract class LookedUpTaxpayerDto with _$LookedUpTaxpayerDto {
  /// Crea el DTO.
  const factory LookedUpTaxpayerDto({
    String? givenName,
    String? surname,
    String? rif,
  }) = _LookedUpTaxpayerDto;

  /// Deserializa desde JSON.
  factory LookedUpTaxpayerDto.fromJson(Map<String, dynamic> json) =>
      _$LookedUpTaxpayerDtoFromJson(json);
}

/// Respuesta 200 de la identificacion.
@freezed
abstract class PersonLookupDto with _$PersonLookupDto {
  /// Crea el DTO.
  const factory PersonLookupDto({
    /// Tiene fila en el padron.
    @Default(false) bool registered,

    /// La cedula paso por SAIME.
    @Default(false) bool verified,

    /// Solo viene con [registered] y [verified].
    LookedUpTaxpayerDto? taxpayer,
  }) = _PersonLookupDto;

  /// Deserializa desde JSON.
  factory PersonLookupDto.fromJson(Map<String, dynamic> json) =>
      _$PersonLookupDtoFromJson(json);
}
