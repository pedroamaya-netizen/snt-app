import 'package:flutter/services.dart';
import 'package:seniat/core/device/camera_facade.dart';

/// Lee el texto de un cuadro de la camara, en el dispositivo.
///
/// Es nativo y sin un paquete de Flutter: Apple Vision en iOS y ML Kit en
/// Android. `google_mlkit_text_recognition` obliga a iOS 15.5, entra por
/// CocoaPods y deja toda la app en x86_64 en el simulador. Ver
/// `docs/features/recovery.md`.
// La interfaz de un metodo es intencional: permite sustituir el canal nativo
// por un fake determinista en las pruebas de la lectura de la cedula.
// ignore: one_member_abstracts
abstract interface class TextRecognitionService {
  /// Devuelve el texto de [frame]. Lanza si la plataforma falla.
  Future<String> recognize(CameraFrame frame);
}

/// Implementacion sobre el canal nativo.
class PlatformTextRecognitionService implements TextRecognitionService {
  /// Crea el servicio.
  const PlatformTextRecognitionService();

  static const _channel = MethodChannel('com.dlink.seniat/text_recognition');

  @override
  Future<String> recognize(CameraFrame frame) async =>
      await _channel.invokeMethod<String>('recognize', {
        'bytes': frame.bytes,
        'width': frame.width,
        'height': frame.height,
        'bytesPerRow': frame.bytesPerRow,
        'rotation': frame.rotation,
      }) ??
      '';
}
