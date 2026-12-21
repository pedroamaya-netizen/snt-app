import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';

/// Revisa si los bytes de un logo (PNG, JPEG o WebP) dan un logo «muy
/// claro». Las pantallas la reciben como parametro para que un test no
/// tenga que decodificar imagenes.
typedef LogoLightnessProbe = Future<bool> Function(Uint8List bytes);

/// La revision real: decodifica el logo con el motor de Flutter, sin
/// agregar dependencias, ya reducido a [logoSampleMaxSide] de lado
/// ([logoSampleSize]), y le pasa los pixeles a [isLogoTooLight].
///
/// Si la imagen no se puede decodificar responde `false`: no hay nada que
/// avisar, y la vista previa ya dice que no la pudo mostrar.
Future<bool> probeLogoLightness(Uint8List bytes) async {
  ui.Codec? codec;
  ui.Image? image;
  try {
    final size = logoDimensionsOf(bytes);
    // Sin tamano en la cabecera se fija solo el ancho: el motor calcula el
    // alto con la proporcion de la imagen.
    final target = size == null ? null : logoSampleSize(size.$1, size.$2);
    codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: target?.$1 ?? logoSampleMaxSide,
      targetHeight: target?.$2,
    );
    image = (await codec.getNextFrame()).image;
    // Sin premultiplicar: el color de un pixel semitransparente se lee tal
    // cual y no oscurecido por su alfa.
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    return data != null && isLogoTooLight(data.buffer.asUint8List());
  } on Object {
    return false;
  } finally {
    image?.dispose();
    codec?.dispose();
  }
}
