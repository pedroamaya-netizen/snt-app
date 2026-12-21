import 'dart:typed_data';

/// La cabecera de un PNG de [width] x [height]: firma e IHDR. Alcanza para
/// las reglas del logo, que solo leen la cabecera.
Uint8List pngHeader(int width, int height, {int padding = 0}) {
  final bytes = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    ..add(const [0, 0, 0, 13])
    ..add('IHDR'.codeUnits)
    ..add(_be32(width))
    ..add(_be32(height))
    ..add(const [8, 6, 0, 0, 0])
    ..add(List.filled(padding, 0));
  return bytes.toBytes();
}

/// La cabecera de un JPEG de [width] x [height]: SOI, un APP0 y el SOF0.
Uint8List jpegHeader(int width, int height) => Uint8List.fromList([
  0xFF, 0xD8, //
  0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, //
  0xFF, 0xC0, 0x00, 0x11, 0x08, //
  height >> 8, height & 0xFF, width >> 8, width & 0xFF, //
  0x03, 0x01, 0x22, 0x00, 0x02, 0x11, 0x01, 0x03, 0x11, 0x01, //
]);

/// La cabecera de un WebP extendido (`VP8X`) de [width] x [height].
Uint8List webpHeader(int width, int height) {
  final bytes = BytesBuilder()
    ..add('RIFF'.codeUnits)
    ..add(const [0, 0, 0, 0])
    ..add('WEBP'.codeUnits)
    ..add('VP8X'.codeUnits)
    ..add(const [10, 0, 0, 0])
    ..add(const [0, 0, 0, 0])
    ..add(_le24(width - 1))
    ..add(_le24(height - 1));
  return bytes.toBytes();
}

List<int> _be32(int v) => [
  v >> 24 & 0xFF,
  v >> 16 & 0xFF,
  v >> 8 & 0xFF,
  v & 0xFF,
];

List<int> _le24(int v) => [v & 0xFF, v >> 8 & 0xFF, v >> 16 & 0xFF];
