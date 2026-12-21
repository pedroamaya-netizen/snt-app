import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/situation_blocked.dart';
import 'package:seniat/core/session/session_end.dart';

DioException _exception(
  DioExceptionType type, {
  int? statusCode,
  Object? data,
  Object? error,
  Map<String, List<String>>? headers,
}) {
  final options = RequestOptions(path: '/whatever');
  return DioException(
    requestOptions: options,
    type: type,
    error: error,
    response: statusCode == null
        ? null
        : Response<dynamic>(
            requestOptions: options,
            statusCode: statusCode,
            data: data,
            headers: headers == null ? null : Headers.fromMap(headers),
          ),
  );
}

void main() {
  group('mapDioException', () {
    test('los timeouts son NetworkFailure', () {
      const timeouts = [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ];

      for (final type in timeouts) {
        expect(
          mapDioException(_exception(type)),
          isA<NetworkFailure>(),
          reason: 'type $type deberia mapear a NetworkFailure',
        );
      }
    });

    test('connectionError y badCertificate son NetworkFailure', () {
      expect(
        mapDioException(_exception(DioExceptionType.connectionError)),
        isA<NetworkFailure>(),
      );
      expect(
        mapDioException(_exception(DioExceptionType.badCertificate)),
        isA<NetworkFailure>(),
      );
    });

    test('un SocketException sin clasificar es NetworkFailure', () {
      expect(
        mapDioException(
          _exception(
            DioExceptionType.unknown,
            error: const SocketException('sin ruta al host'),
          ),
        ),
        isA<NetworkFailure>(),
      );
    });

    test('unknown sin causa de red es UnknownFailure', () {
      expect(
        mapDioException(
          _exception(DioExceptionType.unknown, error: 'algo raro'),
        ),
        isA<UnknownFailure>(),
      );
    });

    test('401 y 403 son UnauthorizedFailure', () {
      for (final status in [401, 403]) {
        expect(
          mapDioException(
            _exception(DioExceptionType.badResponse, statusCode: status),
          ),
          isA<UnauthorizedFailure>(),
          reason: '$status deberia mapear a UnauthorizedFailure',
        );
      }
    });

    test('500, 502 y 503 son ServerFailure y conservan el status', () {
      for (final status in [500, 502, 503]) {
        final failure = mapDioException(
          _exception(DioExceptionType.badResponse, statusCode: status),
        );

        expect(failure, isA<ServerFailure>());
        expect((failure as ServerFailure).statusCode, status);
      }
    });

    test('un 5xx guarda el message del servicio aparte, no en message', () {
      // El 503 del carrusel de Inicio trae un texto para el usuario; un 500
      // podria traer uno tecnico. Por eso no reemplaza al generico.
      final failure = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 503,
          data: {'message': 'Intente de nuevo en unos minutos.'},
        ),
      ) as ServerFailure;

      expect(failure.serverMessage, 'Intente de nuevo en unos minutos.');
      expect(failure.message, isNot(contains('unos minutos')));
    });

    test('un 5xx sin message o con problem+json no tiene serverMessage', () {
      for (final data in <Object?>[
        null,
        '<html>Bad Gateway</html>',
        {'title': 'Error', 'detail': 'Detalle interno', 'status': 502},
      ]) {
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: 502,
            data: data,
          ),
        ) as ServerFailure;

        expect(failure.serverMessage, isNull, reason: '$data');
      }
    });

    test('404 es NotFoundFailure, con el mensaje del servicio', () {
      // Abrir la sesion de onboarding responde 404 cuando la cedula no paso
      // por SAIME: tiene que distinguirse de un error cualquiera.
      final failure = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 404,
          data: {'message': 'No encontrado', 'status': 404},
        ),
      );

      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'No encontrado');
    });

    test('el code del cuerpo viaja en el failure, en cualquier estado', () {
      for (final (status, code) in [
        (400, 'USER_INCORRECT_PASSWORD'),
        (403, 'USER_ACCOUNT_TYPE_NOT_ENABLED'),
        (404, 'TAXPAYER_NOT_IN_REGISTRY'),
        (409, 'SESSION_ALREADY_ACTIVE'),
        (422, 'BOARD_REGISTRY_INCOMPLETE'),
        (429, 'TOO_MANY_ATTEMPTS'),
        (500, 'INTERNAL_ERROR'),
      ]) {
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: status,
            data: {'message': 'x', 'status': status, 'code': code},
          ),
        );

        expect(failure.code, code, reason: '$status');
      }
    });

    test('sin code, o con problem+json, code es null', () {
      final plain = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 400,
          data: {'message': 'x', 'status': 400},
        ),
      );
      final problem = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 401,
          data: {
            'type': 'https://seniat.gob.ve/problems/authentication-required',
            'title': 'Autenticación requerida',
            'status': 401,
          },
        ),
      );

      expect(plain.code, isNull);
      expect(problem.code, isNull);
    });

    group('situacion del contribuyente bloqueada (APLICACION-85)', () {
      test('el problem+json de la pasarela llega como '
          'TAXPAYER_SITUATION_BLOCKED, con el texto de la app', () {
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: 401,
            data: {
              'type': SituationBlocked.problemType,
              'title': 'Acceso no permitido',
              'status': 401,
              'detail': 'No puede operar con esta cuenta.',
            },
          ),
        );

        expect(failure, isA<UnauthorizedFailure>());
        expect(failure.code, SituationBlocked.code);
        expect(failure.message, SituationBlocked.message);
      });

      test('el code de auth-service, en 401 y en 403, usa el texto de la '
          'app y no el del servidor', () {
        for (final status in [401, 403]) {
          final failure = mapDioException(
            _exception(
              DioExceptionType.badResponse,
              statusCode: status,
              data: {
                'message': 'No puede ingresar con esta cuenta.',
                'status': status,
                'code': SituationBlocked.code,
              },
            ),
          );

          expect(failure, isA<UnauthorizedFailure>(), reason: '$status');
          expect(failure.code, SituationBlocked.code, reason: '$status');
          expect(failure.message, SituationBlocked.message, reason: '$status');
        }
      });

      test('el texto es el mismo del aviso de cierre', () {
        const end = SessionEnd.accessRestricted;
        expect(SituationBlocked.message, '${end.title}. ${end.message}');
      });
    });

    test('404 sin cuerpo usa el mensaje por defecto', () {
      final failure = mapDioException(
        _exception(DioExceptionType.badResponse, statusCode: 404),
      );

      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, isNotEmpty);
    });

    test('429 es RateLimitedFailure, con el mensaje del servicio', () {
      final failure = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 429,
          data: {
            'message': 'Espere un momento antes de solicitar otro código.',
          },
        ),
      );

      expect(failure, isA<RateLimitedFailure>());
      expect(failure.message, contains('Espere un momento'));
    });

    group('423 bloqueo de signin', () {
      const lockedBody = {
        'message':
            'Su cuenta está bloqueada temporalmente. Intente nuevamente en 5 '
            'minutos.',
        'status': 423,
        'error': 'Recurso bloqueado',
        'code': 'USER_ACCOUNT_LOCKED',
      };

      RateLimitedFailure locked({
        Map<String, List<String>>? headers,
        Map<String, Object?> extra = const {},
        int statusCode = 423,
      }) {
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: statusCode,
            data: {...lockedBody, ...extra},
            headers: headers,
          ),
        );
        expect(failure, isA<RateLimitedFailure>());
        return failure as RateLimitedFailure;
      }

      String inSeconds(int seconds) => DateTime.now()
          .add(Duration(seconds: seconds))
          .toUtc()
          .toIso8601String();

      test('con retry-after: 300 trae el code y la espera de la cabecera', () {
        final failure = locked(
          headers: {
            'retry-after': ['300'],
          },
        );

        expect(failure.code, 'USER_ACCOUNT_LOCKED');
        expect(failure.retryAfter, const Duration(seconds: 300));
      });

      test('sin cabecera usa retryAvailableAt', () {
        final failure = locked(extra: {'retryAvailableAt': inSeconds(120)});

        expect(
          failure.retryAfter!.inSeconds,
          inInclusiveRange(118, 120),
        );
      });

      test('un retry-after invalido cae a retryAvailableAt', () {
        for (final header in const [
          '0',
          '-5',
          'abc',
          'Wed, 21 Oct 2026 07:28:00 GMT',
        ]) {
          final failure = locked(
            headers: {
              'retry-after': [header],
            },
            extra: {'retryAvailableAt': inSeconds(120)},
          );

          expect(
            failure.retryAfter?.inSeconds,
            inInclusiveRange(118, 120),
            reason: header,
          );
        }
      });

      test('retryAvailableAt pasado o ilegible y sin cabecera da null', () {
        for (final value in [inSeconds(-60), 'mañana', 42]) {
          final failure = locked(extra: {'retryAvailableAt': value});

          expect(failure.retryAfter, isNull, reason: '$value');
        }
      });

      test('el 429 tambien lee retry-after', () {
        final failure = locked(
          statusCode: 429,
          headers: {
            'retry-after': ['60'],
          },
        );

        expect(failure.retryAfter, const Duration(seconds: 60));
      });
    });

    test(
      'el cuerpo por defecto de Spring (@Valid) usa el mensaje generico',
      () {
        // Sin `message`: es el body que Spring arma cuando falla `@Valid`.
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: 400,
            data: {
              'timestamp': '2026-10-16T13:42:10.123+00:00',
              'status': 400,
              'error': 'Bad Request',
              'path': '/api/onboarding/contacts/otp/validate',
            },
          ),
        );

        expect(failure, isA<ValidationFailure>());
        expect(failure.message, 'Revisa los datos ingresados.');
      },
    );

    group('errores de validacion', () {
      test('422 extrae message y details por campo', () {
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: 422,
            data: <String, dynamic>{
              'code': 'VALIDATION_ERROR',
              'message': 'Datos invalidos',
              'details': <String, dynamic>{
                'email': ['ya esta en uso', 'formato invalido'],
                'password': ['muy corta'],
              },
            },
          ),
        );

        expect(failure, isA<ValidationFailure>());
        final validation = failure as ValidationFailure;
        expect(validation.message, 'Datos invalidos');
        expect(validation.fieldErrors['email'], [
          'ya esta en uso',
          'formato invalido',
        ]);
        expect(validation.fieldErrors['password'], ['muy corta']);
      });

      test('acepta un detail que viene como string suelto', () {
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: 400,
            data: <String, dynamic>{
              'details': <String, dynamic>{'email': 'invalido'},
            },
          ),
        ) as ValidationFailure;

        expect(failure.fieldErrors['email'], ['invalido']);
      });

      test('no explota si el body no tiene la forma esperada', () {
        // Un proxy puede devolver HTML, o el backend texto plano. El mapper
        // tiene que degradar a los mensajes por defecto, no lanzar.
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: 422,
            data: '<html>Bad Request</html>',
          ),
        ) as ValidationFailure;

        expect(failure.fieldErrors, isEmpty);
        expect(failure.message, 'Revisa los datos ingresados.');
      });
    });

    test('badResponse sin status es UnknownFailure', () {
      expect(
        mapDioException(_exception(DioExceptionType.badResponse)),
        isA<UnknownFailure>(),
      );
    });

    test('cancel es UnknownFailure', () {
      expect(
        mapDioException(_exception(DioExceptionType.cancel)),
        isA<UnknownFailure>(),
      );
    });

    test('remainingAttempts del codigo, solo si es un entero', () {
      for (final (value, expected) in const [
        (2, 2),
        (0, 0),
        ('2', null),
        (null, null),
      ]) {
        final failure = mapDioException(
          _exception(
            DioExceptionType.badResponse,
            statusCode: 400,
            data: {'message': 'x', 'remainingAttempts': value},
          ),
        );

        expect(
          (failure as ValidationFailure).remainingAttempts,
          expected,
          reason: '$value',
        );
      }
    });

    group('captchaRequired (captcha por riesgo, 2026-11-23)', () {
      test('se conserva en cualquier error que lo traiga', () {
        for (final status in const [400, 404, 429, 503]) {
          final failure = mapDioException(
            _exception(
              DioExceptionType.badResponse,
              statusCode: status,
              data: {
                'message': 'Algo',
                'code': 'ALGO',
                'captchaRequired': true,
              },
            ),
          );

          expect(failure.captchaRequired, isTrue, reason: '$status');
        }
      });

      test('falta, viene en false o no es booleano: no se pide', () {
        for (final data in const <Object?>[
          {'message': 'Algo'},
          {'message': 'Algo', 'captchaRequired': false},
          {'message': 'Algo', 'captchaRequired': 'true'},
          '<html>',
          null,
        ]) {
          final failure = mapDioException(
            _exception(
              DioExceptionType.badResponse,
              statusCode: 400,
              data: data,
            ),
          );

          expect(failure.captchaRequired, isFalse, reason: '$data');
        }
      });
    });
  });
}
