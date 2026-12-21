// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reactivation_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OpenProcessRequestDto _$OpenProcessRequestDtoFromJson(
  Map<String, dynamic> json,
) => _OpenProcessRequestDto(
  identificationSerial: json['identificationSerial'] as String,
  captchaToken: json['captchaToken'] as String?,
  identificationCode: json['identificationCode'] as String? ?? 'CI',
);

Map<String, dynamic> _$OpenProcessRequestDtoToJson(
  _OpenProcessRequestDto instance,
) => <String, dynamic>{
  'identificationSerial': instance.identificationSerial,
  'captchaToken': ?instance.captchaToken,
  'identificationCode': instance.identificationCode,
};

_OpenLegalProcessRequestDto _$OpenLegalProcessRequestDtoFromJson(
  Map<String, dynamic> json,
) => _OpenLegalProcessRequestDto(
  legalSessionToken: json['legalSessionToken'] as String,
  identificationSerial: json['identificationSerial'] as String,
  identificationCode: json['identificationCode'] as String? ?? 'CI',
);

Map<String, dynamic> _$OpenLegalProcessRequestDtoToJson(
  _OpenLegalProcessRequestDto instance,
) => <String, dynamic>{
  'legalSessionToken': instance.legalSessionToken,
  'identificationSerial': instance.identificationSerial,
  'identificationCode': instance.identificationCode,
};

_OpenProcessDto _$OpenProcessDtoFromJson(Map<String, dynamic> json) =>
    _OpenProcessDto(
      sessionToken: json['sessionToken'] as String,
      referenceCode: json['referenceCode'] as String,
      expiresAt: json['expiresAt'] as String?,
    );

Map<String, dynamic> _$OpenProcessDtoToJson(_OpenProcessDto instance) =>
    <String, dynamic>{
      'sessionToken': instance.sessionToken,
      'referenceCode': instance.referenceCode,
      'expiresAt': instance.expiresAt,
    };

_ProcessEntryDto _$ProcessEntryDtoFromJson(Map<String, dynamic> json) =>
    _ProcessEntryDto(
      entryCase: json['case'] as String,
      sessionToken: json['sessionToken'] as String?,
      referenceCode: json['referenceCode'] as String?,
      expiresAt: json['expiresAt'] as String?,
    );

Map<String, dynamic> _$ProcessEntryDtoToJson(_ProcessEntryDto instance) =>
    <String, dynamic>{
      'case': instance.entryCase,
      'sessionToken': instance.sessionToken,
      'referenceCode': instance.referenceCode,
      'expiresAt': instance.expiresAt,
    };

_StartCertificationRequestDto _$StartCertificationRequestDtoFromJson(
  Map<String, dynamic> json,
) => _StartCertificationRequestDto(
  identificationSerial: json['identificationSerial'] as String,
  referenceCode: json['referenceCode'] as String,
  operation: $enumDecode(_$CertificationOperationEnumMap, json['operation']),
  identificationCode: json['identificationCode'] as String? ?? 'CI',
);

Map<String, dynamic> _$StartCertificationRequestDtoToJson(
  _StartCertificationRequestDto instance,
) => <String, dynamic>{
  'identificationSerial': instance.identificationSerial,
  'referenceCode': instance.referenceCode,
  'operation': _$CertificationOperationEnumMap[instance.operation]!,
  'identificationCode': instance.identificationCode,
};

const _$CertificationOperationEnumMap = {
  CertificationOperation.onboarding: 'ONBOARDING',
  CertificationOperation.dataRecovery: 'DATA_RECOVERY',
};

_CertificationDto _$CertificationDtoFromJson(Map<String, dynamic> json) =>
    _CertificationDto(
      code: json['code'] as String,
      status: json['status'] as String?,
    );

Map<String, dynamic> _$CertificationDtoToJson(_CertificationDto instance) =>
    <String, dynamic>{'code': instance.code, 'status': instance.status};

_ProcessTokenRequestDto _$ProcessTokenRequestDtoFromJson(
  Map<String, dynamic> json,
) => _ProcessTokenRequestDto(sessionToken: json['sessionToken'] as String);

Map<String, dynamic> _$ProcessTokenRequestDtoToJson(
  _ProcessTokenRequestDto instance,
) => <String, dynamic>{'sessionToken': instance.sessionToken};

_ProcessContactDto _$ProcessContactDtoFromJson(Map<String, dynamic> json) =>
    _ProcessContactDto(
      confirmed: json['confirmed'] as bool? ?? false,
      masked: json['masked'] as String?,
      value: json['value'] as String?,
    );

Map<String, dynamic> _$ProcessContactDtoToJson(_ProcessContactDto instance) =>
    <String, dynamic>{
      'confirmed': instance.confirmed,
      'masked': instance.masked,
      'value': instance.value,
    };

_ProcessIdentityDto _$ProcessIdentityDtoFromJson(Map<String, dynamic> json) =>
    _ProcessIdentityDto(
      rif: json['rif'] as String,
      fullName: json['fullName'] as String?,
      username: json['username'] as String?,
      email: json['email'] == null
          ? null
          : ProcessContactDto.fromJson(json['email'] as Map<String, dynamic>),
      phone: json['phone'] == null
          ? null
          : ProcessContactDto.fromJson(json['phone'] as Map<String, dynamic>),
      companies: PersonCompanies.fromJson(json['companies']),
    );

Map<String, dynamic> _$ProcessIdentityDtoToJson(_ProcessIdentityDto instance) =>
    <String, dynamic>{
      'rif': instance.rif,
      'fullName': instance.fullName,
      'username': instance.username,
      'email': instance.email,
      'phone': instance.phone,
    };

_RecoveryIdentityDto _$RecoveryIdentityDtoFromJson(Map<String, dynamic> json) =>
    _RecoveryIdentityDto(
      fullName: json['fullName'] as String?,
      username: json['username'] as String?,
      rif: json['rif'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      emailVerified: json['emailVerified'] as bool? ?? false,
      phoneVerified: json['phoneVerified'] as bool? ?? false,
    );

Map<String, dynamic> _$RecoveryIdentityDtoToJson(
  _RecoveryIdentityDto instance,
) => <String, dynamic>{
  'fullName': instance.fullName,
  'username': instance.username,
  'rif': instance.rif,
  'email': instance.email,
  'phone': instance.phone,
  'emailVerified': instance.emailVerified,
  'phoneVerified': instance.phoneVerified,
};

_ProcessOtpRequestDto _$ProcessOtpRequestDtoFromJson(
  Map<String, dynamic> json,
) => _ProcessOtpRequestDto(
  sessionToken: json['sessionToken'] as String,
  channel: json['channel'] as String,
  destination: json['destination'] as String,
);

Map<String, dynamic> _$ProcessOtpRequestDtoToJson(
  _ProcessOtpRequestDto instance,
) => <String, dynamic>{
  'sessionToken': instance.sessionToken,
  'channel': instance.channel,
  'destination': instance.destination,
};

_ProcessOtpDto _$ProcessOtpDtoFromJson(Map<String, dynamic> json) =>
    _ProcessOtpDto(
      confirmed: json['confirmed'] as bool? ?? false,
      verificationId: json['verificationId'] as String?,
      expiresAt: json['expiresAt'] as String?,
      attemptsLeft: (json['attemptsLeft'] as num?)?.toInt(),
    );

Map<String, dynamic> _$ProcessOtpDtoToJson(_ProcessOtpDto instance) =>
    <String, dynamic>{
      'confirmed': instance.confirmed,
      'verificationId': instance.verificationId,
      'expiresAt': instance.expiresAt,
      'attemptsLeft': instance.attemptsLeft,
    };

_ProcessOtpValidationRequestDto _$ProcessOtpValidationRequestDtoFromJson(
  Map<String, dynamic> json,
) => _ProcessOtpValidationRequestDto(
  sessionToken: json['sessionToken'] as String,
  verificationId: json['verificationId'] as String,
  code: json['code'] as String,
);

Map<String, dynamic> _$ProcessOtpValidationRequestDtoToJson(
  _ProcessOtpValidationRequestDto instance,
) => <String, dynamic>{
  'sessionToken': instance.sessionToken,
  'verificationId': instance.verificationId,
  'code': instance.code,
};

_CompleteProcessRequestDto _$CompleteProcessRequestDtoFromJson(
  Map<String, dynamic> json,
) => _CompleteProcessRequestDto(
  sessionToken: json['sessionToken'] as String,
  password: json['password'] as String,
  passwordConfirmation: json['passwordConfirmation'] as String,
);

Map<String, dynamic> _$CompleteProcessRequestDtoToJson(
  _CompleteProcessRequestDto instance,
) => <String, dynamic>{
  'sessionToken': instance.sessionToken,
  'password': instance.password,
  'passwordConfirmation': instance.passwordConfirmation,
};

_CompleteProcessDto _$CompleteProcessDtoFromJson(Map<String, dynamic> json) =>
    _CompleteProcessDto(token: json['token'] as String);

Map<String, dynamic> _$CompleteProcessDtoToJson(_CompleteProcessDto instance) =>
    <String, dynamic>{'token': instance.token};
