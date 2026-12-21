// Fe de vida SIMULADA de Apacuana (temporal).
//
// La carpeta `liveness_simulated/` entera se borra cuando llegue el SDK de
// Apacuana, junto con `FaceDetectionChannel.kt`, su registro en
// `MainActivity` y la dependencia `face-detection` del Gradle. El resto de la
// app solo conoce `FaceLivenessLauncher`. Ver docs/features/invoicing.md.

import 'package:flutter/material.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/apacuana_liveness_client.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/face_detection_service.dart';
import 'package:seniat/features/invoicing/liveness_simulated/presentation/simulated_liveness_screen.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

/// Hace la fe de vida con el flujo del SDK de Apacuana contra la Apacuana
/// simulada: abre la sesion, presenta su propia pantalla de captura (como el
/// SDK), envia las fotos directo a Apacuana y valida.
///
/// Las fotos van del telefono a Apacuana y se sueltan al enviarlas: no pasan
/// por el core ni se escriben en disco.
class SimulatedFaceLivenessLauncher implements FaceLivenessLauncher {
  /// Crea el lanzador.
  SimulatedFaceLivenessLauncher({
    required this.client,
    required this.cameraFactory,
    required this.detector,
    this.pollInterval = const Duration(milliseconds: 800),
    this.maxPolls = 10,
  });

  /// Cliente de Apacuana.
  final ApacuanaLivenessClient client;

  /// Crea la camara de la captura.
  final CameraFacade Function() cameraFactory;

  /// Detector de rostros.
  final FaceDetectionService detector;

  /// Espera entre validaciones mientras Apacuana procesa.
  final Duration pollInterval;

  /// Validaciones antes de rendirse.
  final int maxPolls;

  static const _rejected =
      'No pudimos verificar tu identidad. Inténtalo otra vez con buena luz '
      'y siguiendo cada indicación.';

  @override
  bool get capturesBeforeSubmit => false;

  @override
  bool get isAvailable => true;

  @override
  Future<LivenessResult> start(
    BuildContext context, {
    required String customerId,
  }) async {
    final navigator = Navigator.of(context);
    final String session;
    switch (await client.openSession(customerId)) {
      case Success(:final value):
        session = value;
      case Error(:final failure):
        return LivenessResult(LivenessOutcome.failed, message: failure.message);
    }

    final capture = await navigator.push<LivenessCapture>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => SimulatedLivenessScreen(
          camera: cameraFactory(),
          detector: detector,
          onFinished: (c) => Navigator.of(context).pop(c),
          onCancel: () => Navigator.of(context).pop(),
        ),
      ),
    );
    if (capture == null) return const LivenessResult(LivenessOutcome.canceled);

    final sent = await client.upload(
      session,
      capture.frames,
      capture.challenges,
    );
    capture.discard();
    if (sent case Error(:final failure)) {
      return LivenessResult(LivenessOutcome.failed, message: failure.message);
    }
    return _validate(session);
  }

  Future<LivenessResult> _validate(String session) async {
    for (var i = 0; i < maxPolls; i++) {
      switch (await client.validate(session)) {
        case Success(value: LivenessValidation.verified):
          return const LivenessResult(LivenessOutcome.verified);
        case Success(value: LivenessValidation.rejected):
          return const LivenessResult(
            LivenessOutcome.rejected,
            message: _rejected,
          );
        case Success(value: LivenessValidation.expired):
          return const LivenessResult(
            LivenessOutcome.expired,
            message: 'La sesión de verificación venció. Hazla de nuevo.',
          );
        case Success(
          value: LivenessValidation.processing ||
              LivenessValidation.waitingForScan,
        ):
          await Future<void>.delayed(pollInterval);
        case Error(:final failure):
          return LivenessResult(
            LivenessOutcome.failed,
            message: failure.message,
          );
      }
    }
    return const LivenessResult(
      LivenessOutcome.failed,
      message: 'Apacuana no terminó de verificar tu identidad. Reintenta.',
    );
  }
}
