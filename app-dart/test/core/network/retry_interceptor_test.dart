import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/network/retry_interceptor.dart';

/// Adaptador que devuelve las respuestas de [statuses] en orden, y cuenta
/// cuantas veces se lo invoco.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.statuses);

  final List<int> statuses;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final status = statuses[calls.clamp(0, statuses.length - 1)];
    calls++;
    return ResponseBody.fromString(
      '{}',
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Adaptador que siempre lanza el mismo [DioException].
class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.type);

  final DioExceptionType type;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    throw DioException(requestOptions: options, type: type);
  }

  @override
  void close({bool force = false}) {}
}

Dio _clientWith(HttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter;
  dio.interceptors.add(
    RetryInterceptor(
      client: dio,
      // Delay minimo: el objetivo es verificar la politica, no cronometrar.
      baseDelay: const Duration(milliseconds: 1),
    ),
  );
  return dio;
}

void main() {
  group('RetryInterceptor', () {
    test('reintenta un 503 y resuelve cuando el server se recupera', () async {
      final adapter = _ScriptedAdapter([503, 503, 200]);
      final dio = _clientWith(adapter);

      final response = await dio.get<dynamic>('/reporte');

      expect(response.statusCode, 200);
      expect(adapter.calls, 3, reason: 'original + 2 reintentos');
    });

    test('se rinde despues de 3 intentos', () async {
      final adapter = _ScriptedAdapter([500]);
      final dio = _clientWith(adapter);

      await expectLater(
        dio.get<dynamic>('/reporte'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.calls, 3, reason: 'maxAttempts = 3 en total');
    });

    test('NO reintenta 4xx', () async {
      for (final status in [400, 401, 403, 404, 422, 429]) {
        final adapter = _ScriptedAdapter([status]);
        final dio = _clientWith(adapter);

        await expectLater(
          dio.get<dynamic>('/x'),
          throwsA(isA<DioException>()),
        );

        expect(
          adapter.calls,
          1,
          reason: '$status no debe reintentarse ni una vez',
        );
      }
    });

    test('reintenta errores de conexion y timeouts', () async {
      const retryables = [
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
        DioExceptionType.receiveTimeout,
      ];

      for (final type in retryables) {
        final adapter = _ThrowingAdapter(type);
        final dio = _clientWith(adapter);

        await expectLater(
          dio.get<dynamic>('/x'),
          throwsA(isA<DioException>()),
        );

        expect(adapter.calls, 3, reason: '$type es reintentable');
      }
    });

    test('NO reintenta badCertificate ni cancel', () async {
      for (final type in [
        DioExceptionType.badCertificate,
        DioExceptionType.cancel,
      ]) {
        final adapter = _ThrowingAdapter(type);
        final dio = _clientWith(adapter);

        await expectLater(
          dio.get<dynamic>('/x'),
          throwsA(isA<DioException>()),
        );

        expect(adapter.calls, 1, reason: '$type no es transitorio');
      }
    });

    test('NO reintenta un POST, aunque el error sea 5xx', () async {
      // Un POST reintentado puede duplicar una operacion de negocio.
      final adapter = _ScriptedAdapter([503]);
      final dio = _clientWith(adapter);

      await expectLater(
        dio.post<dynamic>('/pagos'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.calls, 1);
    });

    test('reintenta un POST marcado como idempotente', () async {
      final adapter = _ScriptedAdapter([503, 200]);
      final dio = _clientWith(adapter);

      final response = await dio.post<dynamic>(
        '/busquedas',
        options: Options(extra: {RetryInterceptor.idempotentFlag: true}),
      );

      expect(response.statusCode, 200);
      expect(adapter.calls, 2);
    });

    test('NO reintenta un PUT marcado como no repetible', () async {
      // Las escrituras del padron auditan y renuevan el certificado en cada
      // intento: que el metodo sea PUT no las hace inocuas de repetir.
      final adapter = _ScriptedAdapter([500, 200]);
      final dio = _clientWith(adapter);

      await expectLater(
        dio.put<dynamic>(
          '/api/taxpayers/addresses/me',
          options: Options(extra: {RetryInterceptor.noRetryFlag: true}),
        ),
        throwsA(isA<DioException>()),
      );

      expect(adapter.calls, 1);
    });

    test('NO reintenta un timeout marcado como no repetible', () async {
      final adapter = _ThrowingAdapter(DioExceptionType.receiveTimeout);
      final dio = _clientWith(adapter);

      await expectLater(
        dio.put<dynamic>(
          '/api/taxpayers/email/me',
          options: Options(extra: {RetryInterceptor.noRetryFlag: true}),
        ),
        throwsA(isA<DioException>()),
      );

      expect(adapter.calls, 1);
    });

    test('el backoff crece de forma exponencial', () async {
      final adapter = _ScriptedAdapter([500]);
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(
        RetryInterceptor(
          client: dio,
          baseDelay: const Duration(milliseconds: 40),
        ),
      );

      final stopwatch = Stopwatch()..start();
      await expectLater(
        dio.get<dynamic>('/x'),
        throwsA(isA<DioException>()),
      );
      stopwatch.stop();

      // Esperas de 40ms y 80ms => al menos 120ms en total.
      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(120));
    });
  });
}
