import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Lo que sale de leer un `text/event-stream`.
///
/// SSE (Server-Sent Events) es una respuesta HTTP normal que el servidor no
/// cierra: va escribiendo eventos de texto separados por una linea en blanco.
/// Cada evento son lineas `campo: valor` (`event`, `id`, `data`, `retry`); una
/// linea que empieza con `:` es un comentario, que el backend usa de latido.
@immutable
sealed class SseItem {
  const SseItem();
}

/// Un evento completo, al llegar la linea en blanco que lo cierra.
final class SseMessage extends SseItem {
  /// Crea el evento.
  const SseMessage({required this.event, required this.data, this.id});

  /// Nombre del evento; `message` si no vino `event:`.
  final String event;

  /// Las lineas `data:` unidas con saltos de linea.
  final String data;

  /// El `id:` de este evento, o `null` si no trajo.
  final String? id;

  @override
  bool operator ==(Object other) =>
      other is SseMessage &&
      other.event == event &&
      other.data == data &&
      other.id == id;

  @override
  int get hashCode => Object.hash(event, data, id);

  @override
  String toString() => 'SseMessage($event, id: $id, data: $data)';
}

/// Espera sugerida antes de reconectar (`retry:`), en milisegundos.
final class SseRetry extends SseItem {
  /// Crea el aviso.
  const SseRetry(this.delay);

  /// La espera.
  final Duration delay;

  @override
  bool operator ==(Object other) => other is SseRetry && other.delay == delay;

  @override
  int get hashCode => delay.hashCode;

  @override
  String toString() => 'SseRetry($delay)';
}

/// Lee un `text/event-stream` en bytes y emite sus eventos.
///
/// Sigue el algoritmo de la especificacion de HTML (seccion «Server-sent
/// events»): un evento sin `data` no se despacha, `id` con un caracter nulo se
/// ignora, y `retry` solo cuenta si son digitos. Los comentarios (`:hb`) no
/// emiten nada.
///
/// Sin `async*` a proposito: cancelar un generador que espera en un
/// `await for` no corta la espera hasta que llega el siguiente dato, y el
/// stream de notificaciones puede pasar 20 s sin datos. Con un transformador,
/// cancelar suelta la conexion en el acto.
Stream<SseItem> decodeSse(Stream<List<int>> bytes) {
  var event = '';
  final data = StringBuffer();
  var hasData = false;
  String? id;

  void handle(String line, EventSink<SseItem> sink) {
    if (line.isEmpty) {
      if (hasData) {
        sink.add(
          SseMessage(
            event: event.isEmpty ? 'message' : event,
            data: data.toString(),
            id: id,
          ),
        );
      }
      event = '';
      data.clear();
      hasData = false;
      id = null;
      return;
    }
    if (line.startsWith(':')) return;

    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    var value = colon < 0 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);

    switch (field) {
      case 'event':
        event = value;
      case 'data':
        if (hasData) data.write('\n');
        data.write(value);
        hasData = true;
      case 'id' when !value.contains('\u0000'):
        id = value;
      case 'retry' when RegExp(r'^\d+$').hasMatch(value):
        sink.add(SseRetry(Duration(milliseconds: int.parse(value))));
    }
  }

  // `bind` y no `bytes.transform(utf8.decoder)`: dio entrega un
  // `Stream<Uint8List>`, y `transform` exige un transformador de ese mismo
  // tipo exacto; con el de `List<int>` falla en tiempo de ejecucion.
  return const LineSplitter()
      .bind(utf8.decoder.bind(bytes))
      .transform(StreamTransformer.fromHandlers(handleData: handle));
}
