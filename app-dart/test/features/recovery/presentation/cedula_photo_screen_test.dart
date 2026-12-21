import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/image_picker_service.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/device/text_recognition_service.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/recovery/domain/cedula_photo.dart';
import 'package:seniat/features/recovery/presentation/screens/cedula_photo_screen.dart';

import '../../../support/tiny_png.dart';

const _cedula = '''
REPÚBLICA BOLIVARIANA DE VENEZUELA
CÉDULA DE IDENTIDAD
V 25.244.954
VENEZOLANO
12/05/1990
''';

class _Text implements TextRecognitionService {
  _Text(this.text);

  String text;

  @override
  Future<String> recognize(CameraFrame frame) async => text;
}

class _Permissions implements PermissionService {
  _Permissions(this.outcome);

  final PermissionOutcome outcome;

  @override
  Future<PermissionOutcome> requestCamera() async => outcome;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Picker implements ImagePickerService {
  PickedImage? next;
  int calls = 0;

  @override
  Future<PickedImage?> pickImage() async {
    calls++;
    return next;
  }
}

/// Camara que cuenta cuantas veces se abrio.
class _Camera extends FakeCameraFacade {
  _Camera({super.failOnInitialize});

  int opened = 0;

  @override
  Future<void> initialize(CameraLens lens, {bool forFrames = false}) {
    opened++;
    return super.initialize(lens, forFrames: forFrames);
  }
}

void main() {
  const process = ProcessStep(name: 'Activa tu cuenta', step: 1, total: 3);
  late _Camera camera;
  late _Text text;
  late _Picker picker;
  CedulaPhoto? sent;
  String? sendError;

  Future<void> pump(
    WidgetTester tester, {
    PermissionOutcome permission = PermissionOutcome.granted,
    Duration timeout = CedulaPhotoScreen.defaultTimeout,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cameraFacadeFactoryProvider.overrideWithValue(() => camera),
          textRecognitionServiceProvider.overrideWithValue(text),
          permissionServiceProvider.overrideWithValue(_Permissions(permission)),
          imagePickerServiceProvider.overrideWithValue(picker),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: CedulaPhotoScreen(
            process: process,
            expectedLetter: 'V',
            expectedNumber: '25244954',
            timeout: timeout,
            onContinue: (photo) async {
              sent = photo;
              return sendError;
            },
          ),
        ),
      ),
    );
    // Arranque de la camara, despues del primer cuadro.
    await tester.pump();
    await tester.pump();
  }

  /// Entrega un cuadro y deja terminar su lectura.
  Future<void> frame(WidgetTester tester) async {
    camera.emitFrame();
    await tester.pump();
    await tester.pump();
  }

  Future<void> frames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await frame(tester);
    }
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(Key(key));
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await tester.pump();
    await tester.pump();
  }

  bool enabled(WidgetTester tester, String key) =>
      tester
          .widget<ButtonStyleButton>(
            find.descendant(
              of: find.byKey(Key(key)),
              matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
            ),
          )
          .onPressed !=
      null;

  setUp(() {
    camera = _Camera();
    text = _Text(_cedula);
    picker = _Picker();
    sent = null;
    sendError = null;
  });

  testWidgets('la cámara arranca sola y muestra el diseño', (tester) async {
    await pump(tester);

    expect(find.text('Sube una foto de tu cédula'), findsOneWidget);
    expect(find.text('Ubica tu cédula en el recuadro'), findsOneWidget);
    expect(find.text('Solo el frente'), findsOneWidget);
    expect(find.text('Subir desde la galería'), findsOneWidget);
    expect(find.text('JPG o PNG, hasta 5 MB.'), findsOneWidget);
    expect(find.text('Tomar otra foto'), findsNothing);
    expect(camera.isStreaming, isTrue);
    expect(enabled(tester, 'cedula_photo_continue'), isFalse);
  });

  testWidgets('con la cédula escrita en el recuadro, la foto se toma sola', (
    tester,
  ) async {
    await pump(tester);

    await frame(tester);
    expect(
      find.text('Quédate quieto, buscando la mejor toma…'),
      findsOneWidget,
    );
    expect(find.text('Foto recibida'), findsNothing);

    await frames(tester, 2);
    expect(find.text('Foto recibida'), findsOneWidget);
    expect(find.byKey(const Key('cedula_photo_image')), findsOneWidget);
    expect(camera.isStreaming, isFalse);
    expect(camera.isReady, isFalse, reason: 'la cámara se apaga');
    expect(find.text('Tomar otra foto'), findsOneWidget);

    await tapKey(tester, 'cedula_photo_continue');
    expect(sent, isNotNull);
    expect(sent!.format, CedulaPhotoFormat.png);
  });

  testWidgets('otra cédula no se fotografía: avisa y sigue buscando', (
    tester,
  ) async {
    text.text = _cedula.replaceFirst('25.244.954', '10.000.008');
    await pump(tester);

    await frames(tester, 3);
    expect(find.text('Foto recibida'), findsNothing);
    expect(
      find.text('La cédula del recuadro no es la que escribiste. Usa la tuya.'),
      findsOneWidget,
    );
    expect(camera.isStreaming, isTrue);

    text.text = _cedula;
    await frames(tester, 3);
    expect(find.text('Foto recibida'), findsOneWidget);
    expect(find.byKey(const Key('cedula_photo_error')), findsNothing);
  });

  testWidgets('un texto que no es una cédula no captura', (tester) async {
    text.text = 'LICENCIA DE CONDUCIR';
    await pump(tester);

    await frames(tester, 4);
    expect(find.text('Ubica tu cédula en el recuadro'), findsOneWidget);
    expect(find.text('Foto recibida'), findsNothing);
  });

  testWidgets('«Tomar otra foto» vuelve a la cámara', (tester) async {
    await pump(tester);
    await frames(tester, 3);
    expect(camera.opened, 1);

    await tapKey(tester, 'cedula_photo_retake');

    expect(camera.opened, 2);
    expect(camera.isStreaming, isTrue);
    expect(find.text('Foto recibida'), findsNothing);
    expect(enabled(tester, 'cedula_photo_continue'), isFalse);
  });

  group('galería', () {
    testWidgets('una foto válida queda recibida', (tester) async {
      picker.next = PickedImage(bytes: kTinyPng, name: 'cedula.png');
      await pump(tester);

      await tapKey(tester, 'cedula_photo_gallery');

      expect(picker.calls, 1);
      expect(camera.isStreaming, isFalse);
      expect(find.text('Foto recibida'), findsOneWidget);
      expect(enabled(tester, 'cedula_photo_continue'), isTrue);
    });

    testWidgets('un JPG dañado no se da por recibido', (tester) async {
      picker.next = PickedImage(
        bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]),
        name: 'cedula.jpg',
      );
      await pump(tester);

      await tapKey(tester, 'cedula_photo_gallery');
      // El codec real falla fuera del reloj falso del test.
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }

      expect(
        find.text(
          'No pudimos abrir esa foto. Elige otra o tómala con la cámara.',
        ),
        findsOneWidget,
      );
      expect(find.text('Foto recibida'), findsNothing);
      expect(find.text('Intentar de nuevo'), findsOneWidget);
      expect(enabled(tester, 'cedula_photo_continue'), isFalse);
    });

    testWidgets('otro formato avisa y la cámara sigue buscando', (
      tester,
    ) async {
      picker.next = PickedImage(
        bytes: Uint8List.fromList('GIF89a'.codeUnits),
        name: 'cedula.gif',
      );
      await pump(tester);

      await tapKey(tester, 'cedula_photo_gallery');

      expect(find.text('Usa una foto en formato JPG o PNG.'), findsOneWidget);
      expect(find.text('Foto recibida'), findsNothing);
      expect(camera.isStreaming, isTrue);
    });

    testWidgets('más de 5 MB avisa con el límite', (tester) async {
      picker.next = PickedImage(
        bytes: Uint8List(CedulaPhoto.maxBytes + 1)..setAll(0, kTinyPng),
        name: 'cedula.png',
      );
      await pump(tester);

      await tapKey(tester, 'cedula_photo_gallery');

      expect(
        find.text('La foto pesa más de 5 MB. Elige una más liviana.'),
        findsOneWidget,
      );
    });

    testWidgets('cerrar el selector sin elegir vuelve a la cámara', (
      tester,
    ) async {
      await pump(tester);

      await tapKey(tester, 'cedula_photo_gallery');

      expect(camera.opened, 2);
      expect(camera.isStreaming, isTrue);
      expect(find.byKey(const Key('cedula_photo_error')), findsNothing);
    });

    testWidgets('reemplaza una foto ya tomada', (tester) async {
      await pump(tester);
      await frames(tester, 3);
      picker.next = PickedImage(bytes: kTinyPng, name: 'otra.png');

      await tapKey(tester, 'cedula_photo_gallery');
      await tapKey(tester, 'cedula_photo_continue');

      expect(sent!.bytes, kTinyPng);
    });
  });

  group('sin cámara', () {
    testWidgets('sin permiso ofrece la galería', (tester) async {
      await pump(tester, permission: PermissionOutcome.denied);

      expect(
        find.text(
          'Sin permiso de cámara no podemos tomar la foto. '
          'Súbela desde la galería.',
        ),
        findsOneWidget,
      );
      expect(camera.opened, 0);
      expect(find.text('Intentar de nuevo'), findsOneWidget);
      expect(enabled(tester, 'cedula_photo_gallery'), isTrue);
    });

    testWidgets('si la cámara falla lo dice', (tester) async {
      camera = _Camera(failOnInitialize: CameraFailure.unknown);
      await pump(tester);

      expect(
        find.text('No pudimos abrir la cámara. Sube la foto desde la galería.'),
        findsOneWidget,
      );
    });

    testWidgets('al vencer el tiempo apaga la cámara y deja reintentar', (
      tester,
    ) async {
      text.text = '';
      await pump(tester, timeout: const Duration(seconds: 5));

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(camera.isStreaming, isFalse);
      expect(
        find.text(
          'No logramos tomar la foto. Intenta de nuevo o súbela desde la '
          'galería.',
        ),
        findsOneWidget,
      );

      await tapKey(tester, 'cedula_photo_retake');
      expect(camera.isStreaming, isTrue);
      expect(find.byKey(const Key('cedula_photo_error')), findsNothing);
    });
  });

  testWidgets('el error del envío se muestra y la foto se conserva', (
    tester,
  ) async {
    sendError = 'No pudimos enviar la foto. Intenta de nuevo.';
    await pump(tester);
    await frames(tester, 3);

    await tapKey(tester, 'cedula_photo_continue');

    expect(find.text(sendError!), findsOneWidget);
    expect(find.text('Foto recibida'), findsOneWidget);
    expect(enabled(tester, 'cedula_photo_continue'), isTrue);
  });

  testWidgets('cabe en 320 px con la letra al 160 %', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cameraFacadeFactoryProvider.overrideWithValue(() => camera),
          textRecognitionServiceProvider.overrideWithValue(text),
          permissionServiceProvider.overrideWithValue(
            _Permissions(PermissionOutcome.granted),
          ),
          imagePickerServiceProvider.overrideWithValue(picker),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: CedulaPhotoScreen(
            process: process,
            expectedLetter: 'V',
            expectedNumber: '25244954',
            onContinue: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await frames(tester, 1);

    expect(tester.takeException(), isNull);
  });
}
