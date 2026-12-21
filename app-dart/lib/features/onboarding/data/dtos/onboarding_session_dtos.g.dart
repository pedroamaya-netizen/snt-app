// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_session_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_IdentificationRequestDto _$IdentificationRequestDtoFromJson(
  Map<String, dynamic> json,
) => _IdentificationRequestDto(
  identificationCode: json['identificationCode'] as String,
  identificationSerial: json['identificationSerial'] as String,
);

Map<String, dynamic> _$IdentificationRequestDtoToJson(
  _IdentificationRequestDto instance,
) => <String, dynamic>{
  'identificationCode': instance.identificationCode,
  'identificationSerial': instance.identificationSerial,
};

_IdentifiedTaxpayerDto _$IdentifiedTaxpayerDtoFromJson(
  Map<String, dynamic> json,
) => _IdentifiedTaxpayerDto(
  givenName: json['givenName'] as String?,
  surname: json['surname'] as String?,
  rif: json['rif'] as String?,
);

Map<String, dynamic> _$IdentifiedTaxpayerDtoToJson(
  _IdentifiedTaxpayerDto instance,
) => <String, dynamic>{
  'givenName': instance.givenName,
  'surname': instance.surname,
  'rif': instance.rif,
};

_IdentificationResponseDto _$IdentificationResponseDtoFromJson(
  Map<String, dynamic> json,
) => _IdentificationResponseDto(
  registered: json['registered'] as bool? ?? false,
  verified: json['verified'] as bool? ?? false,
  taxpayer: json['taxpayer'] == null
      ? null
      : IdentifiedTaxpayerDto.fromJson(
          json['taxpayer'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$IdentificationResponseDtoToJson(
  _IdentificationResponseDto instance,
) => <String, dynamic>{
  'registered': instance.registered,
  'verified': instance.verified,
  'taxpayer': instance.taxpayer,
};

_ContactStatusDto _$ContactStatusDtoFromJson(Map<String, dynamic> json) =>
    _ContactStatusDto(
      confirmed: json['confirmed'] as bool? ?? false,
      masked: json['masked'] as String?,
      value: json['value'] as String?,
    );

Map<String, dynamic> _$ContactStatusDtoToJson(_ContactStatusDto instance) =>
    <String, dynamic>{
      'confirmed': instance.confirmed,
      'masked': instance.masked,
      'value': instance.value,
    };

_OnboardingSessionDto _$OnboardingSessionDtoFromJson(
  Map<String, dynamic> json,
) => _OnboardingSessionDto(
  sessionToken: json['sessionToken'] as String?,
  expiresAt: json['expiresAt'] as String?,
  email: json['email'] == null
      ? null
      : ContactStatusDto.fromJson(json['email'] as Map<String, dynamic>),
  phone: json['phone'] == null
      ? null
      : ContactStatusDto.fromJson(json['phone'] as Map<String, dynamic>),
  nextStep: json['nextStep'] as String?,
);

Map<String, dynamic> _$OnboardingSessionDtoToJson(
  _OnboardingSessionDto instance,
) => <String, dynamic>{
  'sessionToken': instance.sessionToken,
  'expiresAt': instance.expiresAt,
  'email': instance.email,
  'phone': instance.phone,
  'nextStep': instance.nextStep,
};

_ContactRequestDto _$ContactRequestDtoFromJson(Map<String, dynamic> json) =>
    _ContactRequestDto(
      sessionToken: json['sessionToken'] as String,
      channel: json['channel'] as String,
      destination: json['destination'] as String,
    );

Map<String, dynamic> _$ContactRequestDtoToJson(_ContactRequestDto instance) =>
    <String, dynamic>{
      'sessionToken': instance.sessionToken,
      'channel': instance.channel,
      'destination': instance.destination,
    };

_ContactAvailabilityDto _$ContactAvailabilityDtoFromJson(
  Map<String, dynamic> json,
) => _ContactAvailabilityDto(
  available: json['available'] as bool,
  reason: json['reason'] as String?,
);

Map<String, dynamic> _$ContactAvailabilityDtoToJson(
  _ContactAvailabilityDto instance,
) => <String, dynamic>{
  'available': instance.available,
  'reason': instance.reason,
};

_OtpChallengeDto _$OtpChallengeDtoFromJson(Map<String, dynamic> json) =>
    _OtpChallengeDto(
      verificationId: _opaqueId(json['verificationId']),
      channel: json['channel'] as String?,
      maskedDestination: json['maskedDestination'] as String?,
      expiresAt: json['expiresAt'] as String?,
      attemptsLeft: (json['attemptsLeft'] as num?)?.toInt(),
    );

Map<String, dynamic> _$OtpChallengeDtoToJson(_OtpChallengeDto instance) =>
    <String, dynamic>{
      'verificationId': instance.verificationId,
      'channel': instance.channel,
      'maskedDestination': instance.maskedDestination,
      'expiresAt': instance.expiresAt,
      'attemptsLeft': instance.attemptsLeft,
    };

_ValidateOtpRequestDto _$ValidateOtpRequestDtoFromJson(
  Map<String, dynamic> json,
) => _ValidateOtpRequestDto(
  sessionToken: json['sessionToken'] as String,
  verificationId: json['verificationId'] as String,
  code: json['code'] as String,
);

Map<String, dynamic> _$ValidateOtpRequestDtoToJson(
  _ValidateOtpRequestDto instance,
) => <String, dynamic>{
  'sessionToken': instance.sessionToken,
  'verificationId': instance.verificationId,
  'code': instance.code,
};

_OtpValidationDto _$OtpValidationDtoFromJson(Map<String, dynamic> json) =>
    _OtpValidationDto(
      confirmed: json['confirmed'] as bool? ?? false,
      nextStep: json['nextStep'] as String?,
    );

Map<String, dynamic> _$OtpValidationDtoToJson(_OtpValidationDto instance) =>
    <String, dynamic>{
      'confirmed': instance.confirmed,
      'nextStep': instance.nextStep,
    };
