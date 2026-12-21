import 'package:flutter/services.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/features/invoicing/liveness_simulated/domain/liveness_challenges.dart';

/// Deteccion de rostro en el dispositivo (ML Kit, canal nativo
/// `FaceDetectionChannel.kt`). Solo Android: es para la fe de vida simulada.
///
/// Los cuadros solo viven en memoria: nada se escribe en disco.
abstract interface class FaceDetectionService {
  /// Lo que ve el detector en [frame].
  Future<FaceObservation> detect(CameraFrame frame);

  /// [frame] como JPEG derecho y reducido: las fotos que se envian.
  Future<Uint8List> jpeg(CameraFrame frame);
}

/// Implementacion sobre el canal nativo.
class PlatformFaceDetectionService implements FaceDetectionService {
  /// Crea el servicio.
  const PlatformFaceDetectionService();

  static const _channel = MethodChannel('com.dlink.seniat/face_detection');

  Map<String, Object> _args(CameraFrame f) => {
    'bytes': f.bytes,
    'width': f.width,
    'height': f.height,
    'rotation': f.rotation,
  };

  @override
  Future<FaceObservation> detect(CameraFrame frame) async {
    final r = await _channel.invokeMapMethod<String, Object?>(
      'detect',
      _args(frame),
    );
    double? n(String k) => (r?[k] as num?)?.toDouble();
    return FaceObservation(
      faces: (r?['faces'] as num?)?.toInt() ?? 0,
      leftEyeOpen: n('leftEyeOpen'),
      rightEyeOpen: n('rightEyeOpen'),
      yaw: n('yaw'),
      widthRatio: n('widthRatio'),
    );
  }

  @override
  Future<Uint8List> jpeg(CameraFrame frame) async =>
      await _channel.invokeMethod<Uint8List>('jpeg', {
        ..._args(frame),
        'maxSide': 720,
      }) ??
      Uint8List(0);
}
