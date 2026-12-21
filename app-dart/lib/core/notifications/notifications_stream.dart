import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/notifications/notification_dto.dart';
import 'package:seniat/core/notifications/sse_decoder.dart';

/// Lo que el stream de la bandeja le dice a la app.
@immutable
sealed class LiveSignal {
  const LiveSignal();
}

/// Llego un aviso nuevo (o uno repetido: el servidor reenvia al reconectar).
final class LiveNotification extends LiveSignal {
  /// Crea la señal.
  const LiveNotification(this.notification, {this.eventId});

  /// El aviso, con la misma forma que en la lista.
  final InboxNotification notification;

  /// El `id` del evento, para el `Last-Event-ID` de la reconexion.
  final String? eventId;
}

/// Hay que recargar la bandeja y el contador por REST: es la linea base al
/// conectar sin `Last-Event-ID`, o se perdieron eventos.
final class LiveResync extends LiveSignal {
  /// Crea la señal.
  const LiveResync();
}

/// La sesion se cerro (logout u otro inicio de sesion en el canal). No se
/// reconecta con ese token.
final class LiveSessionClosed extends LiveSignal {
  /// Crea la señal.
  const LiveSessionClosed();
}

/// Se abrio un sexto stream en la misma sesion y este, el mas viejo, se
/// cierra. No se reconecta solo: desalojaria a otro en un ciclo sin fin.
final class LiveReplaced extends LiveSignal {
  /// Crea la señal.
  const LiveReplaced();
}

/// Espera sugerida por el servidor antes de reconectar.
final class LiveRetry extends LiveSignal {
  /// Crea la señal.
  const LiveRetry(this.delay);

  /// La espera.
  final Duration delay;
}

/// Abre el stream de la bandeja. Es lo que los tests sustituyen.
// Una interfaz con un solo metodo a proposito: es el punto que los tests
// reemplazan.
// ignore: one_member_abstracts
abstract interface class NotificationsStream {
  /// Conecta, con [lastEventId] si se reconecta. El stream termina cuando el
  /// servidor cierra (a los 30 minutos como mucho) y falla con un
  /// [FailureException] si no se pudo conectar o se corto. Cancelar la
  /// suscripcion corta la conexion.
  Stream<LiveSignal> connect({String? lastEventId});
}

/// [NotificationsStream] contra `GET /api/notifications/stream`.
///
/// Va por el cliente HTTP principal: el `AuthInterceptor` pone el token en el
/// header (nunca en la URL, lo pide el contrato) y renueva ante un 401. Sin
/// reintentos del `RetryInterceptor`: la reconexion la decide
/// `NotificationsLive`, con la espera que sugiere el servidor.
class DioNotificationsStream implements NotificationsStream {
  /// Crea el cliente sobre [_dio].
  const DioNotificationsStream(this._dio, {this.idleTimeout = defaultIdle});

  final Dio _dio;

  /// Ruta del stream.
  static const path = '/api/notifications/stream';

  /// Espera por defecto de [idleTimeout].
  static const defaultIdle = Duration(seconds: 45);

  /// Sin ningun byte en este tiempo se da la conexion por muerta (lo vigila
  /// dio con `receiveTimeout`). El servidor manda un latido cada 20 s.
  final Duration idleTimeout;

  @override
  Stream<LiveSignal> connect({String? lastEventId}) {
    final cancel = CancelToken();
    StreamSubscription<SseItem>? subscription;
    var cancelled = false;
    late final StreamController<LiveSignal> controller;

    Future<void> open() async {
      try {
        final response = await _dio.get<ResponseBody>(
          path,
          cancelToken: cancel,
          options: Options(
            responseType: ResponseType.stream,
            headers: {
              'Accept': 'text/event-stream',
              'Last-Event-ID': ?lastEventId,
            },
            // dio aplica `receiveTimeout` tambien entre trozos de una
            // respuesta en stream. El de la app (20 s) es justo el latido del
            // servidor: el stream se cortaria solo.
            receiveTimeout: idleTimeout,
            extra: {RetryInterceptor.noRetryFlag: true},
          ),
        );
        // Si se cancelo mientras llegaban los headers, el token ya cerro la
        // conexion.
        if (cancelled) return;
        final body = response.data!.stream;
        subscription = decodeSse(body).listen(
          (item) {
            final signal = _signalOf(item);
            if (signal != null) controller.add(signal);
          },
          onError: (Object error, StackTrace stackTrace) {
            controller.addError(_wrap(error), stackTrace);
          },
          onDone: () => unawaited(controller.close()),
          cancelOnError: true,
        );
      } on Object catch (error, stackTrace) {
        if (cancelled) return;
        controller.addError(_wrap(error), stackTrace);
        await controller.close();
      }
    }

    controller = StreamController<LiveSignal>(
      onListen: () => unawaited(open()),
      onCancel: () async {
        cancelled = true;
        // Primero se suelta el cuerpo y despues se cancela el token: el
        // token es lo que cierra la conexion (dio no la cierra al soltar el
        // cuerpo), y al cancelarlo dio mete un error en el cuerpo, que ya
        // nadie debe estar escuchando.
        await subscription?.cancel();
        cancel.cancel();
      },
    );
    return controller.stream;
  }

  static Object _wrap(Object error) => switch (error) {
    FailureException() => error,
    DioException() => FailureException(failureFrom(error)),
    _ => const FailureException(
      UnknownFailure(message: 'Se cortó el stream de notificaciones.'),
    ),
  };

  /// La señal de [item], o `null` si no le importa a la app (un evento con un
  /// nombre que no conoce).
  static LiveSignal? _signalOf(SseItem item) => switch (item) {
    SseRetry(:final delay) => LiveRetry(delay),
    SseMessage(event: 'resync') => const LiveResync(),
    SseMessage(event: 'session-closed') => const LiveSessionClosed(),
    SseMessage(event: 'replaced') => const LiveReplaced(),
    SseMessage(event: 'notification', :final data, :final id) =>
      _notificationOf(data, id),
    SseMessage() => null,
  };

  /// Un aviso que no se puede leer no corta el stream: se pide un resync, y
  /// la bandeja por REST dira lo que haya.
  static LiveSignal _notificationOf(String data, String? id) {
    try {
      return LiveNotification(
        NotificationDto.fromJson(jsonDecode(data)).toEntity(),
        eventId: id,
      );
    } on Object {
      return const LiveResync();
    }
  }
}
