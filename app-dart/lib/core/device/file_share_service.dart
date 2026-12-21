import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Ofrece un archivo o un texto con la hoja de compartir del sistema.
///
/// Es el "Descargar" de la app: en iOS no hay carpeta de descargas, y desde
/// esta hoja el usuario lo guarda en Archivos, lo imprime o lo manda. Tambien
/// es el "Compartir" del prototipo v3. Existe como abstraccion para que los
/// tests no dependan del canal nativo.
abstract interface class FileShareService {
  /// Abre la hoja con [bytes] como un archivo llamado [fileName].
  ///
  /// [origin] es el rectangulo, en coordenadas globales, del control que la
  /// abrio. En iPad la hoja es un popover anclado ahi y sin origen la app se
  /// cae; en un telefono se ignora. Cerrar la hoja sin elegir nada no es un
  /// error.
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required Rect origin,
  });

  /// Abre la hoja con [text]; [title] es el asunto si se manda por correo.
  ///
  /// [origin] cumple el mismo papel que en [share].
  Future<void> shareText({
    required String title,
    required String text,
    Rect? origin,
  });
}

/// [FileShareService] sobre `share_plus`.
class PlatformFileShareService implements FileShareService {
  /// Crea el servicio.
  const PlatformFileShareService();

  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required Rect origin,
  }) async {
    // share_plus escribe los bytes en un archivo temporal con este nombre;
    // el sistema lo borra cuando necesita espacio.
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
        fileNameOverrides: [fileName],
        sharePositionOrigin: origin,
      ),
    );
  }

  @override
  Future<void> shareText({
    required String title,
    required String text,
    Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: title, sharePositionOrigin: origin),
    );
  }
}
