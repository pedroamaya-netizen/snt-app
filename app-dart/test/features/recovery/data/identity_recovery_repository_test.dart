import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/data/api_reactivation_repository.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/identity_recovery_api.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// `/api/recovery` ("Recuperar mis datos") sobre el mismo repositorio que la
/// reactivacion. Los textos son los de la coleccion Bruno (2026-11-09).
class _MockApi extends Mock implements IdentityRecoveryApi {}

DioException _response(int status, String message) {
  final options = RequestOptions(path: '/api/recovery');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {'message': message, 'status': status},
    ),
  );
}

Matcher _rejected(RecoveryRejection reason, [String? message]) =>
    isA<RecoveryRejected<Object?>>()
        .having((r) => r.reason, 'reason', reason)
        .having((r) => r.message, 'message', message ?? isNotEmpty);

const _needsReactivation =
    'Para recuperar sus datos primero debe completar la inscripción con '
    'verificación de identidad.';

const _officer =
    'Esta operación no está disponible para cuentas de funcionario. '
    'Diríjase al canal asistido.';

const _contactsNotSaved =
    'No se pudieron guardar sus datos de contacto. Su clave no cambió, pero '
    'es posible que su correo ya se haya actualizado. Revise sus datos e '
    'intente nuevamente.';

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
    registerFallbackValue(const ProcessTokenRequestDto(sessionToken: 't'));
    registerFallbackValue(
      const StartCertificationRequestDto(
        identificationSerial: 'V-1',
        referenceCode: 'r',
        operation: CertificationOperation.dataRecovery,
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
      operation: CertificationOperation.dataRecovery,
    );
  });

  test('la certificacion se pide como recuperacion de datos', () async {
    when(() => api.startCertification(any())).thenAnswer(
      (_) async => const CertificationDto(code: 'bcs-1', status: 'Created'),
    );

    final reply = await repository.startFaceCheck(
      serial: 'V-1',
      referenceCode: 'R-ref',
    );

    expect((reply as RecoveryOk<String>).value, 'bcs-1');
    final body =
        verify(() => api.startCertification(captureAny())).captured.single
            as StartCertificationRequestDto;
    expect(body.toJson(), {
      'identificationSerial': 'V-1',
      'referenceCode': 'R-ref',
      'operation': 'DATA_RECOVERY',
      'identificationCode': 'CI',
    });
  });

  group('open', () {
    test('200 devuelve el token y la referencia', () async {
      when(() => api.open(any())).thenAnswer(
        (_) async => OpenProcessDto.fromJson(const {
          'sessionToken': '9mQ2sVbT7xK1pR4yJ0nL6wE3hC8dA5fZ2gU7iO1kS9Q',
          'expiresAt': '2026-11-09T13:00:10Z',
          'referenceCode': 'R-3f2b8c1e-5a47-4d0e-9b1c-7e6a2d4f8c90',
          'nextStep': 'VERIFY_IDENTITY',
        }),
      );

      final reply = await repository.open(
        serial: 'V-17855550',
        captchaToken: 'c',
      );

      final ticket = (reply as RecoveryOk<ReactivationTicket>).value;
      expect(
        ticket.sessionToken,
        '9mQ2sVbT7xK1pR4yJ0nL6wE3hC8dA5fZ2gU7iO1kS9Q',
      );
      expect(ticket.referenceCode, 'R-3f2b8c1e-5a47-4d0e-9b1c-7e6a2d4f8c90');
    });

    test('409 sin la inscripcion con identidad pide reactivar', () async {
      when(
        () => api.open(any()),
      ).thenThrow(_response(409, _needsReactivation));
      expect(
        await repository.open(serial: 'V-1', captchaToken: 'c'),
        _rejected(RecoveryRejection.needsReactivation, _needsReactivation),
      );
    });
  });

  group('confirmIdentity', () {
    Future<IdentityCheck> check() async => ((await repository.confirmIdentity(
      't',
    )) as RecoveryOk<IdentityCheck>).value;

    // Contrato de backend `1b3b9374` (2026-11-12): `username` en lugar de
    // `rif`.
    test('200 trae la persona con su usuario y los contactos planos', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => RecoveryIdentityDto.fromJson(const {
          'nextStep': 'CONFIRM_EMAIL',
          'fullName': 'Ana Maria Perez Gil',
          'username': 'Titular',
          'email': 'ana@dominio.com',
          'phone': '+584141234567',
          'emailVerified': false,
          'phoneVerified': false,
          'expiresAt': '2026-11-09T13:00:10Z',
        }),
      );

      expect(
        await check(),
        isA<IdentityConfirmed>().having(
          (c) => c.person,
          'person',
          const RecoveredPerson(
            fullName: 'Ana Maria Perez Gil',
            rif: '',
            email: 'ana@dominio.com',
            phone: '+584141234567',
            username: 'Titular',
          ),
        ),
      );
    });

    test('un servidor que todavia manda el rif lo conserva', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => RecoveryIdentityDto.fromJson(const {
          'nextStep': 'CONFIRM_EMAIL',
          'fullName': 'Ana',
          'rif': 'V178555506',
        }),
      );

      final person = (await check() as IdentityConfirmed).person;
      expect(person.rif, 'V178555506');
      expect(person.username, isNull);
    });

    test('sin nombre ni contactos los deja vacios', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => RecoveryIdentityDto.fromJson(const {
          'nextStep': 'CONFIRM_EMAIL',
          'fullName': null,
          'username': 'titular',
          'email': null,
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
      expect(await check(), isA<IdentityPending>());
    });

    test('409 de certificacion ya usada es un rechazo definitivo', () async {
      // Backend 2026-11-30: la certificacion sirve una sola vez.
      const message =
          'Esta verificación de identidad ya se usó en otra recuperación. '
          'Comience de nuevo.';
      final options = RequestOptions(path: '/api/recovery/identity');
      when(() => api.identity(any())).thenThrow(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: options,
            statusCode: 409,
            data: {
              'message': message,
              'status': 409,
              'code': ApiReactivationRepository.certificationAlreadyUsedCode,
            },
          ),
        ),
      );
      expect(
        await check(),
        isA<IdentityRejected>().having((r) => r.message, 'message', message),
      );
    });

    test('400 "no fue satisfactoria" es un rechazo definitivo', () async {
      const message =
          'La verificación de identidad no fue satisfactoria. Comience de '
          'nuevo.';
      when(() => api.identity(any())).thenThrow(_response(400, message));
      expect(
        await check(),
        isA<IdentityRejected>().having((r) => r.message, 'message', message),
      );
    });
  });

  group('complete', () {
    Future<RecoveryReply<AuthTokens?>> complete() =>
        repository.complete(sessionToken: 't', password: 'Clave123');

    test('200 devuelve la sesion', () async {
      when(() => api.complete(any(), any())).thenAnswer(
        (_) async => const CompleteProcessDto(token: 'jwt-recovery'),
      );
      expect(
        await complete(),
        isA<RecoveryOk<AuthTokens?>>().having(
          (r) => r.value?.accessToken,
          'accessToken',
          'jwt-recovery',
        ),
      );
    });

    test('403 de funcionario muestra el texto del servidor', () async {
      when(
        () => api.complete(any(), any()),
      ).thenThrow(_response(403, _officer));
      expect(
        await complete(),
        _rejected(RecoveryRejection.cannotStart, _officer),
      );
    });

    test('500 de contactos muestra el texto del servidor', () async {
      when(
        () => api.complete(any(), any()),
      ).thenThrow(_response(500, _contactsNotSaved));
      expect(
        await complete(),
        _rejected(RecoveryRejection.updateFailed, _contactsNotSaved),
      );
    });
  });
}
