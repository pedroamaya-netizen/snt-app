import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/profile/data/active_sessions_api.dart';
import 'package:seniat/features/profile/data/active_sessions_repository_impl.dart';
import 'package:seniat/features/profile/domain/entities/active_session.dart';

class _MockApi extends Mock implements ActiveSessionsApi {}

DioException _status(int statusCode, Map<String, Object?> body) {
  final request = RequestOptions(path: '/api/auth/sessions');
  return DioException(
    requestOptions: request,
    response: Response(
      requestOptions: request,
      statusCode: statusCode,
      data: body,
    ),
    type: DioExceptionType.badResponse,
  );
}

/// Los ejemplos de `docs/sessions-devices-mobile.md`, tal cual.
const List<Map<String, Object?>> _sessions = [
  {
    'sid': '3f1c2b8e-6a4d-4e0b-9c2f-7d1e5a9b4c21',
    'channel': 'WEB_CONTRIBUYENTE',
    'current': false,
    'device': null,
    'signedInAt': '2026-11-25T08:12:40.511-04:00',
    'pendingRecognition': false,
  },
  {
    'sid': '9b7e4d2a-1c3f-4a5b-8e6d-2f0a1b3c4d5e',
    'channel': 'MOBILE',
    'current': true,
    'device': {'name': 'Pixel 8', 'os': 'Android 15', 'appVersion': '2.4.0'},
    'signedInAt': '2026-11-25T10:02:31.204-04:00',
    'pendingRecognition': true,
  },
];

const List<Map<String, Object?>> _notices = [
  {
    'sid': '9b7e4d2a-1c3f-4a5b-8e6d-2f0a1b3c4d5e',
    'device': {'name': 'Pixel 8', 'os': 'Android 15', 'appVersion': '2.4.0'},
    'channel': 'MOBILE',
    'signedInAt': '2026-11-25T10:02:31.204-04:00',
    'sessionActive': true,
  },
  {
    'sid': '5d2e8c1a-7b4f-4c3d-9e2a-1f0b3c4d5e6f',
    'device': {'name': 'Moto G', 'os': 'Android 14', 'appVersion': null},
    'channel': 'MOBILE',
    'signedInAt': '2026-11-20T18:40:05.017-04:00',
    'sessionActive': false,
  },
];

void main() {
  late _MockApi api;
  late ApiActiveSessionsRepository repository;

  setUp(() {
    api = _MockApi();
    repository = ApiActiveSessionsRepository(api);
  });

  group('sessions', () {
    test('lee el ejemplo publicado', () async {
      when(api.sessions).thenAnswer((_) async => _sessions);

      final sessions =
          (await repository.sessions() as Success<List<ActiveSession>>).value;

      expect(sessions, hasLength(2));
      expect(sessions.first.channel, SessionChannel.webTaxpayer);
      expect(sessions.first.device, isNull);
      expect(sessions.first.current, isFalse);
      expect(
        sessions.first.signedInAt,
        DateTime.utc(2026, 11, 25, 12, 12, 40, 511).toLocal(),
      );
      expect(sessions.last.current, isTrue);
      expect(sessions.last.pendingRecognition, isTrue);
      expect(
        sessions.last.device,
        const SessionDevice(
          name: 'Pixel 8',
          os: 'Android 15',
          appVersion: '2.4.0',
        ),
      );
    });

    test('tolera un canal nuevo y una fecha nula', () async {
      when(api.sessions).thenAnswer(
        (_) async => [
          {'sid': 's1', 'channel': 'KIOSKO', 'current': true},
        ],
      );

      final session =
          (await repository.sessions() as Success<List<ActiveSession>>)
              .value
              .single;

      expect(session.channel, SessionChannel.unknown);
      expect(session.signedInAt, isNull);
      expect(session.pendingRecognition, isFalse);
    });

    test('una sesión sin sid es un error de contrato', () async {
      when(api.sessions).thenAnswer(
        (_) async => [
          {'channel': 'MOBILE', 'current': true},
        ],
      );

      expect(
        (await repository.sessions()).failureOrNull,
        isA<UnknownFailure>(),
      );
    });

    test('el 503 trae el texto del servicio', () async {
      when(api.sessions).thenThrow(
        _status(503, {
          'message':
              'No se pudo verificar la sesión. Intente de nuevo en unos '
              'minutos.',
          'status': 503,
          'code': 'SESSION_STORE_UNAVAILABLE',
        }),
      );

      final failure = (await repository.sessions()).failureOrNull;

      expect(failure, isA<ServerFailure>());
      expect(failure?.code, 'SESSION_STORE_UNAVAILABLE');
    });
  });

  group('notices', () {
    test('lee el ejemplo publicado, también la sesión ya cerrada', () async {
      when(api.notices).thenAnswer((_) async => _notices);

      final notices =
          (await repository.notices() as Success<List<SessionNotice>>).value;

      expect(notices, hasLength(2));
      expect(notices.first.sessionActive, isTrue);
      expect(notices.last.sessionActive, isFalse);
      expect(notices.last.device.appVersion, isNull);
      expect(notices.last.device.name, 'Moto G');
    });

    test('un aviso sin dispositivo es un error de contrato', () async {
      when(api.notices).thenAnswer(
        (_) async => [
          {'sid': 's1', 'channel': 'MOBILE', 'device': null},
        ],
      );

      expect((await repository.notices()).failureOrNull, isA<UnknownFailure>());
    });

    test('lista vacía', () async {
      when(api.notices).thenAnswer((_) async => <Object>[]);

      expect(
        (await repository.notices() as Success<List<SessionNotice>>).value,
        isEmpty,
      );
    });
  });

  test('cerrar una sesión que ya no estaba es NotFoundFailure', () async {
    when(() => api.close('s1')).thenThrow(
      _status(404, {
        'message': 'No se encontró la sesión indicada.',
        'status': 404,
        'code': 'SESSION_NOT_FOUND',
      }),
    );

    expect(
      (await repository.close('s1')).failureOrNull,
      isA<NotFoundFailure>(),
    );
  });

  test('responder manda recognized en el cuerpo', () async {
    when(() => api.recognize(any(), any())).thenAnswer((_) async {});

    final result = await repository.recognize('s1', recognized: false);

    expect(result, isA<Success<void>>());
    verify(() => api.recognize('s1', {'recognized': false})).called(1);
  });
}
