import 'dart:convert';
import 'dart:typed_data';

/// Codificador DER minimo, solo lo que hace falta para un CSR PKCS#10.
///
/// Cada metodo devuelve el TLV completo (etiqueta, longitud, contenido).
abstract final class Der {
  /// Etiqueta de INTEGER.
  static const tagInteger = 0x02;

  /// Etiqueta de BIT STRING.
  static const tagBitString = 0x03;

  /// Etiqueta de OBJECT IDENTIFIER.
  static const tagOid = 0x06;

  /// Etiqueta de UTF8String.
  static const tagUtf8 = 0x0C;

  /// Etiqueta de SEQUENCE.
  static const tagSequence = 0x30;

  /// Etiqueta de SET.
  static const tagSet = 0x31;

  /// Los bytes de longitud de [length]: forma corta bajo 128, larga desde ahi.
  static Uint8List length(int length) {
    if (length < 0) throw ArgumentError.value(length, 'length');
    if (length < 0x80) return Uint8List.fromList([length]);
    final bytes = <int>[];
    for (var rest = length; rest > 0; rest >>= 8) {
      bytes.insert(0, rest & 0xFF);
    }
    return Uint8List.fromList([0x80 | bytes.length, ...bytes]);
  }

  /// Un TLV con [tag] y [content].
  static Uint8List tlv(int tag, List<int> content) => Uint8List.fromList([
    tag,
    ...length(content.length),
    ...content,
  ]);

  /// SEQUENCE de [items], ya codificados.
  static Uint8List sequence(Iterable<List<int>> items) =>
      tlv(tagSequence, [for (final item in items) ...item]);

  /// SET de [items], ya codificados (un solo elemento: no se ordena).
  static Uint8List set(Iterable<List<int>> items) =>
      tlv(tagSet, [for (final item in items) ...item]);

  /// INTEGER no negativo.
  static Uint8List integer(int value) {
    if (value < 0) throw ArgumentError.value(value, 'value');
    final bytes = <int>[];
    var rest = value;
    do {
      bytes.insert(0, rest & 0xFF);
      rest >>= 8;
    } while (rest > 0);
    // Un primer byte con el bit alto lo haria negativo: se antepone un cero.
    if (bytes.first & 0x80 != 0) bytes.insert(0, 0);
    return tlv(tagInteger, bytes);
  }

  /// UTF8String.
  static Uint8List utf8String(String value) => tlv(tagUtf8, utf8.encode(value));

  /// OBJECT IDENTIFIER desde su forma con puntos, por ejemplo `2.5.4.3`.
  static Uint8List oid(String dotted) {
    final arcs = dotted.split('.').map(int.parse).toList();
    if (arcs.length < 2) throw ArgumentError.value(dotted, 'dotted');
    final bytes = <int>[arcs[0] * 40 + arcs[1]];
    for (final arc in arcs.skip(2)) {
      final chunk = <int>[arc & 0x7F];
      for (var rest = arc >> 7; rest > 0; rest >>= 7) {
        chunk.insert(0, 0x80 | (rest & 0x7F));
      }
      bytes.addAll(chunk);
    }
    return tlv(tagOid, bytes);
  }

  /// BIT STRING sin bits de relleno.
  static Uint8List bitString(List<int> content) =>
      tlv(tagBitString, [0, ...content]);

  /// Un valor con etiqueta de contexto implicita `[number]` y [content].
  static Uint8List contextImplicit(int number, List<int> content) =>
      tlv(0xA0 | number, content);
}
