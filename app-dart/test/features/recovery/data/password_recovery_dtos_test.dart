import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/recovery/data/dtos/password_recovery_dtos.dart';
import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/password_reset_ticket.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';

void main() {
  // Los ejemplos de la carpeta `recuperacion-de-clave` de la documentacion.

  test('identify maps null contacts', () {
    final start = PasswordRecoveryStartedDto.fromJson(const {
      'recoveryToken': 'q3v0',
      'maskedEmail': 'vic********@gmail.com',
      'maskedPhone': null,
      'expiresAt': '2026-10-23T13:15:00Z',
    }).toEntity();

    expect(
      start,
      const PasswordRecoveryStart(
        token: 'q3v0',
        maskedEmail: 'vic********@gmail.com',
      ),
    );
  });

  // Backend, 2026-12-04: `fullName` sigue en el JSON y siempre es `null`.
  // Si algun ambiente lo mandara con valor, la app igual no lo lee.
  test('identify ignores fullName, even with a value', () {
    final start = PasswordRecoveryStartedDto.fromJson(const {
      'recoveryToken': 'q3v0',
      'fullName': 'Comercializadora Horizonte, C.A.',
      'maskedEmail': 'in*****@horizonte.com.ve',
      'maskedPhone': '0212*****45',
      'expiresAt': '2026-12-04T13:05:00Z',
    }).toEntity();

    expect(
      start,
      const PasswordRecoveryStart(
        token: 'q3v0',
        maskedEmail: 'in*****@horizonte.com.ve',
        maskedPhone: '0212*****45',
      ),
    );
  });

  test('code sent maps resends', () {
    final delivery = PasswordCodeSentDto.fromJson(const {
      'channel': 'EMAIL',
      'maskedDestination': 'vic********@gmail.com',
      'expiresAt': '2026-10-23T13:05:00Z',
      'attemptsLeft': 3,
      'resendsLeft': 3,
      'resendAvailableAt': '2026-10-23T13:01:00Z',
    }).toEntity();

    expect(
      delivery,
      CodeDelivery(
        channel: RecoveryChannel.email,
        destination: 'vic********@gmail.com',
        expiresAt: DateTime.utc(2026, 10, 23, 13, 5),
        resendsLeft: 3,
        resendAvailableAt: DateTime.utc(2026, 10, 23, 13, 1),
      ),
    );
  });

  test('an unknown channel reads as SMS', () {
    final delivery = PasswordCodeSentDto.fromJson(const {
      'channel': 'WHATSAPP',
      'maskedDestination': '0414*****34',
    }).toEntity();

    expect(delivery.channel, RecoveryChannel.sms);
    expect(delivery.resendsLeft, isNull);
  });

  test('the reset ticket keeps its token, user and expiry', () {
    final ticket = PasswordResetTicketDto.fromJson(const {
      'passwordResetToken': 'Zt8',
      'username': 'jperez',
      'expiresAt': '2026-10-28T21:50:00Z',
    }).toEntity();

    expect(
      ticket,
      PasswordResetTicket(
        token: 'Zt8',
        username: 'jperez',
        expiresAt: DateTime.utc(2026, 10, 28, 21, 50),
      ),
    );
  });

  test('the password change carries its confirmation', () {
    expect(
      const PasswordChangeRequestDto(
        passwordResetToken: 'Zt8',
        password: 'Clave_2026',
        passwordConfirmation: 'Clave_2026',
      ).toJson(),
      {
        'passwordResetToken': 'Zt8',
        'password': 'Clave_2026',
        'passwordConfirmation': 'Clave_2026',
      },
    );
  });
}
