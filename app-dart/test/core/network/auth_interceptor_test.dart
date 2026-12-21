import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/situation_blocked.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_expiry.dart';
import 'package:seniat/core/session/token_store.dart';

import '../../support/in_memory_secure_storage.dart';

/// Adaptador que responde 200 solo al token [validToken] y 401 a cualquier
/// otro. Registra el token y el path de cada request.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({required this.validToken});

  String validToken;

  /// Corre con la request ya en el servidor, antes de responder: sirve para
  /// cambiar el token guardado mientras la request esta en vuelo.
  Future<void> Function()? beforeResponse;

  /// Tokens con que llego cada request, en orden.
  final List<String?> sentTokens = [];

  /// Paths de cada request, en orden.
  final List<String> paths = [];

  /// Cabeceras que se agregan a una respuesta autorizada, como el tiempo
  /// restante de la sesion.
  Map<String, String> sessionHeaders = {};

  /// Estado de una respuesta autorizada (200 si no se fija).
  int authorizedStatus = 200;

  /// Cuerpo del 401 por path, en lugar del generico.
  Map<String, String> unauthorizedBodies = {};

  /// Demora antes de responder, por path: ordena las respuestas de
  /// requests concurrentes.
  Map<String, Duration> delays = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sentTokens.add(options.headers['Authorization'] as String?);
    paths.add(options.path);
    final hook = beforeResponse;
    if (hook != null) {
      beforeResponse = null;
      await hook();
    }
    if (delays[options.path] case final delay?) {
      await Future<void>.delayed(delay);
    }
    final authorized = options.headers['Authorization'] == 'Bearer $validToken';

    return ResponseBody.fromString(
      authorized
          ? '{"ok":true}'
          : unauthorizedBodies[options.path] ?? '{"code":"UNAUTHORIZED"}',
      authorized ? authorizedStatus : 401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        // Un 401 no trae el tiempo restante: no hay sesion viva.
        if (authorized)
          for (final MapEntry(:key, :value) in sessionHeaders.entries)
            key: [value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Matcher get _is401 => throwsA(
  isA<DioException>().having(
    (e) => e.response?.statusCode,
    'statusCode',
    401,
  ),
);

void main() {
  late InMemorySecureStorage storage;
  late TokenStore tokenStore;
  late SessionController session;
  late int revokes;

  setUp(() async {
    storage = InMemorySecureStorage();
    tokenStore = TokenStore(storage);
    revokes = 0;
    session = SessionController(
      tokenStore,
      revoker: (_) async {
        revokes++;
        // Demora para que los 401 concurrentes se solapen con el cierre.
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return true;
      },
    );
    await session.onAuthenticated(const AuthTokens(accessToken: 'viejo'));
  });

  Dio buildClient(_FakeAdapter adapter, {SessionExpiry? expiry}) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthInterceptor(
        tokenStore: tokenStore,
        sessionController: session,
        retryClient: dio,
        sessionExpiry: expiry,
      ),
    );
    return dio;
  }

  group('AuthInterceptor', () {
    test('agrega el header Authorization cuando hay token', () async {
      final adapter = _FakeAdapter(validToken: 'viejo');

      final response = await buildClient(adapter).get<dynamic>('/me');

      expect(response.statusCode, 200);
      expect(adapter.sentTokens, ['Bearer viejo']);
    });

    test('skipAuth no lleva Authorization y su 401 no cierra', () async {
      final adapter = _FakeAdapter(validToken: '<<ninguno>>');

      await expectLater(
        buildClient(adapter).post<dynamic>(
          '/auth/login',
          options: Options(extra: {AuthInterceptor.skipAuthFlag: true}),
        ),
        _is401,
      );

      expect(adapter.sentTokens, [null]);
      expect(session.status, SessionStatus.authenticated);
    });

    test('un 401 cierra la sesion sin pedir ningun refresh', () async {
      final adapter = _FakeAdapter(validToken: 'otro');

      await expectLater(buildClient(adapter).get<dynamic>('/me'), _is401);

      expect(adapter.paths, ['/me'], reason: 'ni refresh ni reintento');
      expect(session.status, SessionStatus.unauthenticated);
      expect(await tokenStore.read(), isNull);
      expect(revokes, 1);
    });

    test('un 401 generico deja «terminó»', () async {
      await expectLater(
        buildClient(_FakeAdapter(validToken: 'otro')).get<dynamic>('/me'),
        _is401,
      );

      expect(session.lastEnd, SessionEnd.ended);
    });

    group('situacion del contribuyente bloqueada (APLICACION-85)', () {
      const gatewayBody =
          '{"type":"${SituationBlocked.problemType}",'
          '"title":"Acceso no permitido","status":401}';
      const serviceBody =
          '{"code":"${SituationBlocked.code}","status":401,'
          '"message":"No puede ingresar con esta cuenta."}';

      test('el 401 de la pasarela cierra con accessRestricted', () async {
        final adapter = _FakeAdapter(validToken: 'otro')
          ..unauthorizedBodies = {'/datos': gatewayBody};

        await expectLater(buildClient(adapter).get<dynamic>('/datos'), _is401);

        expect(session.status, SessionStatus.unauthenticated);
        expect(session.lastEnd, SessionEnd.accessRestricted);
        expect(revokes, 1);
      });

      test('el 401 de auth-service con su code tambien', () async {
        final adapter = _FakeAdapter(validToken: 'otro')
          ..unauthorizedBodies = {'/api/auth/me': serviceBody};

        await expectLater(
          buildClient(adapter).get<dynamic>('/api/auth/me'),
          _is401,
        );

        expect(session.lastEnd, SessionEnd.accessRestricted);
      });

      test(
        'no reintenta con el token guardado: la sesion ya no sirve',
        () async {
          final adapter = _FakeAdapter(validToken: 'nuevo')
            ..unauthorizedBodies = {'/datos': gatewayBody}
            ..beforeResponse = () =>
                tokenStore.save(const AuthTokens(accessToken: 'nuevo'));

          await expectLater(
            buildClient(adapter).get<dynamic>('/datos'),
            _is401,
          );

          expect(adapter.sentTokens, ['Bearer viejo']);
          expect(session.status, SessionStatus.unauthenticated);
          expect(session.lastEnd, SessionEnd.accessRestricted);
        },
      );

      test(
        'gana aunque antes llegue el 401 generico de otra request',
        () async {
          // Solo la peticion que corta la sesion trae el type; las vecinas
          // reciben authentication-required y pueden llegar primero.
          final adapter = _FakeAdapter(validToken: 'otro')
            ..unauthorizedBodies = {'/b': gatewayBody}
            ..delays = {'/b': const Duration(milliseconds: 5)};
          final dio = buildClient(adapter);

          await Future.wait([
            for (final path in ['/a', '/b'])
              dio.get<dynamic>(path).then<void>((_) {}, onError: (_) {}),
          ]);

          expect(revokes, 1, reason: 'el cierre se comparte');
          expect(session.lastEnd, SessionEnd.accessRestricted);
        },
      );
    });

    test('cinco 401 a la vez cierran la sesion una sola vez', () async {
      final dio = buildClient(_FakeAdapter(validToken: 'otro'));

      final results = await Future.wait([
        for (final path in ['/a', '/b', '/c', '/d', '/e'])
          dio
              .get<dynamic>(path)
              .then<int?>((r) => r.statusCode)
              .catchError(
                (Object e) => (e as DioException).response?.statusCode,
              ),
      ]);

      expect(results, everyElement(401));
      expect(revokes, 1, reason: 'el cierre se comparte');
      expect(session.status, SessionStatus.unauthenticated);
    });

    test('un 401 con un token reemplazado reintenta con el guardado', () async {
      final adapter = _FakeAdapter(validToken: 'nuevo')
        // Un login o una rotacion cambia el token con la request en vuelo.
        ..beforeResponse = () =>
            tokenStore.save(const AuthTokens(accessToken: 'nuevo'));

      final response = await buildClient(adapter).get<dynamic>('/datos');

      expect(response.statusCode, 200);
      expect(adapter.sentTokens, ['Bearer viejo', 'Bearer nuevo']);
      expect(session.status, SessionStatus.authenticated);
      expect(revokes, 0);
    });

    test('si el reintento tambien da 401, cierra sin bucle', () async {
      final adapter = _FakeAdapter(validToken: '<<nunca-valido>>')
        ..beforeResponse = () =>
            tokenStore.save(const AuthTokens(accessToken: 'nuevo'));

      await expectLater(buildClient(adapter).get<dynamic>('/datos'), _is401);

      expect(adapter.sentTokens, ['Bearer viejo', 'Bearer nuevo']);
      expect(session.status, SessionStatus.unauthenticated);
    });

    group('rotacion de signin-switch y signin-back', () {
      test('una request que sale durante la rotacion espera al token '
          'nuevo', () async {
        final adapter = _FakeAdapter(validToken: 'empresa');
        final dio = buildClient(adapter);
        final saved = Completer<void>();

        final rotation = session.rotatingToken(() async {
          await saved.future;
          await session.switchIdentity(
            const AuthTokens(accessToken: 'empresa'),
          );
        });
        final request = dio.get<dynamic>('/datos');
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(adapter.sentTokens, isEmpty, reason: 'espera a la rotacion');

        saved.complete();
        await rotation;
        final response = await request;

        expect(response.statusCode, 200);
        expect(adapter.sentTokens, ['Bearer empresa']);
      });

      test('el 401 de una request que salio antes espera la rotacion y '
          'reintenta con el token nuevo', () async {
        final saved = Completer<void>();
        late Future<void> rotation;
        final adapter = _FakeAdapter(validToken: 'empresa')
          // El servidor rota mientras esta request viaja: su token ya no
          // sirve, y la app todavia no guardo el nuevo.
          ..beforeResponse = () async {
            rotation = session.rotatingToken(() async {
              await saved.future;
              await session.switchIdentity(
                const AuthTokens(accessToken: 'empresa'),
              );
            });
          };
        final request = buildClient(adapter).get<dynamic>('/datos');
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(session.status, SessionStatus.authenticated);
        saved.complete();
        await rotation;
        final response = await request;

        expect(response.statusCode, 200);
        expect(adapter.sentTokens, ['Bearer viejo', 'Bearer empresa']);
        expect(revokes, 0, reason: 'la sesion no se cerro');
      });

      test('la request de la rotacion no se espera a si misma', () async {
        final adapter = _FakeAdapter(validToken: 'viejo');
        final dio = buildClient(adapter);

        final status = await session
            .rotatingToken(
              () => dio.post<dynamic>(
                '/api/auth/signin/switch',
                options: Options(extra: {AuthInterceptor.rotatesFlag: true}),
              ),
            )
            .timeout(const Duration(seconds: 1))
            .then((r) => r.statusCode);

        expect(status, 200);
        expect(adapter.sentTokens, ['Bearer viejo']);
      });

      test('si la rotacion falla, sale con el token guardado', () async {
        final adapter = _FakeAdapter(validToken: 'viejo');
        final dio = buildClient(adapter);
        final failing = Completer<void>();

        final rotation = session.rotatingToken<void>(() => failing.future);
        final request = dio.get<dynamic>('/datos');
        failing.completeError(StateError('signin-switch caido'));
        await expectLater(rotation, throwsStateError);

        expect((await request).statusCode, 200);
        expect(adapter.sentTokens, ['Bearer viejo']);
      });
    });
  });
  group('tiempo restante de la sesion (fase 4)', () {
    final now = DateTime.utc(2026, 12, 4, 10);
    late SessionExpiry expiry;
    late _FakeAdapter adapter;

    setUp(() {
      expiry = SessionExpiry(now: () => now);
      adapter = _FakeAdapter(validToken: 'viejo')
        ..sessionHeaders = {
          SessionExpiry.idleHeader: '1800',
          SessionExpiry.absoluteHeader: '21450',
        };
    });

    final expected = SessionDeadlines(
      idleAt: DateTime.utc(2026, 12, 4, 10, 30),
      absoluteAt: DateTime.utc(2026, 12, 4, 10).add(
        const Duration(seconds: 21450),
      ),
    );

    test('lo toma de una respuesta correcta', () async {
      await buildClient(adapter, expiry: expiry).get<dynamic>('/me');

      expect(expiry.deadlines, expected);
    });

    test('lo toma tambien de un error con sesion viva, como un 403', () async {
      adapter.authorizedStatus = 403;

      await expectLater(
        buildClient(adapter, expiry: expiry).get<dynamic>('/me'),
        throwsA(isA<DioException>()),
      );

      expect(expiry.deadlines, expected);
      expect(session.status, SessionStatus.authenticated);
    });

    test('no lo toma de una request sin el token de la sesion', () async {
      await buildClient(adapter, expiry: expiry).get<dynamic>(
        '/me',
        options: Options(
          extra: {AuthInterceptor.skipAuthFlag: true},
          headers: {'Authorization': 'Bearer viejo'},
        ),
      );

      expect(expiry.deadlines, isNull);
    });

    test('sin sesion abierta no lo toma', () async {
      final dio = buildClient(adapter, expiry: expiry);
      // La request sale con sesion y la respuesta llega despues del cierre.
      adapter.beforeResponse = session.logout;

      await dio.get<dynamic>('/me');

      expect(expiry.deadlines, isNull);
    });
  });
}
