// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recovery_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_IdentifyRequestDto _$IdentifyRequestDtoFromJson(Map<String, dynamic> json) =>
    _IdentifyRequestDto(
      username: json['username'] as String,
      captchaToken: json['captchaToken'] as String?,
    );

Map<String, dynamic> _$IdentifyRequestDtoToJson(_IdentifyRequestDto instance) =>
    <String, dynamic>{
      'username': instance.username,
      'captchaToken': ?instance.captchaToken,
    };

_OtpRequestDto _$OtpRequestDtoFromJson(Map<String, dynamic> json) =>
    _OtpRequestDto(
      recoveryToken: json['recoveryToken'] as String,
      channel: json['channel'] as String,
      captchaToken: json['captchaToken'] as String?,
    );

Map<String, dynamic> _$OtpRequestDtoToJson(_OtpRequestDto instance) =>
    <String, dynamic>{
      'recoveryToken': instance.recoveryToken,
      'channel': instance.channel,
      'captchaToken': ?instance.captchaToken,
    };
