import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Un archivo elegido por el usuario: su nombre y sus bytes.
class PickedFile {
  /// Crea el archivo.
  const PickedFile({required this.bytes, required this.name});

  /// Los bytes del archivo, tal cual.
  final Uint8List bytes;

  /// El nombre del archivo (`catalogo.csv`).
  final String name;
}

/// Elige un archivo de los que el usuario tiene en el telefono.
///
/// Existe como abstraccion para que los tests no dependan del canal nativo.
// La interfaz de un metodo es intencional: permite sustituir el selector
// nativo por un fake en las pruebas de la pantalla.
// ignore: one_member_abstracts
abstract interface class FilePickerService {
  /// Abre el selector del sistema con solo las [extensions] dadas (sin el
  /// punto). `null` si se cerro sin elegir.
  Future<PickedFile?> pickFile({required List<String> extensions});
}

/// [FilePickerService] sobre `file_picker`.
///
/// En Android usa el selector de documentos del sistema (no pide permiso de
/// almacenamiento) y en iOS el de Archivos. El archivo se lee entero: lo que
/// se elige son tablas chicas.
class PlatformFilePickerService implements FilePickerService {
  /// Crea el servicio.
  const PlatformFilePickerService();

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    return PickedFile(bytes: await file.readAsBytes(), name: file.name);
  }
}
