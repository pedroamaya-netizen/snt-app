import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/face_detection_service.dart';
import 'package:seniat/features/invoicing/liveness_simulated/domain/liveness_challenges.dart';
import 'package:seniat/features/invoicing/liveness_simulated/local_face_liveness_launcher.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

/// Detector que devuelve, en orden, las observaciones de la lista.
class _ScriptedDetector implements FaceDetectionService {
  _ScriptedDetector(this.script);

  final List<FaceObservation> script;
  int jpegs = 0;

  @override
  Future<FaceObservation> detect(CameraFrame frame) async =>
      script.isEmpty ? const FaceObservation(faces: 0) : script.removeAt(0);

  @override
  Future<Uint8List> jpeg(CameraFrame frame) async =>
      Uint8List.fromList([0xff, 0xd8, ++jpegs]);
}

const _front = FaceObservation(
  faces: 1,
  leftEyeOpen: 0.95,
  rightEyeOpen: 0.95,
  yaw: 0,
  widthRatio: 0.5,
);

void main() {
  late FakeCameraFacade camera;
  late _ScriptedDetector detector;
  late DateTime now;
  LivenessResult? result;

  setUp(() {
    camera = FakeCameraFacade();
    now = DateTime.utc(2026, 12, 13, 10);
    result = null;
  });

  // El lanzador no recibe ningun cliente HTTP: no tiene por donde salir a la
  // red. Solo camara y detector.
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await LocalFaceLivenessLauncher(
                cameraFactory: () => camera,
                detector: detector,
                clock: () => now,
              ).start(context, customerId: '');
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    // Sin `pumpAndSettle`: la camara arrancando dibuja un spinner.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  Future<void> frame(WidgetTester tester) async {
    camera.emitFrame();
    await tester.pump();
    await tester.pump();
  }

  test('captura antes de enviar el alta', () {
    expect(
      LocalFaceLivenessLauncher(
        cameraFactory: FakeCameraFacade.new,
        detector: _ScriptedDetector([]),
      ).capturesBeforeSubmit,
      isTrue,
    );
  });

  testWidgets('devuelve el cuadro frontal como JPEG y suelta los demas', (
    tester,
  ) async {
    detector = _ScriptedDetector([
      _front,
      _front,
      const FaceObservation(
        faces: 1,
        leftEyeOpen: 0.05,
        rightEyeOpen: 0.05,
        yaw: 0,
        widthRatio: 0.5,
      ),
      _front,
      const FaceObservation(
        faces: 1,
        leftEyeOpen: 0.9,
        rightEyeOpen: 0.9,
        yaw: 30,
        widthRatio: 0.5,
      ),
    ]);
    await open(tester);

    await frame(tester);
    // El reto de mirar de frente se mide con el reloj inyectado: con el
    // real (y `runAsync`) fallaba en la suite completa.
    now = now.add(const Duration(milliseconds: 700));
    await frame(tester); // El cuadro frontal: el primer JPEG.
    await frame(tester);
    await frame(tester);
    await frame(tester);
    await tester.pumpAndSettle();

    expect(result?.outcome, LivenessOutcome.verified);
    // La foto no sale del lanzador: se descarta al terminar la captura.
    expect(detector.jpegs, 3);
  });

  testWidgets('cancelar no devuelve resultado verificado', (tester) async {
    detector = _ScriptedDetector([]);
    await open(tester);

    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();

    expect(result?.outcome, LivenessOutcome.canceled);
  });
}
