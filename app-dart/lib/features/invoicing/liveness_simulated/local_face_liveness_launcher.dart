// Solo para la DEMO (18-nov-2026): la fe de vida se toma con la cámara del
// teléfono y se descarta; la solicitud va sin fe de vida (decisión del
// 18-nov). Se reemplaza por el SDK de Apacuana y se borra con `liveness_simulated/`.

import 'package:flutter/material.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/face_detection_service.dart';
import 'package:seniat/features/invoicing/liveness_simulated/presentation/simulated_liveness_screen.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

/// Hace la fe de vida SOLO en el telefono: reutiliza la captura simulada
/// (camara frontal y retos que detecta ML Kit) y solo informa si paso.
///
/// No habla con Apacuana ni con nadie: no tiene cliente HTTP. Ningun cuadro
/// se escribe en disco ni se devuelve: se sueltan apenas termina la captura,
/// porque la solicitud va sin fe de vida (decision del 18-nov).
class LocalFaceLivenessLauncher implements FaceLivenessLauncher {
  /// Crea el lanzador.
  LocalFaceLivenessLauncher({
    required this.cameraFactory,
    required this.detector,
    this.clock = DateTime.now,
  });

  /// Crea la camara de la captura.
  final CameraFacade Function() cameraFactory;

  /// Detector de rostros.
  final FaceDetectionService detector;

  /// Reloj de los retos (cuanto se sostiene la mirada de frente). Los tests
  /// lo fijan: con el reloj real la prueba dependia de cuanto tardaba la
  /// maquina.
  final DateTime Function() clock;

  static const _rejected =
      'No pudimos verificar tu identidad. Inténtalo otra vez con buena luz '
      'y siguiendo cada indicación.';

  @override
  bool get capturesBeforeSubmit => true;

  @override
  bool get isAvailable => true;

  /// [customerId] no se usa: la fe de vida local ocurre antes del alta y no
  /// hay registro en Apacuana.
  @override
  Future<LivenessResult> start(
    BuildContext context, {
    required String customerId,
  }) async {
    final capture = await Navigator.of(context).push<LivenessCapture>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => SimulatedLivenessScreen(
          camera: cameraFactory(),
          detector: detector,
          clock: clock,
          onFinished: (c) => Navigator.of(context).pop(c),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ),
    );
    if (capture == null) return const LivenessResult(LivenessOutcome.canceled);

    final passed =
        capture.challenges.isNotEmpty &&
        capture.challenges.every((c) => c.passed);
    // Hay que haber capturado al menos un cuadro, pero no se conserva.
    final hasFrame =
        capture.frames.isNotEmpty && capture.frames.first.isNotEmpty;
    capture.discard();
    if (!passed || !hasFrame) {
      return const LivenessResult(
        LivenessOutcome.rejected,
        message: _rejected,
      );
    }
    return const LivenessResult(LivenessOutcome.verified);
  }
}
