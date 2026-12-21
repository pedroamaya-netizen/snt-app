import 'dart:typed_data';

/// Formato de la foto de la cedula. Solo se aceptan los dos que pide el
/// diseño del 14/12 («JPG o PNG, hasta 5 MB»).
enum CedulaPhotoFormat {
  /// JPEG, el que da la camara.
  jpeg('image/jpeg'),

  /// PNG, posible desde la galeria.
  png('image/png');

  const CedulaPhotoFormat(this.mimeType);

  /// Tipo MIME con el que se envia.
  final String mimeType;
}

/// Foto del frente de la cedula, lista para enviar.
///
/// Vive solo en memoria: ni la camara ni la galeria dejan copia en el
/// telefono (la fachada de la camara borra el archivo temporal del plugin).
class CedulaPhoto {
  /// Crea la foto. Usar [CedulaPhoto.check], que valida antes.
  const CedulaPhoto._(this.bytes, this.format);

  /// Tope del diseño y del endpoint pedido (APLICACION-84, punto 2).
  static const int maxBytes = 5 * 1024 * 1024;

  /// Bytes del archivo, tal cual.
  final Uint8List bytes;

  /// Formato, leido de la firma del archivo.
  final CedulaPhotoFormat format;

  /// Revisa [bytes] y devuelve la foto o el motivo del rechazo.
  ///
  /// El formato se lee de los primeros bytes y no del nombre: una extension
  /// cambiada a mano no cuela un archivo que el backend rechazaria.
  static CedulaPhotoCheck check(Uint8List bytes) {
    if (bytes.isEmpty) {
      return const RejectedCedulaPhoto(CedulaPhotoProblem.empty);
    }
    final format = _formatOf(bytes);
    if (format == null) {
      return const RejectedCedulaPhoto(CedulaPhotoProblem.unsupportedFormat);
    }
    if (bytes.length > maxBytes) {
      return const RejectedCedulaPhoto(CedulaPhotoProblem.tooLarge);
    }
    return AcceptedCedulaPhoto(CedulaPhoto._(bytes, format));
  }

  static const _png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

  static CedulaPhotoFormat? _formatOf(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return CedulaPhotoFormat.jpeg;
    }
    if (bytes.length >= _png.length) {
      for (var i = 0; i < _png.length; i++) {
        if (bytes[i] != _png[i]) return null;
      }
      return CedulaPhotoFormat.png;
    }
    return null;
  }
}

/// Por que una foto no sirve.
enum CedulaPhotoProblem {
  /// El archivo esta vacio.
  empty,

  /// No es JPG ni PNG.
  unsupportedFormat,

  /// Pesa mas de [CedulaPhoto.maxBytes].
  tooLarge,
}

/// Resultado de [CedulaPhoto.check].
sealed class CedulaPhotoCheck {
  const CedulaPhotoCheck();
}

/// La foto sirve.
final class AcceptedCedulaPhoto extends CedulaPhotoCheck {
  /// Crea el resultado.
  const AcceptedCedulaPhoto(this.photo);

  /// La foto validada.
  final CedulaPhoto photo;
}

/// La foto no sirve.
final class RejectedCedulaPhoto extends CedulaPhotoCheck {
  /// Crea el resultado.
  const RejectedCedulaPhoto(this.problem);

  /// El motivo.
  final CedulaPhotoProblem problem;
}
