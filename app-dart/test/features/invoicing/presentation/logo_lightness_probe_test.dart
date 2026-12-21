import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/presentation/logo_lightness_probe.dart';

/// Un PNG de [width] x [height] pintado con [paint] sobre transparente.
Future<Uint8List> _png(
  int width,
  int height,
  void Function(Canvas canvas, Size size) paint,
) async {
  final recorder = ui.PictureRecorder();
  final size = Size(width.toDouble(), height.toDouble());
  paint(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

void _fill(Canvas canvas, Rect rect, Color color) =>
    canvas.drawRect(rect, Paint()..color = color);

void main() {
  testWidgets('decodes the logo and tells a white one from a black one', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final black = await _png(
        40,
        20,
        (c, s) => _fill(c, Offset.zero & s, const Color(0xFF000000)),
      );
      final white = await _png(
        40,
        20,
        (c, s) => _fill(c, Offset.zero & s, const Color(0xFFFFFFFF)),
      );
      final transparent = await _png(40, 20, (c, s) {});

      expect(await probeLogoLightness(black), isFalse);
      expect(await probeLogoLightness(white), isTrue);
      expect(await probeLogoLightness(transparent), isTrue);
    });
  });

  testWidgets('a big logo is sampled down and keeps its proportions', (
    tester,
  ) async {
    await tester.runAsync(() async {
      // Mitad izquierda negra y mitad derecha blanca: reducida sigue
      // siendo mitad y mitad, no muy clara.
      final half = await _png(1200, 300, (c, s) {
        _fill(c, const Rect.fromLTWH(0, 0, 600, 300), const Color(0xFF000000));
        _fill(
          c,
          const Rect.fromLTWH(600, 0, 600, 300),
          const Color(0xFFFFFFFF),
        );
      });

      expect(await probeLogoLightness(half), isFalse);
    });
  });

  testWidgets('bytes that are not an image are not too light', (
    tester,
  ) async {
    await tester.runAsync(() async {
      expect(
        await probeLogoLightness(Uint8List.fromList([1, 2, 3, 4])),
        isFalse,
      );
    });
  });
}
