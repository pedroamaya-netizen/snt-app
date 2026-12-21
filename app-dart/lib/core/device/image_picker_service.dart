import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Una imagen elegida por el usuario: sus bytes tal cual y su nombre.
class PickedImage {
  /// Crea la imagen.
  const PickedImage({required this.bytes, required this.name});

  /// Los bytes del archivo, sin recomprimir.
  final Uint8List bytes;

  /// El nombre del archivo (`logo.png`).
  final String name;
}

/// Elige una imagen de la galeria o de los archivos del telefono.
///
/// Existe como abstraccion para que los tests no dependan del canal nativo.
// La interfaz de un metodo es intencional: permite sustituir el selector
// nativo por un fake en las pruebas de la pantalla.
// ignore: one_member_abstracts
abstract interface class ImagePickerService {
  /// Abre el selector del sistema. `null` si se cerro sin elegir.
  Future<PickedImage?> pickImage();
}

/// [ImagePickerService] sobre `image_picker`.
///
/// En Android usa el Photo Picker del sistema, que tambien deja buscar en
/// los archivos y no pide permiso; en iOS, el de Fotos
/// (`NSPhotoLibraryUsageDescription`). La imagen no se recomprime ni se
/// achica: quien la recibe valida formato y tamaño.
class PlatformImagePickerService implements ImagePickerService {
  /// Crea el servicio.
  const PlatformImagePickerService();

  @override
  Future<PickedImage?> pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    return PickedImage(bytes: await file.readAsBytes(), name: file.name);
  }
}
