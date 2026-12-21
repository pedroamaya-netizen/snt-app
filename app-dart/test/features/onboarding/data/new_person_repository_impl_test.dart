import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/data/new_person_api.dart';
import 'package:seniat/features/onboarding/data/new_person_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';

class _MockApi extends Mock implements NewPersonApi {}

DioException _response(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/api/onboarding/process/new-person');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

DioException _message(int status, String message) =>
    _response(status, {'message': message, 'status': status});

/// Texto del 409 `rif_without_account` (guia de backend, 2026-11-11).
const _rifWithoutAccountText =
    'Usted ya tiene un RIF asignado pero su cuenta no se creó. Defina su '
    'clave para completar la creación de su cuenta.';

/// El 409 estructurado de la guia de backend (2026-11-11).
final DioException _complete = _response(409, {
  'message': _rifWithoutAccountText,
  'status': 409,
  'rif': 'V178555506',
  'nextAction': 'COMPLETE',
});

const _long1 =
    'No se pudieron leer sus datos personales de la verificación de '
    'identidad. Comience de nuevo o comuníquese con soporte.';

const _long2 =
    'Su correo o su teléfono cambió después de guardar su dirección. '
    'Vuelva a enviar su dirección para continuar.';

const _long3 =
    'Su inscripción está incompleta. Revise y vuelva a enviar su dirección '
    'fiscal.';

const _expired = 'Su sesión venció. Comience de nuevo con su cédula.';

final _document = IdentityDocument.fromParts(nationality: 'V', number: '1');

void main() {
  late _MockApi api;
  late ApiNewPersonRepository repository;

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() {
    api = _MockApi();
    repository = ApiNewPersonRepository(api);
  });

  group('open', () {
    Future<Result<NewPersonOpening>> open() =>
        repository.open(document: _document, captchaToken: 'cap');

    test('manda CI, el serial y el captcha, y devuelve el proceso', () async {
      when(() => api.open(any())).thenAnswer(
        (_) async => {
          'sessionToken': 'tok',
          'referenceCode': 'N-NP-ref',
          'expiresAt': '2026-11-08T13:00:10Z',
        },
      );

      final opened = (await open()).valueOrNull! as NewPersonOpened;

      expect(opened.sessionToken, 'tok');
      expect(opened.referenceCode, 'N-NP-ref');
      expect(opened.expiresAt, DateTime.utc(2026, 11, 8, 13, 0, 10));
      expect(verify(() => api.open(captureAny())).captured.single, {
        'identificationCode': 'CI',
        'identificationSerial': 'V-1',
        'captchaToken': 'cap',
      });
    });

    test('RIF con usuario: ya tiene cuenta', () async {
      when(() => api.open(any())).thenThrow(
        _message(
          409,
          'Usted ya completó este proceso. Inicie sesión con su usuario y '
          'clave.',
        ),
      );
      expect((await open()).valueOrNull, isA<NewPersonHasAccount>());
    });

    test('en el padron sin RIF: fallo con el texto del servidor', () async {
      const message =
          'Su cédula ya figura en el registro del SENIAT. Use la inscripción '
          'para personas que ya tienen RIF.';
      when(() => api.open(any())).thenThrow(_message(409, message));
      expect((await open()).failureOrNull?.message, message);
    });

    test(
      'una inscripcion en curso es un fallo con el texto del servidor',
      () async {
        // `inscription_in_progress`: tambien la fila READY_TO_REGISTER con el
        // token vigente (2026-11-11). La cedula muestra el texto.
        const message =
            'Tiene una inscripción en curso. Termínela o espere a que venza '
            'para continuar.';
        when(() => api.open(any())).thenThrow(_message(409, message));
        expect((await open()).failureOrNull?.message, message);
      },
    );

    test('un 503 conserva su texto', () async {
      const message =
          'No se pudo consultar la verificación. Intente nuevamente más tarde.';
      when(() => api.open(any())).thenThrow(_message(503, message));
      expect((await open()).failureOrNull?.message, message);
    });

    group('captcha por riesgo (2026-11-23)', () {
      test('sin captcha, el cuerpo no lo lleva', () async {
        when(() => api.open(any())).thenAnswer(
          (_) async => {
            'sessionToken': 'tok',
            'referenceCode': 'N-NP-ref',
            'expiresAt': '2026-11-08T13:00:10Z',
          },
        );

        await repository.open(document: _document);

        expect(verify(() => api.open(captureAny())).captured.single, {
          'identificationCode': 'CI',
          'identificationSerial': 'V-1',
        });
      });

      test('un rechazo conserva captchaRequired', () async {
        when(() => api.open(any())).thenThrow(
          _response(409, {
            'message': 'Tiene una inscripción en curso.',
            'status': 409,
            'code': 'ONBOARDING_IN_PROGRESS',
            'captchaRequired': true,
          }),
        );

        expect((await open()).failureOrNull?.captchaRequired, isTrue);
      });

      test('CAPTCHA_REQUIRED sale con el texto de la app', () async {
        when(() => api.open(any())).thenThrow(
          _response(400, {
            'message': 'Por seguridad, debe completar el captcha.',
            'status': 400,
            'code': 'CAPTCHA_REQUIRED',
            'captchaRequired': true,
          }),
        );

        final failure = (await open()).failureOrNull!;
        expect(failure.message, RiskCaptcha.requiredMessage);
        expect(failure.captchaRequired, isTrue);
      });

      test('CAPTCHA_RISK_UNAVAILABLE dice que reintente y guarda el '
          'token', () async {
        when(() => api.open(any())).thenThrow(
          _response(503, {
            'message': 'No se pudo verificar la seguridad de su solicitud.',
            'status': 503,
            'code': 'CAPTCHA_RISK_UNAVAILABLE',
          }),
        );

        final failure = (await open()).failureOrNull!;
        expect(failure.message, RiskCaptcha.riskUnavailableMessage);
        expect(RiskCaptcha.keepsToken(failure), isTrue);
      });

      test('un 503 del captcha conserva su code: el token sirve', () async {
        when(() => api.open(any())).thenThrow(
          _response(503, {
            'message': 'El servicio de captcha no está disponible.',
            'status': 503,
            'code': 'CAPTCHA_UNAVAILABLE',
          }),
        );

        expect(RiskCaptcha.keepsToken((await open()).failureOrNull!), isTrue);
      });
    });
  });

  test('la certificacion manda la referencia y devuelve el codigo', () async {
    when(() => api.startCertification(any())).thenAnswer(
      (_) async => {'code': 'bcs-1', 'status': 'Created'},
    );

    final result = await repository.startFaceCheck(
      document: _document,
      referenceCode: 'N-NP-ref',
    );

    expect(result.valueOrNull, 'bcs-1');
    expect(verify(() => api.startCertification(captureAny())).captured.single, {
      'identificationCode': 'CI',
      'identificationSerial': 'V-1',
      'referenceCode': 'N-NP-ref',
      'operation': 'REGISTRATION',
    });
  });

  group('confirmIdentity', () {
    Future<ProcessIdentityCheck?> check() async =>
        (await repository.confirmIdentity('tok')).valueOrNull;

    test('200 con nombre', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => {'fullName': 'Ana Pérez'},
      );
      expect(
        await check(),
        isA<ProcessIdentityConfirmed>().having(
          (c) => c.fullName,
          'fullName',
          'Ana Pérez',
        ),
      );
    });

    test('new person identity reads companies', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => {
          'fullName': 'Ana Pérez',
          'companies': [
            {
              'rif': 'J000000019',
              'legalName': 'SERVICIOS BETA, S.A.',
              'role': {'code': '02', 'name': 'SOCIO'},
              'activated': false,
            },
          ],
        },
      );
      expect(
        await check(),
        isA<ProcessIdentityConfirmed>().having(
          (c) => c.companies,
          'companies',
          const PersonCompanies([
            PersonCompany(
              rif: 'J000000019',
              legalName: 'SERVICIOS BETA, S.A.',
              role: 'SOCIO',
              activated: false,
            ),
          ]),
        ),
      );
    });

    test('200 sin nombre', () async {
      when(() => api.identity(any())).thenAnswer(
        (_) async => {'fullName': null},
      );
      expect(
        await check(),
        isA<ProcessIdentityConfirmed>().having(
          (c) => c.fullName,
          'fullName',
          isNull,
        ),
      );
    });

    test('409 aun no completa: sigue esperando', () async {
      when(() => api.identity(any())).thenThrow(
        _message(409, 'Aún no ha completado la verificación de identidad.'),
      );
      final pending = (await check())! as ProcessIdentityPending;
      expect(pending.retakeResult, isNull);
    });

    for (final result in ['POOR_QUALITY', 'NOT_VERIFIABLE']) {
      test('409 con result $result pide repetir la captura', () async {
        when(() => api.identity(any())).thenThrow(
          _response(409, {
            'message': 'Aún no ha completado la verificación de identidad.',
            'status': 409,
            'code': 'ONBOARDING_IDENTITY_IN_PROGRESS',
            'result': result,
          }),
        );

        final pending = (await check())! as ProcessIdentityPending;
        expect(pending.retakeResult, result);
      });
    }

    test('409 con el code y otro texto sigue pendiente', () async {
      when(() => api.identity(any())).thenThrow(
        _response(409, {
          'message': 'Otro texto.',
          'status': 409,
          'code': 'ONBOARDING_IDENTITY_IN_PROGRESS',
          'result': 'ALGO_NUEVO',
        }),
      );

      final pending = (await check())! as ProcessIdentityPending;
      // Un result desconocido es «en curso».
      expect(pending.retakeResult, isNull);
    });

    for (final message in [
      'La verificación de identidad no fue satisfactoria. Comience de nuevo.',
      'La verificación de identidad venció. Realícela de nuevo.',
      'La verificación no corresponde a la cédula de esta sesión.',
      _long1,
    ]) {
      test('400 "$message" es definitivo', () async {
        when(() => api.identity(any())).thenThrow(_message(400, message));
        expect(
          await check(),
          isA<ProcessIdentityRejected>().having(
            (r) => r.message,
            'message',
            message,
          ),
        );
      });
    }

    test('la sesion vencida se marca para reabrir', () async {
      when(() => api.identity(any())).thenThrow(_message(400, _expired));
      final failure = (await repository.confirmIdentity('tok')).failureOrNull!;
      expect(isExpiredSession(failure), isTrue);
    });
  });

  group('register', () {
    const address = FiscalAddress(
      state: CatalogOption(code: '24', label: 'MIRANDA'),
      roadType: CatalogOption(code: '02', label: 'AVENIDA'),
      roadName: 'francisco de miranda',
    );

    test('cuerpo anidado, sin correo ni telefonos, y 65 s', () async {
      when(() => api.register(any(), any())).thenAnswer((_) async => {});

      final result = await repository.register(
        sessionToken: 'tok',
        address: address,
        nationalityCode: 'CO',
      );

      expect(result.valueOrNull, isA<NewPersonRegistrationSaved>());
      final captured = verify(
        () => api.register(captureAny(), captureAny()),
      ).captured;
      final body = captured.first as Map<String, dynamic>;
      expect(body['sessionToken'], 'tok');
      expect(body['nacionalidad'], 'CO');
      final fiscal = body['direccionFiscal'] as Map<String, dynamic>;
      expect(fiscal['fiscal'], isTrue);
      expect(fiscal['tipoDireccion'], '00');
      expect(fiscal['estado'], '24');
      expect(fiscal['nombreVialidad'], 'FRANCISCO DE MIRANDA');
      expect(fiscal.containsKey('correo'), isFalse);
      expect(fiscal['telefonoPrincipal'], '');
      expect(fiscal['telefonoSecundario'], '');
      expect(
        (captured.last as Options).receiveTimeout,
        ApiNewPersonRepository.longTimeout,
      );
    });

    test(
      'manda los datos personales: enteros, fecha ISO y sin vacios',
      () async {
        when(() => api.register(any(), any())).thenAnswer((_) async => {});

        await repository.register(
          sessionToken: 'tok',
          address: address,
          personalData: PersonalData(
            firstName: ' Ana ',
            secondName: '  ',
            firstSurname: 'Pérez',
            secondSurname: 'Gil',
            birthDate: DateTime(1990, 2, 8),
            sex: Sex.female,
            maritalStatus: MaritalStatus.cohabiting,
          ),
        );

        final body =
            verify(() => api.register(captureAny(), any())).captured.single
                as Map<String, dynamic>;
        expect(body['firstName'], 'Ana');
        expect(body.containsKey('secondName'), isFalse);
        expect(body['firstSurname'], 'Pérez');
        expect(body['secondSurname'], 'Gil');
        expect(body['birthDate'], '1990-02-08');
        expect(body['gender'], 'F');
        expect(body['civilState'], 5);
      },
    );

    test('sin datos personales no manda ninguno', () async {
      when(() => api.register(any(), any())).thenAnswer((_) async => {});
      await repository.register(sessionToken: 'tok', address: address);
      final body =
          verify(() => api.register(captureAny(), any())).captured.single
              as Map<String, dynamic>;
      expect(body.containsKey('firstName'), isFalse);
      expect(body.containsKey('civilState'), isFalse);
    });

    test('una V manda VE', () async {
      when(() => api.register(any(), any())).thenAnswer((_) async => {});
      await repository.register(sessionToken: 'tok', address: address);
      final body =
          verify(() => api.register(captureAny(), any())).captured.single
              as Map<String, dynamic>;
      expect(body['nacionalidad'], 'VE');
    });

    test('identity_data_invalid keeps its code to restart', () async {
      // PRE y produccion desde el 2026-11-30: la certificacion no esta
      // verificada para esta cedula y esta referencia.
      const message =
          'No se pudieron leer sus datos personales de la verificación de '
          'identidad. Comience de nuevo o comuníquese con soporte.';
      when(() => api.register(any(), any())).thenThrow(
        _response(400, {
          'message': message,
          'status': 400,
          'code': identityDataInvalidCode,
        }),
      );

      final result = await repository.register(
        sessionToken: 'tok',
        address: address,
      );

      final failure = result.failureOrNull!;
      expect(isIdentityDataInvalid(failure), isTrue);
      expect(failure.message, message);
    });

    test('field_required maps to missing personal data', () async {
      // `onboarding.new_person.field_required` (messages.properties:149),
      // sin `code`: el campo va entre comillas en el texto.
      when(() => api.register(any(), any())).thenThrow(
        _message(
          400,
          "Indique el campo 'birthDate': su verificación de identidad no lo "
          'incluye y es necesario para continuar con la inscripción.',
        ),
      );

      final result = await repository.register(
        sessionToken: 'tok',
        address: address,
      );

      final missing = result.valueOrNull;
      expect(missing, isA<NewPersonRegistrationMissingPersonalData>());
      expect(
        (missing! as NewPersonRegistrationMissingPersonalData).field,
        'birthDate',
      );
    });

    test('field_required is recognized by its code', () async {
      // Con `code` (auth-service b04216b9) el texto deja de ser contrato:
      // aunque cambie, sigue siendo el rechazo del dato que falta.
      when(() => api.register(any(), any())).thenThrow(
        _response(400, {
          'message': "Falta 'gender' en la verificación.",
          'status': 400,
          'code': 'ONBOARDING_NEW_PERSON_FIELD_REQUIRED',
        }),
      );

      final missing = (await repository.register(
        sessionToken: 'tok',
        address: address,
      )).valueOrNull;

      expect(
        missing,
        isA<NewPersonRegistrationMissingPersonalData>().having(
          (m) => m.field,
          'field',
          'gender',
        ),
      );
    });

    test('another code with the same text is not field_required', () async {
      when(() => api.register(any(), any())).thenThrow(
        _response(400, {
          'message':
              "Indique el campo 'birthDate': su verificación de identidad no "
              'lo incluye y es necesario para continuar con la inscripción.',
          'status': 400,
          'code': 'REQUEST_VALIDATION_FAILED',
        }),
      );

      final result = await repository.register(
        sessionToken: 'tok',
        address: address,
      );

      expect(
        result.valueOrNull,
        isNot(isA<NewPersonRegistrationMissingPersonalData>()),
      );
    });

    test('RIF sin cuenta (COMPLETE): sigue al cierre con ese RIF', () async {
      when(() => api.register(any(), any())).thenThrow(_complete);
      final result = await repository.register(
        sessionToken: 'tok',
        address: address,
      );
      expect(result.valueOrNull, isA<NewPersonRegistrationRifWithoutAccount>());
    });

    test('una regla del domicilio sale con su texto', () async {
      const message = 'La dirección fiscal no es válida: falta el sector.';
      when(() => api.register(any(), any())).thenThrow(_message(400, message));
      final result = await repository.register(
        sessionToken: 'tok',
        address: address,
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(result.failureOrNull?.message, message);
    });
  });

  group('checkUsername', () {
    Future<Result<UsernameCheck>> check() =>
        repository.checkUsername(sessionToken: 'tok', username: 'msalas85');

    test('manda el token y el usuario; libre', () async {
      when(() => api.usernameAvailability(any())).thenAnswer(
        (_) async => {
          'available': true,
          'reason': null,
          'suggestions': <String>[],
        },
      );

      expect((await check()).valueOrNull, isA<UsernameFree>());
      final body =
          verify(() => api.usernameAvailability(captureAny())).captured.single
              as Map<String, dynamic>;
      expect(body, {'sessionToken': 'tok', 'username': 'msalas85'});
    });

    for (final (reason, expected) in [
      ('TAKEN', UsernameRejection.taken),
      ('CONTAINS_DOCUMENT', UsernameRejection.containsDocument),
      ('INVALID_FORMAT', UsernameRejection.invalid),
    ]) {
      test('$reason trae el motivo y las propuestas', () async {
        when(() => api.usernameAvailability(any())).thenAnswer(
          (_) async => {
            'available': false,
            'reason': reason,
            'suggestions': ['msalas1985', 'mariana85'],
          },
        );

        final rejected = (await check()).valueOrNull! as UsernameRejected;

        expect(rejected.reason, expected);
        expect(rejected.suggestions, ['msalas1985', 'mariana85']);
      });
    }

    test('un motivo desconocido no se interpreta', () async {
      when(() => api.usernameAvailability(any())).thenAnswer(
        (_) async => {'available': false, 'reason': 'OTRO'},
      );

      expect((await check()).failureOrNull, isA<UnknownFailure>());
    });

    test('el tope por hora (429) es un fallo, no un rechazo', () async {
      when(() => api.usernameAvailability(any())).thenThrow(
        _response(429, {
          'message': 'Ha consultado demasiados nombres de usuario.',
          'code': 'ONBOARDING_NEW_PERSON_USERNAME_TOO_MANY_CHECKS',
        }),
      );

      expect((await check()).failureOrNull, isNotNull);
    });

    testWidgets('sin respuesta en 10 s deja de esperar', (tester) async {
      when(
        () => api.usernameAvailability(any()),
      ).thenAnswer((_) => Completer<dynamic>().future);
      Result<UsernameCheck>? result;
      unawaited(check().then((value) => result = value));

      await tester.pump(const Duration(seconds: 9));
      expect(result, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(result?.failureOrNull, isA<NetworkFailure>());
    });
  });

  group('complete', () {
    Future<NewPersonCompletion> complete() => repository.complete(
      sessionToken: 'tok',
      password: 'Abc_1234',
      username: 'msalas85',
    );

    test(
      'el usuario tomado se reconoce por el code y trae propuestas',
      () async {
        // El texto no es el de siempre a proposito: decide el `code`.
        when(() => api.complete(any(), any())).thenThrow(
          _response(409, {
            'message': 'Elija otro.',
            'code': 'ONBOARDING_NEW_PERSON_USERNAME_TAKEN',
            'suggestions': ['msalas1985', 'marianas2026'],
          }),
        );

        final outcome = await complete();

        expect(
          (outcome as NewPersonUsernameTaken).suggestions,
          ['msalas1985', 'marianas2026'],
        );
      },
    );

    test('400 por las reglas del usuario: se marca el campo', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _response(400, {
          'message': 'El nombre de usuario debe tener entre 6 y 20 letras.',
          'code': 'ONBOARDING_NEW_PERSON_USERNAME_INVALID',
        }),
      );

      expect(await complete(), isA<NewPersonUsernameInvalid>());
    });

    test('409 de backend (sin codigo): tomado y sin propuestas', () async {
      // Como responde `feat/username-instead-of-rif`: solo el texto.
      when(() => api.complete(any(), any())).thenThrow(
        _response(409, {
          'message':
              'El nombre de usuario indicado ya está en uso. Por favor, elija '
              'otro.',
          'status': 409,
          'error': 'Conflict',
        }),
      );

      final outcome = await complete();

      expect((outcome as NewPersonUsernameTaken).suggestions, isEmpty);
    });

    test('200 con usuario: lo devuelve', () async {
      when(() => api.complete(any(), any())).thenAnswer(
        (_) async => {'token': 'jwt', 'rif': 'V178555506', 'username': 'u1'},
      );

      final outcome = await complete() as NewPersonCompleted;

      expect(outcome.username, 'u1');
    });

    test('200: RIF y sesion; la clave va dos veces', () async {
      when(() => api.complete(any(), any())).thenAnswer(
        (_) async => {'token': 'jwt', 'rif': 'V178555506'},
      );

      final outcome = await complete() as NewPersonCompleted;

      expect(outcome.rif, 'V178555506');
      expect(outcome.session?.accessToken, 'jwt');
      final body =
          verify(() => api.complete(captureAny(), any())).captured.single
              as Map<String, dynamic>;
      expect(body, {
        'sessionToken': 'tok',
        'username': 'msalas85',
        'password': 'Abc_1234',
        'passwordConfirmation': 'Abc_1234',
      });
      expect(outcome.username, isNull);
    });

    test('RIF sin cuenta: fallo pasajero, se reintenta con la clave', () async {
      // `nextAction: COMPLETE`: la fila quedo READY_TO_REGISTER y este mismo
      // paso crea la cuenta. Ya no hay `signup`.
      when(() => api.complete(any(), any())).thenThrow(_complete);
      final outcome = await complete();
      expect(
        (outcome as NewPersonCompletionFailed).failure.message,
        _rifWithoutAccountText,
      );
    });

    test('el correo de otra cuenta pide cambiarlo en la revision', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _message(
          400,
          'No es posible completar el registro: su correo electrónico o su '
          'nombre de usuario ya están asociados a otro usuario. Comuníquese '
          'con el soporte del SENIAT.',
        ),
      );
      final outcome = await complete();
      expect(
        (outcome as NewPersonCompletionFailed).failure.message,
        ApiNewPersonRepository.emailInUseMessage,
      );
    });

    test('el usuario del RIF en uso sale con el texto del servidor', () async {
      const message =
          'No es posible completar el registro: el nombre de usuario asignado '
          'a su RIF ya está en uso. Comuníquese con el soporte del SENIAT.';
      when(
        () => api.complete(any(), any()),
      ).thenThrow(_message(400, message));
      final outcome = await complete();
      expect((outcome as NewPersonCompletionFailed).failure.message, message);
    });

    test('clave creada sin sesion: cuenta creada, al login', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _message(
          500,
          'Su clave fue creada, pero no pudimos iniciar su sesión. Inicie '
          'sesión con su usuario y su clave.',
        ),
      );
      final outcome = await complete() as NewPersonCompleted;
      expect(outcome.session, isNull);
    });

    test('ya completo: cuenta creada', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _message(409, 'Usted ya completó este proceso. Inicie sesión.'),
      );
      expect(await complete(), isA<NewPersonCompleted>());
    });

    for (final message in [
      'Primero debe guardar su dirección fiscal para continuar.',
      _long2,
      _long3,
    ]) {
      test('409 "$message" pide reenviar el domicilio', () async {
        when(() => api.complete(any(), any()))
            .thenThrow(_message(409, message));
        expect(await complete(), isA<NewPersonAddressStale>());
      });
    }

    test('503 sin saber como termino: incierto', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _message(
          503,
          'No pudimos confirmar el resultado de su inscripción. Consulte su '
          'estado en unos minutos antes de intentarlo de nuevo.',
        ),
      );
      expect(await complete(), isA<NewPersonCompletionUncertain>());
    });

    test('un timeout es incierto', () async {
      when(() => api.complete(any(), any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(await complete(), isA<NewPersonCompletionUncertain>());
    });

    test('cierre en curso: incierto, no se reenvia', () async {
      when(() => api.complete(any(), any())).thenThrow(
        _message(
          409,
          'Su solicitud se está procesando. Intente nuevamente en unos '
          'minutos.',
        ),
      );
      expect(await complete(), isA<NewPersonCompletionUncertain>());
    });

    test('la politica de clave sale con su texto', () async {
      const message = 'La contraseña debe tener entre 8 y 16 caracteres';
      when(() => api.complete(any(), any())).thenThrow(_message(400, message));
      final outcome = await complete() as NewPersonCompletionFailed;
      expect(outcome.failure.message, message);
    });
  });

  group('settle', () {
    test('el proceso sigue abierto: no se cerro', () async {
      when(() => api.status(any())).thenAnswer(
        (_) async => {'nextStep': 'SET_PASSWORD'},
      );
      expect(await repository.settle('tok'), isA<NewPersonCompletionFailed>());
    });

    test('token ya usado: la cuenta existe', () async {
      when(() => api.status(any())).thenThrow(
        _message(
          400,
          'La inscripción no es válida o ya venció. Comience de nuevo.',
        ),
      );
      expect(await repository.settle('tok'), isA<NewPersonCompleted>());
    });
  });
}
