import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/face_detection_service.dart';
import 'package:seniat/features/invoicing/liveness_simulated/domain/liveness_challenges.dart';
import 'package:seniat/features/invoicing/liveness_simulated/presentation/simulated_liveness_screen.dart';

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
  late List<LivenessCapture> finished;
  late int canceled;
  late DateTime now;

  setUp(() {
    camera = FakeCameraFacade();
    finished = [];
    canceled = 0;
    now = DateTime(2026, 11, 13, 12);
  });

  Future<void> pump(WidgetTester tester, FaceDetectionService detector) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SimulatedLivenessScreen(
            camera: camera,
            detector: detector,
            onFinished: finished.add,
            onCancel: () => canceled++,
            clock: () => now,
          ),
        ),
      );

  /// Entrega un cuadro y deja correr la deteccion.
  Future<void> frame(WidgetTester tester, {int advanceMs = 0}) async {
    now = now.add(Duration(milliseconds: advanceMs));
    camera.emitFrame();
    await tester.pump();
    await tester.pump();
  }

  testWidgets('superar los tres retos entrega tres fotos y los resultados', (
    tester,
  ) async {
    final detector = _ScriptedDetector([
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
    await pump(tester, detector);
    await tester.pump();
    expect(camera.isStreaming, isTrue);

    await frame(tester);
    expect(find.text('Quédate quieto un momento'), findsOneWidget);
    await frame(tester, advanceMs: 700);
    expect(find.text('Ahora parpadea'), findsOneWidget);
    await frame(tester, advanceMs: 100);
    await frame(tester, advanceMs: 100);
    expect(find.text('Gira la cabeza hacia un lado'), findsOneWidget);
    await frame(tester, advanceMs: 300);

    expect(finished, hasLength(1));
    expect(finished.single.frames, hasLength(3));
    expect(finished.single.challenges.every((c) => c.passed), isTrue);
    expect(camera.isStreaming, isFalse);

    finished.single.discard();
    expect(finished.single.frames, isEmpty);
  });

  testWidgets('cancelar avisa sin entregar nada', (tester) async {
    await pump(tester, _ScriptedDetector([]));
    await tester.pump();
    await tester.tap(find.byTooltip('Cancelar'));
    expect(canceled, 1);
    expect(finished, isEmpty);
  });

  testWidgets('sin permiso de camara lo explica y deja volver', (tester) async {
    camera = FakeCameraFacade(failOnInitialize: CameraFailure.permissionDenied);
    await pump(tester, _ScriptedDetector([]));
    await tester.pump();
    expect(find.textContaining('No tenemos permiso'), findsOneWidget);
    await tester.tap(find.text('Volver'));
    expect(canceled, 1);
  });

  testWidgets('al vencer el tiempo entrega los retos sin superar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SimulatedLivenessScreen(
          camera: camera,
          detector: _ScriptedDetector([]),
          onFinished: finished.add,
          onCancel: () => canceled++,
          timeLimit: const Duration(seconds: 2),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(finished, hasLength(1));
    expect(finished.single.challenges.map((c) => c.passed), [
      false,
      false,
      false,
    ]);
  });

  testWidgets('aguanta 320 px con la tipografia al 160 %', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: SimulatedLivenessScreen(
          camera: camera,
          detector: _ScriptedDetector([]),
          onFinished: finished.add,
          onCancel: () {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
