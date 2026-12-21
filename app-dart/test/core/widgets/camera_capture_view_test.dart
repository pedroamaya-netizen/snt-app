import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/camera_capture_view.dart';

class _AspectRatioCameraFacade implements CameraFacade {
  static const previewKey = Key('camera_preview_surface');
  static const double previewAspectRatio = 3 / 4;

  bool _ready = false;

  @override
  bool get isReady => _ready;

  @override
  Widget buildPreview() => const AspectRatio(
    key: previewKey,
    aspectRatio: previewAspectRatio,
    child: ColoredBox(color: Colors.black),
  );

  @override
  Future<void> dispose() async => _ready = false;

  @override
  Future<void> initialize(CameraLens lens, {bool forFrames = false}) async =>
      _ready = true;

  @override
  Future<void> startFrames(ValueChanged<CameraFrame> onFrame) async {}

  @override
  Future<void> stopFrames() async {}

  @override
  Future<Uint8List> takePicture() async => Uint8List(0);
}

void main() {
  testWidgets('conserva la relación de aspecto del sensor en el encuadre', (
    tester,
  ) async {
    final facade = _AspectRatioCameraFacade();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CameraCaptureView(
          facade: facade,
          lens: CameraLens.front,
          shape: CameraFrameShape.circle,
          onCaptured: (_) {},
        ),
      ),
    );
    await tester.pump();

    final previewSize = tester.getSize(
      find.byKey(_AspectRatioCameraFacade.previewKey),
    );
    expect(
      previewSize.aspectRatio,
      closeTo(_AspectRatioCameraFacade.previewAspectRatio, 0.001),
    );
  });
}
