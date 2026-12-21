import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/recovery/domain/cedula_photo.dart';

final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10]);
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, //
]);

CedulaPhotoProblem? _problem(Uint8List bytes) =>
    switch (CedulaPhoto.check(bytes)) {
      AcceptedCedulaPhoto() => null,
      RejectedCedulaPhoto(:final problem) => problem,
    };

void main() {
  test('acepta JPG y PNG y conserva el formato', () {
    final jpeg = CedulaPhoto.check(_jpeg);
    final png = CedulaPhoto.check(_png);

    expect(jpeg, isA<AcceptedCedulaPhoto>());
    expect((jpeg as AcceptedCedulaPhoto).photo.format, CedulaPhotoFormat.jpeg);
    expect(jpeg.photo.format.mimeType, 'image/jpeg');
    expect(jpeg.photo.bytes, _jpeg);
    expect((png as AcceptedCedulaPhoto).photo.format, CedulaPhotoFormat.png);
    expect(png.photo.format.mimeType, 'image/png');
  });

  test('decide por el contenido, no por el nombre del archivo', () {
    // Un HEIC (lo que guarda el iPhone por defecto) empieza con `ftyp`.
    final heic = Uint8List.fromList([0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70]);
    final gif = Uint8List.fromList('GIF89a'.codeUnits);

    expect(_problem(heic), CedulaPhotoProblem.unsupportedFormat);
    expect(_problem(gif), CedulaPhotoProblem.unsupportedFormat);
    expect(_problem(Uint8List.fromList([0xFF, 0xD8])), isNot(isNull));
  });

  test('rechaza un archivo vacío', () {
    expect(_problem(Uint8List(0)), CedulaPhotoProblem.empty);
  });

  test('acepta hasta 5 MB exactos y rechaza un byte más', () {
    final atLimit = Uint8List(CedulaPhoto.maxBytes)..setAll(0, _jpeg);
    final over = Uint8List(CedulaPhoto.maxBytes + 1)..setAll(0, _jpeg);

    expect(_problem(atLimit), isNull);
    expect(_problem(over), CedulaPhotoProblem.tooLarge);
  });
}
