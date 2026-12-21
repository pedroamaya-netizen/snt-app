import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/notifications/notifications_stream.dart';

/// Responde al stream con el cuerpo que se le va escribiendo a [body], o con
/// [status] y un cuerpo de error si no es 200.
class _StreamAdapter implements HttpClientAdapter {
  _StreamAdapter({this.status = 200});

  final int status;
  final body = StreamController<Uint8List>();
  RequestOptions? request;

  void write(String text) => body.add(Uint8List.fromList(utf8.encode(text)));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    if (status != 200) {
      return ResponseBody.fromString(
        jsonEncode({'message': 'No', 'status': status}),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody(
      body.stream,
      200,
      headers: {
        Headers.contentTypeHeader: ['text/event-stream'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _notification =
    '{"id":1024,"title":"Nueva solicitud","description":"Una persona pidió '
    'acceso.","type":"SOLICITUD","icon":null,"createdAt":'
    '"2026-11-15T14:03:22Z","viewedAt":null,"category":"EMPRESAS",'
    '"target":"COMPANY_ACCESS_REQUESTS","detail":null,'
    '"source":"SENIAT_DIGITAL"}';

void main() {
  late _StreamAdapter adapter;

  DioNotificationsStream client({
    int status = 200,
    Duration idle = DioNotificationsStream.defaultIdle,
  }) {
    adapter = _StreamAdapter(status: status);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(const ErrorInterceptor());
    return DioNotificationsStream(dio, idleTimeout: idle);
  }

  test('pide el stream con el header de SSE y sin Last-Event-ID la primera '
      'vez', () async {
    final signals = client().connect();
    final first = signals.first;
    await pumpEventQueue();
    adapter.write('retry: 4000\n\n');

    expect(await first, isA<LiveRetry>());
    expect(adapter.request!.path, DioNotificationsStream.path);
    expect(adapter.request!.headers['Accept'], 'text/event-stream');
    expect(adapter.request!.headers.containsKey('Last-Event-ID'), isFalse);
  });

  test('al reconectar manda el Last-Event-ID', () async {
    final subscription = client().connect(lastEventId: '1024').listen((_) {});
    await pumpEventQueue();

    expect(adapter.request!.headers['Last-Event-ID'], '1024');
    await subscription.cancel();
  });

  test('traduce cada evento del servicio', () async {
    final received = <LiveSignal>[];
    final done = Completer<void>();
    client().connect().listen(received.add, onDone: done.complete);
    await pumpEventQueue();

    adapter
      ..write('retry: 4000\n\n')
      ..write('event: resync\ndata: {}\n\n')
      ..write(':hb\n\n')
      ..write('event: notification\nid: 1024\ndata: $_notification\n\n')
      ..write('event: algo-nuevo\ndata: {}\n\n')
      ..write('event: replaced\ndata: {}\n\n')
      ..write('event: session-closed\ndata: {}\n\n');
    await adapter.body.close();
    await done.future;

    expect(received, hasLength(5));
    expect(
      (received[0] as LiveRetry).delay,
      const Duration(milliseconds: 4000),
    );
    expect(received[1], isA<LiveResync>());
    final notification = received[2] as LiveNotification;
    expect(notification.eventId, '1024');
    expect(notification.notification.id, '1024');
    expect(notification.notification.target, 'COMPANY_ACCESS_REQUESTS');
    expect(received[3], isA<LiveReplaced>());
    expect(received[4], isA<LiveSessionClosed>());
  });

  test('una notificación ilegible pide un resync en vez de cortar', () async {
    final signals = client().connect();
    final first = signals.first;
    await pumpEventQueue();
    adapter.write('event: notification\nid: 9\ndata: {"id":"x"}\n\n');

    expect(await first, isA<LiveResync>());
  });

  test('un 403 llega como UnauthorizedFailure', () async {
    final error = client(status: 403).connect().first;

    await expectLater(
      error,
      throwsA(
        isA<FailureException>().having(
          (e) => e.failure,
          'failure',
          isA<UnauthorizedFailure>(),
        ),
      ),
    );
  });

  test('sin bytes durante el tiempo de espera, se da por muerta', () async {
    final signals = client(
      idle: const Duration(milliseconds: 50),
    ).connect().toList();

    await expectLater(
      signals,
      throwsA(
        isA<FailureException>().having(
          (e) => e.failure,
          'failure',
          isA<NetworkFailure>(),
        ),
      ),
    );
  });

  test('cancelar la suscripción corta la conexión', () async {
    final subscription = client().connect().listen((_) {});
    await pumpEventQueue();

    await subscription.cancel();
    await pumpEventQueue();

    expect(adapter.body.hasListener, isFalse);
  });
}
