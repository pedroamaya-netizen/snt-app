import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/features/recovery/data/api_password_recovery_repository.dart';
import 'package:seniat/features/recovery/data/dtos/password_recovery_dtos.dart';
import 'package:seniat/features/recovery/data/dtos/recovery_dtos.dart';
import 'package:seniat/features/recovery/data/password_recovery_api.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/password_reset_ticket.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

class MockPasswordRecoveryApi extends Mock implements PasswordRecoveryApi {}

DioException _response(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/api/user/password-recovery');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

Matcher _rejected(RecoveryRejection reason, String message) =>
    isA<RecoveryRejected<Object?>>()
        .having((r) => r.reason, 'reason', reason)
        .having((r) => r.message, 'message', message);

void main() {
  late MockPasswordRecoveryApi api;
  late ApiPasswordRecoveryRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const IdentifyRequestDto(captchaToken: 'c', username: 'u'),
    );
    registerFallbackValue(
      const OtpRequestDto(recoveryToken: 't', channel: 'SMS'),
    );
    registerFallbackValue(
      const PasswordCodeValidateRequestDto(
        recoveryToken: 't',
        channel: 'SMS',
        code: '000000',
      ),
    );
    registerFallbackValue(
      const PasswordChangeRequestDto(
        passwordResetToken: 'r',
        password: 'p',
        passwordConfirmation: 'p',
      ),
    );
  });

  setUp(() {
    api = MockPasswordRecoveryApi();
    repository = ApiPasswordRecoveryRepository(api);
  });

  test('identify sends the username as given (proposed contract)', () async {
    when(() => api.identify(any())).thenAnswer(
      (_) async => const PasswordRecoveryStartedDto(recoveryToken: 'q3v0'),
    );

    final reply = await repository.identify(
      username: 'Horizonte01',
      captchaToken: 'captcha-1',
    );

    verify(
      () => api.identify(
        const IdentifyRequestDto(
          captchaToken: 'captcha-1',
          username: 'Horizonte01',
        ),
      ),
    ).called(1);
    expect(
      reply,
      isA<RecoveryOk<PasswordRecoveryStart>>().having(
        (r) => r.value.token,
        'token',
        'q3v0',
      ),
    );
  });

  test('the identify body carries the username, not a document', () {
    expect(
      const IdentifyRequestDto(captchaToken: 'c', username: 'u').toJson(),
      {'captchaToken': 'c', 'username': 'u'},
    );
  });

  test('without the captcha the body carries no captchaToken', () {
    expect(const IdentifyRequestDto(username: 'u').toJson(), {'username': 'u'});
  });

  test('an unknown username is not found', () async {
    when(() => api.identify(any())).thenThrow(
      _response(404, {'message': 'Documento no encontrado.', 'status': 404}),
    );

    final reply = await repository.identify(
      username: 'nadie99',
      captchaToken: 'captcha-1',
    );

    expect(
      reply,
      _rejected(RecoveryRejection.documentNotFound, 'Documento no encontrado.'),
    );
  });

  test('a send that times out may have arrived', () async {
    when(() => api.sendOtp(any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/otp'),
        type: DioExceptionType.receiveTimeout,
      ),
    );

    final reply = await repository.sendCode(
      token: 't',
      channel: RecoveryChannel.email,
    );

    expect(
      reply,
      _rejected(
        RecoveryRejection.deliveryUncertain,
        recoveryDeliveryUncertainMessage,
      ),
    );
  });

  test('verifyCode sends the channel code and returns the ticket', () async {
    when(() => api.validateOtp(any())).thenAnswer(
      (_) async => const PasswordResetTicketDto(
        passwordResetToken: 'r',
        username: 'jperez',
      ),
    );

    final reply = await repository.verifyCode(
      token: 't',
      channel: RecoveryChannel.sms,
      code: '123456',
    );

    expect(
      reply,
      isA<RecoveryOk<PasswordResetTicket>>()
          .having((ok) => ok.value.token, 'token', 'r')
          .having((ok) => ok.value.username, 'username', 'jperez'),
    );
    verify(
      () => api.validateOtp(
        const PasswordCodeValidateRequestDto(
          recoveryToken: 't',
          channel: 'SMS',
          code: '123456',
        ),
      ),
    ).called(1);
  });

  test('changePassword sends the confirmation equal to the password', () async {
    when(() => api.changePassword(any())).thenAnswer((_) async {});

    final reply = await repository.changePassword(
      resetToken: 'r',
      password: 'Abc_1234',
    );

    expect(reply, isA<RecoveryOk<void>>());
    verify(
      () => api.changePassword(
        const PasswordChangeRequestDto(
          passwordResetToken: 'r',
          password: 'Abc_1234',
          passwordConfirmation: 'Abc_1234',
        ),
      ),
    ).called(1);
  });

  test('a diverged write keeps the server text', () async {
    const message =
        'No se pudo completar el cambio de contraseña. Diríjase al canal '
        'asistido.';
    when(() => api.changePassword(any())).thenThrow(
      _response(500, {'message': message, 'status': 500}),
    );

    final reply = await repository.changePassword(
      resetToken: 'r',
      password: 'Abc_1234',
    );

    expect(reply, _rejected(RecoveryRejection.credentialsDiverged, message));
  });
}
