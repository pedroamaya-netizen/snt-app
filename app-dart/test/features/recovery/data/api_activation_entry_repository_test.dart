import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/recovery/data/api_activation_entry_repository.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

class _MockApi extends Mock implements ReactivationApi {}

DioException _error(
  int status,
  String message, {
  String? code,
  bool captchaRequired = false,
}) {
  final options = RequestOptions(path: '/api/onboarding/process/entry');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {
        'message': message,
        'status': status,
        'code': ?code,
        if (captchaRequired) 'captchaRequired': true,
      },
    ),
  );
}

void main() {
  late _MockApi api;
  late ApiActivationEntryRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const OpenProcessRequestDto(identificationSerial: 'V-1'),
    );
  });

  setUp(() {
    api = _MockApi();
    repository = ApiActivationEntryRepository(api);
  });

  void answer(ProcessEntryDto dto) =>
      when(() => api.entry(any())).thenAnswer((_) async => dto);

  test('portal account maps to ticket', () async {
    answer(
      const ProcessEntryDto(
        entryCase: 'PORTAL_ACCOUNT',
        sessionToken: 'token-1',
        referenceCode: 'N-ref',
        expiresAt: '2026-11-27T13:00:10Z',
      ),
    );

    final reply = await repository.open(
      serial: 'V-17855550',
      captchaToken: 'captcha-1',
    );

    final entry = (reply as RecoveryOk<ActivationEntry>).value;
    expect(entry, isA<ActivationPortalAccount>());
    final ticket = (entry as ActivationPortalAccount).ticket;
    expect(ticket.sessionToken, 'token-1');
    expect(ticket.referenceCode, 'N-ref');
    final body =
        verify(() => api.entry(captureAny())).captured.single
            as OpenProcessRequestDto;
    expect(body.toJson(), {
      'identificationSerial': 'V-17855550',
      'captchaToken': 'captcha-1',
      'identificationCode': 'CI',
    });
  });

  test('new person maps token reference and expiry', () async {
    answer(
      const ProcessEntryDto(
        entryCase: 'NEW_PERSON',
        sessionToken: 'token-2',
        referenceCode: 'N-NP-ref',
        expiresAt: '2026-11-27T13:00:10Z',
      ),
    );

    final reply = await repository.open(serial: 'V-17855550');

    final entry = (reply as RecoveryOk<ActivationEntry>).value;
    expect(
      entry,
      isA<ActivationNewPerson>()
          .having((e) => e.sessionToken, 'sessionToken', 'token-2')
          .having((e) => e.referenceCode, 'referenceCode', 'N-NP-ref')
          .having(
            (e) => e.expiresAt,
            'expiresAt',
            DateTime.utc(2026, 11, 27, 13, 0, 10),
          ),
    );
    expect(entry.toString(), isNot(contains('token-2')));
  });

  test('already active and in registry carry no token', () async {
    answer(const ProcessEntryDto(entryCase: 'ALREADY_ACTIVE'));
    expect(
      (await repository.open(
        serial: 'V-1',
      ) as RecoveryOk<ActivationEntry>).value,
      isA<ActivationAlreadyActive>(),
    );

    answer(const ProcessEntryDto(entryCase: 'IN_REGISTRY_WITHOUT_RIF'));
    expect(
      (await repository.open(
        serial: 'V-1',
      ) as RecoveryOk<ActivationEntry>).value,
      isA<ActivationInRegistryWithoutRif>(),
    );
  });

  test('unknown case is a format failure', () async {
    answer(const ProcessEntryDto(entryCase: 'SOMETHING_NEW'));
    final unknown = await repository.open(serial: 'V-1');
    expect(
      unknown,
      isA<RecoveryFailed<ActivationEntry>>().having(
        (r) => r.failure,
        'failure',
        isA<UnknownFailure>(),
      ),
    );

    // Un caso con proceso sin token tampoco sirve.
    answer(const ProcessEntryDto(entryCase: 'NEW_PERSON'));
    expect(
      await repository.open(serial: 'V-1'),
      isA<RecoveryFailed<ActivationEntry>>(),
    );
  });

  test('captcha required keeps the flag', () async {
    when(() => api.entry(any())).thenThrow(
      _error(
        400,
        'Por seguridad, debe completar el captcha para continuar.',
        code: 'CAPTCHA_REQUIRED',
        captchaRequired: true,
      ),
    );

    final reply = await repository.open(serial: 'V-1');

    expect(reply.captchaRequired, isTrue);
    expect(
      reply,
      isA<RecoveryRejected<ActivationEntry>>().having(
        (r) => r.reason,
        'reason',
        RecoveryRejection.captchaRequired,
      ),
    );
  });

  test('inscription in progress is processBusy with server message', () async {
    const message = 'Hay una inscripción en curso para esta cédula.';
    when(() => api.entry(any())).thenThrow(
      _error(409, message, code: 'ONBOARDING_PROCESS_INSCRIPTION_IN_PROGRESS'),
    );

    final reply = await repository.open(serial: 'V-1');

    expect(
      reply,
      isA<RecoveryRejected<ActivationEntry>>()
          .having((r) => r.reason, 'reason', RecoveryRejection.processBusy)
          .having((r) => r.message, 'message', message),
    );
  });
}
