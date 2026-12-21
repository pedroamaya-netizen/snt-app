import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/data/api_reactivation_repository.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/entities/sent_contact_code.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

class _MockApi extends Mock implements ReactivationApi {}

DioException _response(int status, String message, {String? code}) {
  final options = RequestOptions(path: '/api/onboarding/process');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {'message': message, 'status': status, 'code': ?code},
    ),
  );
}

Matcher _rejected(RecoveryRejection reason) =>
    isA<RecoveryRejected<Object?>>().having((r) => r.reason, 'reason', reason);

/// Textos tal como los documenta la coleccion Bruno (2026-11-08).
const _expired = 'Su sesión venció. Comience de nuevo con su cédula.';
const _invalid = 'La inscripción no es válida o ya venció. Comience de nuevo.';

void main() {
  late _MockApi api;
  late ApiReactivationRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const OpenProcessRequestDto(
        identificationSerial: 'V-1',
        captchaToken: 'c',
      ),
    );
    registerFallbackValue(
      const OpenLegalProcessRequestDto(
        legalSessionToken: 'l',
        identificationSerial: 'V-1',
      ),
    );
    registerFallbackValue(const ProcessTokenRequestDto(sessionToken: 't'));
    registerFallbackValue(
      const StartCertificationRequestDto(
        identificationSerial: 'V-1',
        referenceCode: 'r',
        operation: CertificationOperation.onboarding,
      ),
    );
    registerFallbackValue(
      const ProcessOtpRequestDto(
        sessionToken: 't',
        channel: 'EMAIL',
        destination: 'd',
      ),
    );
    registerFallbackValue(
      const CompleteProcessRequestDto(
        sessionToken: 't',
        password: 'p',
        passwordConfirmation: 'p',
      ),
    );
    registerFallbackValue(Options());
  });

  setUp(() {
    api = _MockApi();
    repository = ApiReactivationRepository(
      api,
      operation: CertificationOperation.onboarding,
    );
  });

  group('openForCompany', () {
    test('manda la sesion de la empresa en vez del captcha', () async {
      when(() => api.openForCompany(any())).thenAnswer(
        (_) async => const OpenProcessDto(
          sessionToken: 'token-1',
          referenceCode: 'N-ref',
        ),
      );

      final reply = await repository.openForCompany(
        serial: 'V-17855550',
        legalSessionToken: 'legal-1',
      );

      expect(
        (reply as RecoveryOk<ReactivationTicket>).value.sessionToken,
        'token-1',
      );
      final body =
          verify(() => api.openForCompany(captureAny())).captured.single
              as OpenLegalProcessRequestDto;
      expect(body.toJson(), {
        'legalSessionToken': 'legal-1',
        'identificationSerial': 'V-17855550',
        'identificationCode': 'CI',
      });
      verifyNever(() => api.open(any()));
    });

    for (final (status, code, message) in [
      (
        400,
        'LEGAL_ONBOARDING_SESSION_INVALID',
        'La identificación de la empresa no es válida o ya venció. Comience '
            'de nuevo.',
      ),
      (
        429,
        'LEGAL_ONBOARDING_SESSION_OPENS_EXHAUSTED',
        'Esta identificación de la empresa ya no admite más personas. '
            'Identifique la empresa de nuevo.',
      ),
      (
        429,
        'LEGAL_ONBOARDING_COMPANY_OPENS_EXHAUSTED',
        'Esta empresa alcanzó el máximo de personas por hora. Intente '
            'nuevamente más tarde.',
      ),
    ]) {
      test('$code es companySession, no la sesión del proceso', () async {
        when(
          () => api.openForCompany(any()),
        ).thenThrow(_response(status, message, code: code));

        final reply = await repository.openForCompany(
          serial: 'V-1',
          legalSessionToken: 'legal-1',
        );

        expect(reply, _rejected(RecoveryRejection.companySession));
      });
    }

    test('los rechazos de la cédula son los de siempre', () async {
      when(() => api.openForCompany(any())).thenThrow(
        _response(
          409,
          'Usted ya completó este proceso.',
          code: 'ONBOARDING_PROCESS_ALREADY_COMPLETED',
        ),
      );

      expect(
        await repository.openForCompany(
          serial: 'V-1',
          legalSessionToken: 'legal-1',
        ),
        _rejected(RecoveryRejection.alreadyActive),
      );
    });
  });

  group('open', () {
    test('manda la cedula con CI y el captcha, y devuelve el ticket', () async {
      when(() => api.open(any())).thenAnswer(
        (_) async => const OpenProcessDto(
          sessionToken: 'token-1',
          referenceCode: 'N-ref',
        ),
      );

      final reply = await repository.open(
        serial: 'V-17855550',
        captchaToken: 'captcha-1',
      );

      final ticket = (reply as RecoveryOk<ReactivationTicket>).value;
      expect(ticket.sessionToken, 'token-1');
      expect(ticket.referenceCode, 'N-ref');
      final body =
          verify(() => api.open(captureAny())).captured.single
              as OpenProcessRequestDto;
      expect(body.toJson(), {
        'identificationSerial': 'V-17855550',
        'captchaToken': 'captcha-1',
        'identificationCode': 'CI',
      });
    });

    test('sin captcha (captcha por riesgo), el cuerpo no lo lleva', () async {
      when(() => api.open(any())).thenAnswer(
        (_) async => const OpenProcessDto(
          sessionToken: 'token-1',
          referenceCode: 'N-ref',
        ),
      );

      await repository.open(serial: 'V-17855550');

      final body =
          verify(() => api.open(captureAny())).captured.single
              as OpenProcessRequestDto;
      expect(body.toJson(), {
        'identificationSerial': 'V-17855550',
        'identificationCode': 'CI',
      });
    });

    test('un rechazo conserva captchaRequired', () async {
      final options = RequestOptions(path: '/api/onboarding/process');
      when(() => api.open(any())).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: options,
            statusCode: 404,
            data: {
              'message': 'No existe un usuario registrado con esta cédula.',
              'status': 404,
              'code': 'ONBOARDING_PROCESS_PERSON_NOT_REGISTERED',
              'captchaRequired': true,
            },
          ),
        ),
      );

      final reply = await repository.open(serial: 'V-1');

      expect(reply, isA<RecoveryRejected<ReactivationTicket>>());
      expect(reply.captchaRequired, isTrue);
    });

    test('404 sin RIF o sin titular es documentNotFound', () async {
      when(() => api.open(any())).thenThrow(
        _response(404, 'No existe un usuario registrado con esta cédula.'),
      );
      expect(
        await repository.open(serial: 'V-1', captchaToken: 'c'),
        _rejected(RecoveryRejection.documentNotFound),
      );
    });

    test('409 ya completado es alreadyActive', () async {
      when(() => api.open(any())).thenThrow(
        _response(
          409,
          'Usted ya completó este proceso. Inicie sesión con su usuario y '
          'clave.',
        ),
      );
      expect(
        await repository.open(serial: 'V-1', captchaToken: 'c'),
        _rejected(RecoveryRejection.alreadyActive),
      );
    });

    test('el captcha usado se reconoce', () async {
      when(() => api.open(any())).thenThrow(
        _response(
          400,
          'El captcha no es válido o ya fue utilizado. Solicite uno nuevo e '
          'intente de nuevo.',
        ),
      );
      expect(
        await repository.open(serial: 'V-1', captchaToken: 'c'),
        _rejected(RecoveryRejection.captcha),
      );
    });
  });

  test('startFaceCheck devuelve el codigo de la certificacion', () async {
    when(() => api.startCertification(any())).thenAnswer(
      (_) async => const CertificationDto(code: 'bcs-1', status: 'Created'),
    );

    final reply = await repository.startFaceCheck(
      serial: 'V-1',
      referenceCode: 'N-ref',
    );

    expect((reply as RecoveryOk<String>).value, 'bcs-1');
    final body =
        verify(() => api.startCertification(captureAny())).captured.single
            as StartCertificationRequestDto;
    expect(body.toJson(), {
      'identificationSerial': 'V-1',
      'referenceCode': 'N-ref',
      'operation': 'ONBOARDING',
      'identificationCode': 'CI',
    });
  });

  group('confirmIdentity', () {
    Future<IdentityCheck> check() async => ((await repository.confirmIdentity(
      't',
    )) as RecoveryOk<IdentityCheck>).value;

    test('200 confirma con los datos del padron', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => ProcessIdentityDto.fromJson(const {
          'fullName': 'Ana Maria Perez Gil',
          'rif': 'V178555506',
          'email': {
            'confirmed': false,
            'masked': '***@dominio.com',
            'value': 'ana@dominio.com',
          },
          'phone': {
            'confirmed': false,
            'masked': '**********567',
            'value': '+584141234567',
          },
        }),
      );

      expect(
        await check(),
        isA<IdentityConfirmed>().having(
          (c) => c.person,
          'person',
          const RecoveredPerson(
            fullName: 'Ana Maria Perez Gil',
            rif: 'V178555506',
            email: 'ana@dominio.com',
            phone: '+584141234567',
          ),
        ),
      );
    });

    test('identity reads companies', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => ProcessIdentityDto.fromJson(const {
          'fullName': 'Ana',
          'rif': 'V178555506',
          'companies': [
            {
              'rif': 'J313371661',
              'legalName': 'INVERSIONES ACME, C.A.',
              'role': {'code': '01', 'name': 'REPRESENTANTE LEGAL'},
              'activated': true,
            },
          ],
        }),
      );
      expect(
        (await check() as IdentityConfirmed).person.companies,
        const PersonCompanies([
          PersonCompany(
            rif: 'J313371661',
            legalName: 'INVERSIONES ACME, C.A.',
            role: 'REPRESENTANTE LEGAL',
            activated: true,
          ),
        ]),
      );

      when(() => api.identity(any())).thenAnswer(
        (_) async => ProcessIdentityDto.fromJson(const {
          'fullName': null,
          'rif': 'V178555506',
          'companies': null,
        }),
      );
      expect((await check() as IdentityConfirmed).person.companies, isNull);
    });

    test('sin nombre ni contactos los deja vacios', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => ProcessIdentityDto.fromJson(const {
          'fullName': null,
          'rif': 'V178555506',
          'email': {'confirmed': false, 'masked': null, 'value': null},
          'phone': null,
        }),
      );

      final person = (await check() as IdentityConfirmed).person;
      expect(person.fullName, '');
      expect(person.email, '');
      expect(person.phone, '');
    });

    test('409 "aun no completa" sigue pendiente', () async {
      when(() => api.identity(any())).thenThrow(
        _response(409, 'Aún no ha completado la verificación de identidad.'),
      );
      final pending = await check() as IdentityPending;
      expect(pending.retakeResult, isNull);
    });

    test('409 con result POOR_QUALITY pide repetir la captura', () async {
      final options = RequestOptions(path: '/api/onboarding/process/identity');
      when(() => api.identity(any())).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: options,
            statusCode: 409,
            data: {
              'message': 'Aún no ha completado la verificación de identidad.',
              'status': 409,
              'code': 'ONBOARDING_IDENTITY_IN_PROGRESS',
              'result': 'POOR_QUALITY',
            },
          ),
        ),
      );

      final pending = await check() as IdentityPending;
      expect(pending.retakeResult, 'POOR_QUALITY');
    });

    for (final message in [
      'La verificación de identidad no fue satisfactoria. Comience de nuevo.',
      'La verificación de identidad venció. Realícela de nuevo.',
      'La verificación no corresponde a la cédula de esta sesión.',
    ]) {
      test('400 "$message" es un rechazo definitivo', () async {
        when(() => api.identity(any())).thenThrow(_response(400, message));
        expect(
          await check(),
          isA<IdentityRejected>().having((r) => r.message, 'message', message),
        );
      });
    }

    test('la sesion vencida no es un rechazo del rostro', () async {
      when(() => api.identity(any())).thenThrow(_response(400, _expired));
      expect(
        await repository.confirmIdentity('t'),
        _rejected(RecoveryRejection.sessionExpired),
      );
    });

    test('el token invalido tambien vence la sesion', () async {
      when(() => api.identity(any())).thenThrow(_response(400, _invalid));
      expect(
        await repository.confirmIdentity('t'),
        _rejected(RecoveryRejection.sessionExpired),
      );
    });
  });

  group('sendCode', () {
    test('manda el canal en mayusculas y devuelve el verificationId', () async {
      when(() => api.sendCode(any(), any())).thenAnswer(
        (_) async => ProcessOtpDto.fromJson(const {
          'verificationId': 'v-1',
          'expiresAt': '2026-11-23T12:35:10Z',
          'attemptsLeft': 3,
        }),
      );

      final reply = await repository.sendCode(
        sessionToken: 't',
        channel: RecoveryChannel.sms,
        destination: ' +584141234567 ',
      );

      final sent = (reply as RecoveryOk<SentContactCode?>).value!;
      expect(sent.verificationId, 'v-1');
      expect(sent.expiresAt, DateTime.utc(2026, 11, 23, 12, 35, 10));
      expect(sent.attemptsLeft, 3);
      final body =
          verify(() => api.sendCode(captureAny(), any())).captured.single
              as ProcessOtpRequestDto;
      expect(body.channel, 'SMS');
      expect(body.destination, '+584141234567');
    });

    test('espera mas que el gateway: sin la respuesta no hay a que validar '
        'el codigo', () async {
      when(() => api.sendCode(any(), any())).thenAnswer(
        (_) async => const ProcessOtpDto(verificationId: 'v-1'),
      );

      await repository.sendCode(
        sessionToken: 't',
        channel: RecoveryChannel.email,
        destination: 'a@b.com',
      );

      final options =
          verify(() => api.sendCode(any(), captureAny())).captured.single
              as Options;
      expect(options.receiveTimeout, ApiReactivationRepository.sendCodeTimeout);
      expect(
        ApiReactivationRepository.sendCodeTimeout,
        greaterThan(const Duration(seconds: 60)),
      );
    });

    test('un dato ya confirmado no trae verificacion', () async {
      when(() => api.sendCode(any(), any())).thenAnswer(
        (_) async => const ProcessOtpDto(confirmed: true),
      );
      final reply = await repository.sendCode(
        sessionToken: 't',
        channel: RecoveryChannel.email,
        destination: 'a@b.com',
      );
      expect((reply as RecoveryOk<SentContactCode?>).value, isNull);
    });

    test('el minuto entre envios se reconoce', () async {
      when(() => api.sendCode(any(), any())).thenThrow(
        _response(429, 'Espere un momento antes de solicitar otro código.'),
      );
      expect(
        await repository.sendCode(
          sessionToken: 't',
          channel: RecoveryChannel.email,
          destination: 'a@b.com',
        ),
        _rejected(RecoveryRejection.waitBeforeResend),
      );
    });
  });

  group('complete', () {
    test('devuelve la sesion y manda la clave dos veces', () async {
      when(() => api.complete(any(), any())).thenAnswer(
        (_) async => const CompleteProcessDto(token: 'jwt-1'),
      );

      final reply = await repository.complete(
        sessionToken: 't',
        password: 'Abc_1235',
      );

      expect(
        (reply as RecoveryOk<AuthTokens?>).value?.accessToken,
        'jwt-1',
      );
      final captured = verify(
        () => api.complete(captureAny(), captureAny()),
      ).captured;
      final body = captured.first as CompleteProcessRequestDto;
      expect(body.passwordConfirmation, 'Abc_1235');
      expect(
        (captured.last as Options).receiveTimeout,
        ApiReactivationRepository.completionTimeout,
      );
    });

    test('clave creada sin sesion sale bien, sin tokens', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _response(
          500,
          'Su clave fue creada, pero no pudimos iniciar su sesión. Inicie '
          'sesión con su usuario y su clave.',
        ),
      );
      final reply = await repository.complete(
        sessionToken: 't',
        password: 'Abc_1235',
      );
      expect((reply as RecoveryOk<AuthTokens?>).value, isNull);
    });

    test('credenciales divergentes van al canal asistido', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _response(
          500,
          'No se pudo completar la creación de su clave. Restablézcala con '
          'la opción de recuperación de clave.',
        ),
      );
      expect(
        await repository.complete(sessionToken: 't', password: 'Abc_1235'),
        _rejected(RecoveryRejection.credentialsDiverged),
      );
    });

    test('un timeout avisa que la clave pudo crearse', () async {
      when(() => api.complete(any(), any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(
        await repository.complete(sessionToken: 't', password: 'Abc_1235'),
        _rejected(RecoveryRejection.outcomeUncertain),
      );
    });
  });
}
