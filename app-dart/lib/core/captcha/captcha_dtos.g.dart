// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'captcha_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VerifyCaptchaRequestDto _$VerifyCaptchaRequestDtoFromJson(
  Map<String, dynamic> json,
) => _VerifyCaptchaRequestDto(
  token: json['token'] as String,
  code: json['code'] as String,
);

Map<String, dynamic> _$VerifyCaptchaRequestDtoToJson(
  _VerifyCaptchaRequestDto instance,
) => <String, dynamic>{'token': instance.token, 'code': instance.code};
