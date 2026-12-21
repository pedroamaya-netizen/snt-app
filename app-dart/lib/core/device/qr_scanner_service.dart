import 'package:flutter/services.dart';
import 'package:seniat/core/device/camera_facade.dart';

/// Lee los codigos QR de un cuadro de la camara, en el dispositivo.
///
/// Es nativo y sin un paquete de Flutter, por el canal
/// `com.dlink.seniat/barcode`: ML Kit (`barcode-scanning`) en Android
/// (`BarcodeScanChannel.kt`) y Apple Vision (`VNDetectBarcodesRequest`) en iOS
/// (`BarcodeScanChannel.swift`). Ver `docs/features/invoicing.md`.
///
/// Los cuadros solo viven en memoria: nada se escribe en disco.
// La interfaz de un metodo es intencional: permite sustituir el canal nativo
// por un fake determinista en las pruebas del lector.
// ignore: one_member_abstracts
abstract interface class QrScannerService {
  /// Texto de cada codigo QR que hay en [frame]. Vacia si no hay ninguno.
  Future<List<String>> scan(CameraFrame frame);
}

/// Implementacion sobre el canal nativo.
class PlatformQrScannerService implements QrScannerService {
  /// Crea el servicio.
  const PlatformQrScannerService();

  static const _channel = MethodChannel('com.dlink.seniat/barcode');

  @override
  Future<List<String>> scan(CameraFrame frame) async {
    final codes = await _channel.invokeListMethod<String>('scan', {
      'bytes': frame.bytes,
      'width': frame.width,
      'height': frame.height,
      // iOS lo necesita: las filas BGRA pueden traer relleno al final.
      // Android lo ignora (NV21 no tiene relleno).
      'bytesPerRow': frame.bytesPerRow,
      'rotation': frame.rotation,
    });
    return codes ?? const [];
  }
}
