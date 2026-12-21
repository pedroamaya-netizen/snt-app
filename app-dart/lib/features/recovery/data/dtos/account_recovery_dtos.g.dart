// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_recovery_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PersonLookupRequestDto _$PersonLookupRequestDtoFromJson(
  Map<String, dynamic> json,
) => _PersonLookupRequestDto(
  identificationCode: json['identificationCode'] as String,
  identificationSerial: json['identificationSerial'] as String,
);

Map<String, dynamic> _$PersonLookupRequestDtoToJson(
  _PersonLookupRequestDto instance,
) => <String, dynamic>{
  'identificationCode': instance.identificationCode,
  'identificationSerial': instance.identificationSerial,
};

_LookedUpTaxpayerDto _$LookedUpTaxpayerDtoFromJson(Map<String, dynamic> json) =>
    _LookedUpTaxpayerDto(
      givenName: json['givenName'] as String?,
      surname: json['surname'] as String?,
      rif: json['rif'] as String?,
    );

Map<String, dynamic> _$LookedUpTaxpayerDtoToJson(
  _LookedUpTaxpayerDto instance,
) => <String, dynamic>{
  'givenName': instance.givenName,
  'surname': instance.surname,
  'rif': instance.rif,
};

_PersonLookupDto _$PersonLookupDtoFromJson(Map<String, dynamic> json) =>
    _PersonLookupDto(
      registered: json['registered'] as bool? ?? false,
      verified: json['verified'] as bool? ?? false,
      taxpayer: json['taxpayer'] == null
          ? null
          : LookedUpTaxpayerDto.fromJson(
              json['taxpayer'] as Map<String, dynamic>,
            ),
    );

Map<String, dynamic> _$PersonLookupDtoToJson(_PersonLookupDto instance) =>
    <String, dynamic>{
      'registered': instance.registered,
      'verified': instance.verified,
      'taxpayer': instance.taxpayer,
    };
