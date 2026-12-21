// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SignInRequestDto _$SignInRequestDtoFromJson(Map<String, dynamic> json) =>
    _SignInRequestDto(
      user: json['user'] as String,
      password: json['password'] as String,
      captchaToken: json['captchaToken'] as String?,
      channel: json['channel'] as String? ?? SignInRequestDto.mobileChannel,
      device: json['device'] == null
          ? null
          : SignInDeviceDto.fromJson(json['device'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$SignInRequestDtoToJson(_SignInRequestDto instance) =>
    <String, dynamic>{
      'user': instance.user,
      'password': instance.password,
      'captchaToken': ?instance.captchaToken,
      'channel': instance.channel,
      'device': ?instance.device?.toJson(),
    };

_SignInDeviceDto _$SignInDeviceDtoFromJson(Map<String, dynamic> json) =>
    _SignInDeviceDto(
      name: json['name'] as String,
      os: json['os'] as String,
      appVersion: json['appVersion'] as String?,
    );

Map<String, dynamic> _$SignInDeviceDtoToJson(_SignInDeviceDto instance) =>
    <String, dynamic>{
      'name': instance.name,
      'os': instance.os,
      'appVersion': ?instance.appVersion,
    };

_SignInResponseDto _$SignInResponseDtoFromJson(Map<String, dynamic> json) =>
    _SignInResponseDto(token: json['token'] as String);

Map<String, dynamic> _$SignInResponseDtoToJson(_SignInResponseDto instance) =>
    <String, dynamic>{'token': instance.token};

_SessionActiveResponseDto _$SessionActiveResponseDtoFromJson(
  Map<String, dynamic> json,
) => _SessionActiveResponseDto(active: json['active'] as bool);

Map<String, dynamic> _$SessionActiveResponseDtoToJson(
  _SessionActiveResponseDto instance,
) => <String, dynamic>{'active': instance.active};

_SwitchSessionRequestDto _$SwitchSessionRequestDtoFromJson(
  Map<String, dynamic> json,
) => _SwitchSessionRequestDto(rif: json['rif'] as String);

Map<String, dynamic> _$SwitchSessionRequestDtoToJson(
  _SwitchSessionRequestDto instance,
) => <String, dynamic>{'rif': instance.rif};
