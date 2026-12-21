// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'password_recovery_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PasswordRecoveryStartedDto _$PasswordRecoveryStartedDtoFromJson(
  Map<String, dynamic> json,
) => _PasswordRecoveryStartedDto(
  recoveryToken: json['recoveryToken'] as String,
  maskedEmail: json['maskedEmail'] as String?,
  maskedPhone: json['maskedPhone'] as String?,
  expiresAt: json['expiresAt'] as String?,
);

Map<String, dynamic> _$PasswordRecoveryStartedDtoToJson(
  _PasswordRecoveryStartedDto instance,
) => <String, dynamic>{
  'recoveryToken': instance.recoveryToken,
  'maskedEmail': instance.maskedEmail,
  'maskedPhone': instance.maskedPhone,
  'expiresAt': instance.expiresAt,
};

_PasswordCodeSentDto _$PasswordCodeSentDtoFromJson(Map<String, dynamic> json) =>
    _PasswordCodeSentDto(
      channel: json['channel'] as String,
      maskedDestination: json['maskedDestination'] as String,
      expiresAt: json['expiresAt'] as String?,
      attemptsLeft: (json['attemptsLeft'] as num?)?.toInt(),
      resendsLeft: (json['resendsLeft'] as num?)?.toInt(),
      resendAvailableAt: json['resendAvailableAt'] as String?,
    );

Map<String, dynamic> _$PasswordCodeSentDtoToJson(
  _PasswordCodeSentDto instance,
) => <String, dynamic>{
  'channel': instance.channel,
  'maskedDestination': instance.maskedDestination,
  'expiresAt': instance.expiresAt,
  'attemptsLeft': instance.attemptsLeft,
  'resendsLeft': instance.resendsLeft,
  'resendAvailableAt': instance.resendAvailableAt,
};

_PasswordCodeValidateRequestDto _$PasswordCodeValidateRequestDtoFromJson(
  Map<String, dynamic> json,
) => _PasswordCodeValidateRequestDto(
  recoveryToken: json['recoveryToken'] as String,
  channel: json['channel'] as String,
  code: json['code'] as String,
);

Map<String, dynamic> _$PasswordCodeValidateRequestDtoToJson(
  _PasswordCodeValidateRequestDto instance,
) => <String, dynamic>{
  'recoveryToken': instance.recoveryToken,
  'channel': instance.channel,
  'code': instance.code,
};

_PasswordResetTicketDto _$PasswordResetTicketDtoFromJson(
  Map<String, dynamic> json,
) => _PasswordResetTicketDto(
  passwordResetToken: json['passwordResetToken'] as String,
  username: json['username'] as String?,
  expiresAt: json['expiresAt'] as String?,
);

Map<String, dynamic> _$PasswordResetTicketDtoToJson(
  _PasswordResetTicketDto instance,
) => <String, dynamic>{
  'passwordResetToken': instance.passwordResetToken,
  'username': instance.username,
  'expiresAt': instance.expiresAt,
};

_PasswordChangeRequestDto _$PasswordChangeRequestDtoFromJson(
  Map<String, dynamic> json,
) => _PasswordChangeRequestDto(
  passwordResetToken: json['passwordResetToken'] as String,
  password: json['password'] as String,
  passwordConfirmation: json['passwordConfirmation'] as String,
);

Map<String, dynamic> _$PasswordChangeRequestDtoToJson(
  _PasswordChangeRequestDto instance,
) => <String, dynamic>{
  'passwordResetToken': instance.passwordResetToken,
  'password': instance.password,
  'passwordConfirmation': instance.passwordConfirmation,
};
