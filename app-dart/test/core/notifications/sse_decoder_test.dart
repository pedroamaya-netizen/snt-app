import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/notifications/sse_decoder.dart';

/// Decodifica [chunks] como si llegaran en ese orden por la red.
Future<List<SseItem>> _decode(List<String> chunks) =>
    decodeSse(Stream.fromIterable(chunks.map(utf8.encode))).toList();

void main() {
  test('el saludo del servicio: retry, resync y un latido', () async {
    final items = await _decode([
      'retry: 5000\n\n',
      'event: resync\ndata: {}\n\n',
      ':hb\n\n',
    ]);

    expect(items, [
      const SseRetry(Duration(milliseconds: 5000)),
      const SseMessage(event: 'resync', data: '{}'),
    ]);
  });

  test('una notificación con su id', () async {
    final items = await _decode([
      'event: notification\nid: 1024\ndata: {"id":1024}\n\n',
    ]);

    expect(items, [
      const SseMessage(event: 'notification', data: '{"id":1024}', id: '1024'),
    ]);
  });

  test('un evento partido en varios trozos de red se arma igual', () async {
    final items = await _decode([
      'event: notif',
      'ication\nid: 7\nda',
      'ta: {"title":"Señor',
      ' ñandú"}\n',
      '\n',
    ]);

    expect(items, [
      const SseMessage(
        event: 'notification',
        data: '{"title":"Señor ñandú"}',
        id: '7',
      ),
    ]);
  });

  test('una letra con acento partida entre dos trozos no se rompe', () async {
    final bytes = utf8.encode('data: á\n\n');
    // La "á" son dos bytes: se corta entre ellos.
    final items = await decodeSse(
      Stream.fromIterable([bytes.sublist(0, 7), bytes.sublist(7)]),
    ).toList();

    expect(items, [const SseMessage(event: 'message', data: 'á')]);
  });

  test('acepta CRLF y une varias lineas data', () async {
    final items = await _decode(['data: uno\r\ndata: dos\r\n\r\n']);

    expect(items, [const SseMessage(event: 'message', data: 'uno\ndos')]);
  });

  test('un evento sin data no se despacha', () async {
    final items = await _decode(['event: resync\n\n']);

    expect(items, isEmpty);
  });

  test('un retry que no son digitos se ignora', () async {
    final items = await _decode(['retry: pronto\n\n']);

    expect(items, isEmpty);
  });

  test('el id es de cada evento: no pasa al siguiente', () async {
    final items = await _decode([
      'id: 1\ndata: a\n\n',
      'data: b\n\n',
    ]);

    expect(items, [
      const SseMessage(event: 'message', data: 'a', id: '1'),
      const SseMessage(event: 'message', data: 'b'),
    ]);
  });
}
