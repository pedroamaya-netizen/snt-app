import 'package:freezed_annotation/freezed_annotation.dart';

part 'captcha_dtos.freezed.dart';
part 'captcha_dtos.g.dart';

/// Cuerpo de `POST /api/captcha`.
@freezed
abstract class VerifyCaptchaRequestDto with _$VerifyCaptchaRequestDto {
  /// Crea el request.
  const factory VerifyCaptchaRequestDto({
    /// UUID devuelto por `GET /api/captcha/token`.
    required String token,

    /// Los 6 caracteres leidos de la imagen.
    ///
    /// **Distingue mayusculas**, y el backend siempre genera el codigo en
    /// mayusculas: quien arme este DTO ya tiene que haberlo normalizado.
    required String code,
  }) = _VerifyCaptchaRequestDto;

  /// Deserializa desde JSON.
  factory VerifyCaptchaRequestDto.fromJson(Map<String, dynamic> json) =>
      _$VerifyCaptchaRequestDtoFromJson(json);
}
