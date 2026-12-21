// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saime_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StartFaceVerificationRequestDto _$StartFaceVerificationRequestDtoFromJson(
  Map<String, dynamic> json,
) => _StartFaceVerificationRequestDto(
  identificationCode: json['identificationCode'] as String,
  identificationSerial: json['identificationSerial'] as String,
);

Map<String, dynamic> _$StartFaceVerificationRequestDtoToJson(
  _StartFaceVerificationRequestDto instance,
) => <String, dynamic>{
  'identificationCode': instance.identificationCode,
  'identificationSerial': instance.identificationSerial,
};
