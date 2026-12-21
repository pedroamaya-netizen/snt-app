import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/error/situation_blocked.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/data/auth_repository_impl.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';

import '../../../support/taxpayer_fixtures.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

DioException _httpError(
  int statusCode, {
  Object? body,
  Map<String, List<String>>? headers,
}) {
  final options = RequestOptions(path: '/api/auth/signin');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: body,
      headers: headers == null ? null : Headers.fromMap(headers),
    ),
  );
}

void main() {
  late MockAuthRemoteDataSource remote;
  late AuthRepositoryImpl repository;

  setUp(() {
    remote = MockAuthRemoteDataSource();
    repository = AuthRepositoryImpl(remote);
  });

  Future<Result<AuthTokens>> login() => repository.login(
    username: 'v1111111111',
    password: 'x',
    captchaToken: 'captcha-1',
  );

  void stubSignIn(Object error) {
    when(
      () => remote.signIn(
        username: any(named: 'username'),
        password: any(named: 'password'),
        captchaToken: any(named: 'captchaToken'),
      ),
    ).thenThrow(error);
  }

  group('AuthRepositoryImpl.login', () {
    test(
      'deja la respuesta de signin en terminal sin revelar el token',
      () async {
        final messages = <String>[];
        final previousDebugPrint = debugPrint;
        debugPrint = (message, {wrapWidth}) => messages.add(message ?? '');
        addTearDown(() => debugPrint = previousDebugPrint);
        when(
          () => remote.signIn(
            username: 'v1111111111',
            password: 'x',
            captchaToken: 'captcha-1',
          ),
        ).thenAnswer(
          (_) async => const SignInResponseDto(token: 'jwt-secret'),
        );

        await login();

        expect(
          messages,
          contains(
            '[session.token] POST /api/auth/signin respuesta · '
            'accessToken=<oculto:10 caracteres> · length=10',
          ),
        );
        expect(messages.join('\n'), isNot(contains('jwt-secret')));
      },
    );

    test('mapea el token de signin a las credenciales', () async {
      when(
        () => remote.signIn(
          username: 'v1111111111',
          password: 'x',
          captchaToken: 'captcha-1',
        ),
      ).thenAnswer((_) async => const SignInResponseDto(token: 'jwt-1'));

      final result = await login();

      final tokens = (result as Success<AuthTokens>).value;
      expect(tokens.accessToken, 'jwt-1');
    });

    test('un 401 se convierte en UnauthorizedFailure, no se propaga', () async {
      stubSignIn(
        _httpError(401, body: {'message': 'Credenciales incorrectas.'}),
      );

      final result = await login();

      final failure = (result as Error<AuthTokens>).failure;
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, 'Credenciales incorrectas.');
    });

    test('el 400 de clave incorrecta se ancla como credenciales', () async {
      // Es lo que responde dev de verdad, verificado con un captcha resuelto a
      // mano: un 400 con el texto en ingles. Sin traducirlo cae en
      // ValidationFailure, que la pantalla no ancla bajo el campo de usuario
      // —y durante un tiempo directamente no mostraba nada—.
      stubSignIn(
        _httpError(
          400,
          body: {
            'message': 'Incorrect password. Please check and try again.',
            'status': 400,
            'error': 'Bad Request',
          },
        ),
      );

      final failure = (await login() as Error<AuthTokens>).failure;

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, AuthRepositoryImpl.wrongCredentialsMessage);
      expect(
        failure.cause,
        isA<DioException>(),
        reason: 'el texto del servidor se conserva para los logs',
      );
    });

    test('un 404 tambien es credenciales, no "no encontrado"', () async {
      // No aparece en dev, pero su documentacion lo menciona.
      stubSignIn(_httpError(404, body: {'message': 'Usuario no encontrado'}));

      final failure = (await login() as Error<AuthTokens>).failure;

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, AuthRepositoryImpl.wrongCredentialsMessage);
    });

    test('un 429 es el bloqueo por intentos, no una clave errada', () async {
      stubSignIn(_httpError(429, body: {'message': 'Demasiados intentos, 0'}));

      final failure = (await login() as Error<AuthTokens>).failure;

      expect(failure, isA<RateLimitedFailure>());
      expect(failure.message, AuthRepositoryImpl.tooManyAttemptsMessage);
    });

    test('un 400 del captcha NO se confunde con la clave', () async {
      // Decirle "clave incorrecta" a quien tiene la clave bien y el captcha
      // vencido lo manda a reescribir algo que estaba bien.
      for (final mensaje in const [
        'invalid captcha',
        'captcha invalido',
        'token expirado, captcha-1',
        'token invalido, captcha-1',
      ]) {
        stubSignIn(_httpError(400, body: {'message': mensaje}));

        final failure = (await login() as Error<AuthTokens>).failure;

        expect(failure, isA<ValidationFailure>(), reason: mensaje);
        expect(
          (failure as ValidationFailure).fieldErrors['captcha'],
          isNotNull,
          reason: 'va anclado al campo del captcha: $mensaje',
        );
      }
    });

    test(
      'un 400 de campos obligatorios conserva el mensaje del servicio',
      () async {
        // El backend concatena todos los mensajes en una sola cadena, no en
        // una lista por campo. `fieldErrors` queda vacio y conserva el texto.
        stubSignIn(
          _httpError(
            400,
            body: {
              'message':
                  'You must provide the password., '
                  'You must provide the username.',
              'status': 400,
              'error': 'Bad Request',
            },
          ),
        );

        final failure = (await login() as Error<AuthTokens>).failure;

        expect(failure, isA<ValidationFailure>());
        expect(failure.message, contains('You must provide the password.'));
        expect((failure as ValidationFailure).fieldErrors, isEmpty);
      },
    );

    test(
      'un 404 del gateway no se confunde con un error del servicio',
      () async {
        // El gateway responde RFC 7807 y su cuerpo no tiene `message`.
        // El mapeo debe caer en el texto por defecto y no en uno vacio.
        stubSignIn(
          _httpError(
            404,
            body: {
              'type': 'https://seniat.gob.ve/problems/not-found',
              'title': 'Not found',
              'status': 404,
              'detail': 'No route at the gateway matches this request.',
            },
          ),
        );

        final result = await login();

        final failure = (result as Error<AuthTokens>).failure;
        expect(
          failure,
          isA<NotFoundFailure>(),
          reason: 'un servicio caido no es una clave incorrecta',
        );
        expect(failure.message, isNotEmpty);
      },
    );

    group('con code (auth-service desde el 2026-11-15)', () {
      Future<Failure> failWith(int status, String code, String message) async {
        stubSignIn(
          _httpError(
            status,
            body: {'message': message, 'status': status, 'code': code},
          ),
        );
        return (await login() as Error<AuthTokens>).failure;
      }

      test('los de credenciales se anclan como credenciales', () async {
        for (final code in const [
          'USER_INCORRECT_PASSWORD',
          'USER_NOT_FOUND',
          'DOCUMENT_INVALID',
        ]) {
          final failure = await failWith(400, code, 'Un texto cualquiera.');

          expect(failure, isA<UnauthorizedFailure>(), reason: code);
          expect(
            failure.message,
            AuthRepositoryImpl.wrongCredentialsMessage,
            reason: code,
          );
        }
      });

      test(
        'los del captcha van a su campo aunque el texto no lo diga',
        () async {
          for (final code in const [
            'INVALID_CAPTCHA',
            'INVALID_TOKEN',
            'EXPIRED_TOKEN',
          ]) {
            final failure = await failWith(400, code, 'Otro texto.');

            expect(failure, isA<ValidationFailure>(), reason: code);
            expect(
              (failure as ValidationFailure).fieldErrors['captcha'],
              isNotNull,
              reason: code,
            );
          }
        },
      );

      test('un texto con «captcha» y otro code no es del captcha', () async {
        final failure = await failWith(
          400,
          'USER_INCORRECT_PASSWORD',
          'Captcha correcto, pero la clave no.',
        );

        expect(failure, isA<UnauthorizedFailure>());
      });

      test('TOO_MANY_ATTEMPTS es el bloqueo', () async {
        final failure = await failWith(429, 'TOO_MANY_ATTEMPTS', 'x');

        expect(failure, isA<RateLimitedFailure>());
        expect(failure.message, AuthRepositoryImpl.tooManyAttemptsMessage);
      });

      group('423 USER_ACCOUNT_LOCKED', () {
        const lockedBody = {
          'message':
              'Su cuenta está bloqueada temporalmente. Intente nuevamente en '
              '5 minutos.',
          'status': 423,
          'error': 'Recurso bloqueado',
          'code': 'USER_ACCOUNT_LOCKED',
          'timestamp': '2026-11-25T10:15:40.000000000',
        };

        Future<RateLimitedFailure> locked({
          Map<String, List<String>>? headers,
        }) async {
          stubSignIn(_httpError(423, body: lockedBody, headers: headers));
          final failure = (await login() as Error<AuthTokens>).failure;
          expect(failure, isA<RateLimitedFailure>());
          return failure as RateLimitedFailure;
        }

        test('sale con el texto propio y la espera de la cabecera', () async {
          final failure = await locked(
            headers: {
              'retry-after': ['240'],
            },
          );

          expect(failure.message, SignInLockoutCodes.message);
          expect(failure.code, 'USER_ACCOUNT_LOCKED');
          expect(failure.captchaRequired, isFalse);
          expect(failure.retryAfter, const Duration(seconds: 240));
        });

        test('sin una espera legible, usa la de 5 minutos', () async {
          final failure = await locked();

          expect(failure.retryAfter, SignInLockoutCodes.fallback);
          expect(SignInLockoutCodes.fallback, const Duration(minutes: 5));
        });
      });

      test('409 WHITELIST_NOT_INVITED sale con el texto propio', () async {
        // El texto real del servicio, en «usted» y con «ambiente».
        final failure = await failWith(
          409,
          'WHITELIST_NOT_INVITED',
          'No está autorizado para usar el ambiente. Espere la invitación.',
        );

        expect(failure, isA<UnknownFailure>());
        expect(failure.message, AuthRepositoryImpl.notInvitedMessage);
        expect(failure.code, AuthRepositoryImpl.notInvitedCode);
      });

      test('403 TAXPAYER_SITUATION_BLOCKED no es de credenciales '
          '(APLICACION-85)', () async {
        // El texto real del servicio, en «usted».
        final failure = await failWith(
          403,
          SituationBlocked.code,
          'No puede ingresar con esta cuenta. Para más información, '
          'comuníquese con el SENIAT.',
        );

        expect(failure, isA<UnauthorizedFailure>());
        expect(failure.code, SituationBlocked.code);
        expect(failure.message, SituationBlocked.message);
        expect(
          failure.message,
          isNot(AuthRepositoryImpl.wrongCredentialsMessage),
        );
      });

      test('uno que la app no conoce sale con el texto del servicio', () async {
        const message = 'Algo que la app todavía no conoce.';
        final failure = await failWith(409, 'SOME_FUTURE_CODE', message);

        expect(failure.message, message);
        expect(failure.code, 'SOME_FUTURE_CODE');
      });

      test('el 403 de tipo de cuenta no es una clave errada', () async {
        const message = 'Su tipo de cuenta no está habilitado.';
        final failure = await failWith(
          403,
          'USER_ACCOUNT_TYPE_NOT_ENABLED',
          message,
        );

        expect(failure.message, message);
      });
    });

    test('un error de conexion se convierte en NetworkFailure', () async {
      stubSignIn(
        DioException(
          requestOptions: RequestOptions(path: '/api/auth/signin'),
          type: DioExceptionType.connectionError,
        ),
      );

      final result = await login();

      expect((result as Error<AuthTokens>).failure, isA<NetworkFailure>());
    });

    test('un cambio de contrato no crashea la app', () async {
      // Si el backend renombra un campo, el fromJson lanza TypeError, que no es
      // DioException. Sin el catch de Object eso seria un crash.
      stubSignIn(TypeError());

      final result = await login();

      expect((result as Error<AuthTokens>).failure, isA<UnknownFailure>());
    });
  });

  group('AuthRepositoryImpl.login con captcha por riesgo (2026-11-23)', () {
    Future<Failure> failWith(
      Map<String, Object?> body, {
      int status = 400,
    }) async {
      stubSignIn(_httpError(status, body: body));
      return (await login() as Error<AuthTokens>).failure;
    }

    test('sin captcha, el token no viaja en el cuerpo', () {
      final json = const SignInRequestDto(
        user: 'jperez',
        password: 'x',
      ).toJson();

      expect(json.containsKey('captchaToken'), isFalse);
      expect(json['channel'], SignInRequestDto.mobileChannel);
    });

    test('la clave incorrecta conserva captchaRequired', () async {
      final failure = await failWith({
        'message': 'Clave incorrecta, verifique e intente de nuevo.',
        'status': 400,
        'code': 'USER_INCORRECT_PASSWORD',
        'captchaRequired': true,
      });

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, AuthRepositoryImpl.wrongCredentialsMessage);
      expect(failure.captchaRequired, isTrue);
    });

    test('un captcha invalido conserva captchaRequired', () async {
      final failure = await failWith({
        'message': 'captcha invalido',
        'status': 400,
        'code': 'INVALID_CAPTCHA',
        'captchaRequired': true,
      });

      expect(failure, isA<ValidationFailure>());
      expect(failure.captchaRequired, isTrue);
    });

    test('CAPTCHA_REQUIRED va al campo del captcha, con el texto de la '
        'app', () async {
      final failure = await failWith({
        'message': 'Por seguridad, debe completar el captcha para continuar.',
        'status': 400,
        'code': 'CAPTCHA_REQUIRED',
        'captchaRequired': true,
      });

      expect(failure, isA<ValidationFailure>());
      expect(failure.code, RiskCaptcha.requiredCode);
      expect(failure.captchaRequired, isTrue);
      expect(failure.message, RiskCaptcha.requiredMessage);
      expect(
        (failure as ValidationFailure).fieldErrors['captcha'],
        [RiskCaptcha.requiredMessage],
      );
    });

    test('CAPTCHA_RISK_UNAVAILABLE dice que reintente, y guarda el '
        'token', () async {
      final failure = await failWith(status: 503, {
        'message': 'No se pudo verificar la seguridad de su solicitud.',
        'status': 503,
        'code': 'CAPTCHA_RISK_UNAVAILABLE',
      });

      expect(failure, isA<ServerFailure>());
      expect(failure.message, RiskCaptcha.riskUnavailableMessage);
      expect(failure.captchaRequired, isFalse);
      expect(RiskCaptcha.keepsToken(failure), isTrue);
    });
  });

  group('AuthRepositoryImpl.currentUser', () {
    test('mapea el DTO a la entity', () async {
      when(() => remote.me()).thenAnswer(
        (_) async => const MeResponseDto(
          userId: 9,
          username: 'v1111111111',
          roles: ['CONTRIBUYENTE'],
        ),
      );

      final user = (await repository.currentUser() as Success<User>).value;

      expect(user.id, 9);
      expect(user.username, 'v1111111111');
      expect(user.roles, [UserRole.contribuyente]);
    });

    test('un rol que la app no conoce no impide entrar', () async {
      // Agregar un rol del lado del servidor no puede dejar afuera a alguien
      // cuyo token es perfectamente valido.
      when(() => remote.me()).thenAnswer(
        (_) async => const MeResponseDto(
          userId: 9,
          username: 'v1111111111',
          roles: ['CONTRIBUYENTE', 'ROL_QUE_NO_EXISTE'],
        ),
      );

      final user = (await repository.currentUser() as Success<User>).value;

      expect(user.roles, [UserRole.contribuyente, UserRole.unknown]);
    });

    test('un 500 se convierte en ServerFailure con su status', () async {
      when(() => remote.me()).thenThrow(_httpError(503));

      final failure = (await repository.currentUser() as Error<User>).failure;

      expect(failure, isA<ServerFailure>());
      expect((failure as ServerFailure).statusCode, 503);
    });
  });

  group('AuthRepositoryImpl switch', () {
    test('switchTo manda el RIF crudo y devuelve los tokens', () async {
      when(
        () => remote.switchSession(any()),
      ).thenAnswer((_) async => const SignInResponseDto(token: 'jwt-e'));

      final result = await repository.switchTo('j-40108440-0');

      expect(result.valueOrNull?.accessToken, 'jwt-e');
      verify(() => remote.switchSession('J401084400')).called(1);
    });

    test('switchTo conserva el mensaje del 403 del backend', () async {
      when(() => remote.switchSession(any())).thenThrow(
        _httpError(
          403,
          body: {
            'message': 'La empresa seleccionada no está asociada a su usuario.',
            'status': 403,
          },
        ),
      );

      final failure = (await repository.switchTo('J1')).failureOrNull;

      expect(
        failure?.message,
        'La empresa seleccionada no está asociada a su usuario.',
      );
    });

    test('back devuelve los tokens', () async {
      when(
        () => remote.restoreSession(),
      ).thenAnswer((_) async => const SignInResponseDto(token: 'jwt-p'));

      expect((await repository.back()).valueOrNull?.accessToken, 'jwt-p');
    });

    test('userFor pide /me con el token dado', () async {
      when(
        () => remote.meWith(any()),
      ).thenAnswer((_) async => MeResponseDto.fromJson(switchedMeJson));

      final user = await repository.userFor(
        const AuthTokens(accessToken: 'jwt-e'),
      );

      expect(user.valueOrNull?.links.isSwitched, isTrue);
      verify(() => remote.meWith('jwt-e')).called(1);
    });

    test('userFor deja un resumen de /me sin datos personales', () async {
      final messages = <String>[];
      final previousDebugPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) => messages.add(message ?? '');
      addTearDown(() => debugPrint = previousDebugPrint);
      when(() => remote.meWith(any())).thenAnswer(
        (_) async => const MeResponseDto(
          userId: 42,
          username: 'usuario-secreto',
          roles: ['CONTRIBUYENTE'],
          userRif: 'V123456789',
          nombreCompleto: 'NOMBRE PRIVADO',
          personalidad: '1',
          tipoContribuyente: '00',
          empresas: [EmpresaDto(rifRelacion: 'J123456789')],
          origen: 7,
          origenUsername: 'origen-secreto',
          onboarding: false,
        ),
      );

      await repository.userFor(
        const AuthTokens(accessToken: 'jwt-secret'),
      );

      expect(
        messages,
        contains(
          '[auth.login] GET /api/auth/me respuesta: '
          'roles=[CONTRIBUYENTE], taxpayer=true, personhood=1, regime=00, '
          'companies=1, switched=true, onboarding=false',
        ),
      );
      final output = messages.join('\n');
      expect(output, isNot(contains('usuario-secreto')));
      expect(output, isNot(contains('V123456789')));
      expect(output, isNot(contains('NOMBRE PRIVADO')));
      expect(output, isNot(contains('jwt-secret')));
    });
  });

  group('AuthRepositoryImpl.hasActiveSession', () {
    void stubSessionActive(Object error) =>
        when(() => remote.sessionActive(any())).thenThrow(error);

    test('devuelve lo que dice el servicio, con el usuario tal cual', () async {
      when(() => remote.sessionActive('MSalas1985')).thenAnswer(
        (_) async => const SessionActiveResponseDto(active: true),
      );
      when(() => remote.sessionActive('otro')).thenAnswer(
        (_) async => const SessionActiveResponseDto(active: false),
      );

      expect(
        await repository.hasActiveSession('MSalas1985'),
        isA<Success<bool>>().having((s) => s.value, 'value', isTrue),
      );
      expect(
        await repository.hasActiveSession('otro'),
        isA<Success<bool>>().having((s) => s.value, 'value', isFalse),
      );
    });

    test('el 503 de Redis es un Error con su code, no un false', () async {
      stubSessionActive(
        _httpError(
          503,
          body: {
            'message':
                'No se pudo verificar la sesión. Intente de nuevo en unos '
                'minutos.',
            'status': 503,
            'error': 'Servicio no disponible',
            'code': 'SESSION_STORE_UNAVAILABLE',
          },
        ),
      );

      final result = await repository.hasActiveSession('msalas1985');

      expect(
        result,
        isA<Error<bool>>().having(
          (e) => e.failure.code,
          'code',
          'SESSION_STORE_UNAVAILABLE',
        ),
      );
    });

    test('el 404 del gateway sin la ruta es un Error', () async {
      stubSessionActive(_httpError(404));

      expect(
        await repository.hasActiveSession('msalas1985'),
        isA<Error<bool>>(),
      );
    });

    test('un error de conexion es NetworkFailure', () async {
      stubSessionActive(
        DioException(
          requestOptions: RequestOptions(path: '/api/auth/session/active'),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(
        await repository.hasActiveSession('msalas1985'),
        isA<Error<bool>>().having(
          (e) => e.failure,
          'failure',
          isA<NetworkFailure>(),
        ),
      );
    });

    test('un cambio de contrato no crashea la app', () async {
      stubSessionActive(TypeError());

      expect(
        await repository.hasActiveSession('msalas1985'),
        isA<Error<bool>>().having(
          (e) => e.failure,
          'failure',
          isA<UnknownFailure>(),
        ),
      );
    });
  });

  test('signin siempre declara el canal de la app', () {
    expect(
      const SignInRequestDto(
        user: 'V123456783',
        password: 'clave',
        captchaToken: 'cap-1',
      ).toJson(),
      {
        'user': 'V123456783',
        'password': 'clave',
        'captchaToken': 'cap-1',
        'channel': 'MOBILE',
      },
    );
  });
}
