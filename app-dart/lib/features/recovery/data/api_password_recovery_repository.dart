import 'package:seniat/features/recovery/data/dtos/password_recovery_dtos.dart';
import 'package:seniat/features/recovery/data/dtos/recovery_dtos.dart';
import 'package:seniat/features/recovery/data/password_recovery_api.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/password_reset_ticket.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/password_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// [PasswordRecoveryRepository] sobre [PasswordRecoveryApi].
///
/// Los errores los traduce [guardRecoveryCall], igual que en la recuperacion
/// de datos.
class ApiPasswordRecoveryRepository implements PasswordRecoveryRepository {
  /// Crea el repositorio.
  ApiPasswordRecoveryRepository(this._api);

  final PasswordRecoveryApi _api;

  @override
  Future<RecoveryReply<PasswordRecoveryStart>> identify({
    required String username,
    String? captchaToken,
  }) => guardRecoveryCall(
    () async => (await _api.identify(
      IdentifyRequestDto(captchaToken: captchaToken, username: username),
    )).toEntity(),
  );

  @override
  Future<RecoveryReply<CodeDelivery>> sendCode({
    required String token,
    required RecoveryChannel channel,
    String? captchaToken,
  }) => guardRecoveryCall(
    () async => (await _api.sendOtp(
      OtpRequestDto(
        recoveryToken: token,
        channel: channel.code,
        captchaToken: captchaToken,
      ),
    )).toEntity(),
    onTimeout: const RecoveryRejected(
      RecoveryRejection.deliveryUncertain,
      recoveryDeliveryUncertainMessage,
    ),
    sendsCode: true,
  );

  @override
  Future<RecoveryReply<PasswordResetTicket>> verifyCode({
    required String token,
    required RecoveryChannel channel,
    required String code,
  }) => guardRecoveryCall(
    () async => (await _api.validateOtp(
      PasswordCodeValidateRequestDto(
        recoveryToken: token,
        channel: channel.code,
        code: code,
      ),
    )).toEntity(),
  );

  @override
  Future<RecoveryReply<void>> changePassword({
    required String resetToken,
    required String password,
  }) => guardRecoveryCall(
    () => _api.changePassword(
      PasswordChangeRequestDto(
        passwordResetToken: resetToken,
        password: password,
        passwordConfirmation: password,
      ),
    ),
  );
}
