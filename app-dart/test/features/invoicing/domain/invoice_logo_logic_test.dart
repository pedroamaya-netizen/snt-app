import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';

import '../../../support/logo_bytes.dart';

void main() {
  group('logoContentTypeOf', () {
    test('recognizes the format by its bytes', () {
      expect(logoContentTypeOf(pngHeader(10, 10)), 'image/png');
      expect(logoContentTypeOf(jpegHeader(10, 10)), 'image/jpeg');
      expect(logoContentTypeOf(webpHeader(10, 10)), 'image/webp');
      expect(
        logoContentTypeOf(Uint8List.fromList('%PDF-1.7'.codeUnits)),
        isNull,
      );
    });
  });

  group('logoDimensionsOf', () {
    test('reads width and height of the three formats', () {
      expect(logoDimensionsOf(pngHeader(640, 200)), (640, 200));
      expect(logoDimensionsOf(jpegHeader(1024, 768)), (1024, 768));
      expect(logoDimensionsOf(webpHeader(5000, 300)), (5000, 300));
    });

    test('a truncated header is unknown', () {
      expect(logoDimensionsOf(Uint8List.fromList([0xFF, 0xD8, 0xFF])), isNull);
    });
  });

  group('logoFileProblem', () {
    test('a valid image has no problem', () {
      expect(logoFileProblem(pngHeader(4096, 4096)), isNull);
    });

    test('empty, wrong format, too heavy or too wide', () {
      expect(logoFileProblem(Uint8List(0)), logoEmptyMessage);
      expect(
        logoFileProblem(Uint8List.fromList('%PDF-1.7'.codeUnits)),
        logoFormatMessage,
      );
      expect(
        logoFileProblem(pngHeader(10, 10, padding: logoMaxBytes)),
        logoTooHeavyMessage,
      );
      expect(logoFileProblem(webpHeader(4097, 10)), logoTooWideMessage);
      expect(logoFileProblem(jpegHeader(10, 5000)), logoTooWideMessage);
    });
  });

  test('logoFileName follows the type', () {
    expect(logoFileName('image/jpeg'), 'logo.jpg');
    expect(logoFileName('image/webp'), 'logo.webp');
    expect(logoFileName('image/png'), 'logo.png');
  });

  test('isOwnDocumentIssuer compares the RIF without dashes', () {
    expect(isOwnDocumentIssuer('J-40345678-9', 'J403456789'), isTrue);
    expect(isOwnDocumentIssuer('J-00000001-1', 'J403456789'), isFalse);
  });

  group('isLogoTooLight', () {
    /// [count] pixeles iguales, en RGBA.
    List<int> pixels(int count, int r, int g, int b, int a) => [
      for (var i = 0; i < count; i++) ...[r, g, b, a],
    ];

    test('a black logo is not too light', () {
      expect(isLogoTooLight(pixels(100, 0, 0, 0, 255)), isFalse);
    });

    test('a white logo is too light', () {
      expect(isLogoTooLight(pixels(100, 255, 255, 255, 255)), isTrue);
    });

    test('a fully transparent logo is too light', () {
      expect(isLogoTooLight(pixels(100, 0, 0, 0, 0)), isTrue);
      expect(isLogoTooLight(const []), isTrue);
    });

    test('half black and half white is not too light', () {
      expect(
        isLogoTooLight([
          ...pixels(50, 0, 0, 0, 255),
          ...pixels(50, 255, 255, 255, 255),
        ]),
        isFalse,
      );
    });

    test('white on a transparent background is too light', () {
      expect(
        isLogoTooLight([
          ...pixels(80, 0, 0, 0, 0),
          ...pixels(20, 255, 255, 255, 255),
        ]),
        isTrue,
      );
    });

    test('pixels under alpha 32 do not count as visible', () {
      // Negro casi transparente (alfa 31) + blanco: solo cuenta el blanco.
      expect(
        isLogoTooLight([
          ...pixels(50, 0, 0, 0, 31),
          ...pixels(50, 255, 255, 255, 255),
        ]),
        isTrue,
      );
      expect(
        isLogoTooLight([
          ...pixels(50, 0, 0, 0, 32),
          ...pixels(50, 255, 255, 255, 255),
        ]),
        isFalse,
      );
    });

    test('90 % light pixels is the threshold', () {
      expect(
        isLogoTooLight([
          ...pixels(90, 255, 255, 255, 255),
          ...pixels(10, 0, 0, 0, 255),
        ]),
        isTrue,
      );
      expect(
        isLogoTooLight([
          ...pixels(89, 255, 255, 255, 255),
          ...pixels(11, 0, 0, 0, 255),
        ]),
        isFalse,
      );
    });

    test('uses the luminance weights, not the plain average', () {
      // Amarillo puro: luminancia 0.9278, claro. Azul puro: 0.0722, oscuro.
      expect(isLogoTooLight(pixels(10, 255, 255, 0, 255)), isTrue);
      expect(isLogoTooLight(pixels(10, 0, 0, 255, 255)), isFalse);
    });
  });

  group('logoSampleSize', () {
    test('keeps a small image as is', () {
      expect(logoSampleSize(200, 100), (200, 100));
      expect(logoSampleSize(256, 256), (256, 256));
    });

    test('reduces the longest side to 256 keeping the proportion', () {
      expect(logoSampleSize(4096, 1024), (256, 64));
      expect(logoSampleSize(1000, 4000), (64, 256));
    });

    test('never goes under one pixel', () {
      expect(logoSampleSize(4096, 1), (256, 1));
    });
  });
}
