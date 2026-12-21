import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
import 'package:seniat/core/device/text_recognition_service.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/recovery/presentation/screens/cedula_scan_screen.dart';

import '../../../support/tiny_png.dart';

const _cedula = '''
REPÚBLICA BOLIVARIANA DE VENEZUELA
CÉDULA DE IDENTIDAD
V 25.244.954
VENEZOLANO
12/05/1990
''';

class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async {}
}

class _Text implements TextRecognitionService {
  _Text(this.text);

  String text;
  int calls = 0;
  bool fails = false;

  @override
  Future<String> recognize(CameraFrame frame) async {
    calls++;
    if (fails) throw PlatformException(code: 'OCR_FAILED');
    return text;
  }
}

class _Permissions implements PermissionService {
  _Permissions(this.outcome);

  final PermissionOutcome outcome;

  @override
  Future<PermissionOutcome> requestCamera() async => outcome;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Runtime implements RuntimeEnvironmentService {
  const _Runtime({required this.emulator});

  final bool emulator;

  @override
  Future<bool> isEmulator() async => emulator;

  @override
  Future<AppSignatureStatus> signatureStatus() async =>
      AppSignatureStatus.official;

  @override
  Future<Set<EnvironmentSignal>> environmentSignals() async => const {};
}

void main() {
  const process = ProcessStep(name: 'Recuperación', step: 1, total: 6);
  late FakeCameraFacade camera;
  late _Text text;
  (String, String)? read;
  String? sentCaptcha;
  String? captchaError;

  /// Escribe el captcha, si la pantalla lo pide, y toca "Continuar".
  Future<void> submit(WidgetTester tester) async {
    final captcha = find.byKey(const Key('login_captcha_field'));
    if (captcha.evaluate().isNotEmpty) {
      await tester.enterText(captcha, 'gyq8jz');
      await tester.pump();
    }
    final button = find.byKey(const Key('cedula_manual_continue'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
  }

  Future<void> pump(
    WidgetTester tester, {
    PermissionOutcome permission = PermissionOutcome.granted,
    bool emulator = false,
    Duration timeout = CedulaScanScreen.defaultTimeout,
    bool requiresCaptcha = true,
  }) async {
    read = null;
    captchaError = null;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          captchaProvider.overrideWith(_ReadyCaptcha.new),
          cameraFacadeFactoryProvider.overrideWithValue(() => camera),
          textRecognitionServiceProvider.overrideWithValue(text),
          permissionServiceProvider.overrideWithValue(_Permissions(permission)),
          runtimeEnvironmentServiceProvider.overrideWithValue(
            _Runtime(emulator: emulator),
          ),
          emulatorCedulaScanShortcutEnabledProvider.overrideWithValue(emulator),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: CedulaScanScreen(
            process: process,
            timeout: timeout,
            requiresCaptcha: requiresCaptcha,
            onContinue: (letter, number, captchaCode) async {
              read = (letter, number);
              sentCaptcha = captchaCode;
              return captchaError;
            },
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> scan(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('cedula_scan_button')));
    await tester.pump();
    await tester.pump();
  }

  /// Entrega un cuadro y deja terminar su lectura.
  Future<void> frame(WidgetTester tester) async {
    camera.emitFrame();
    await tester.pump();
  }

  setUp(() {
    camera = FakeCameraFacade();
    text = _Text(_cedula);
  });

  testWidgets('muestra el diseño antes de escanear', (tester) async {
    await pump(tester);

    expect(find.text('Escanea tu cédula'), findsOneWidget);
    expect(find.text('Encuadra la cédula aquí'), findsOneWidget);
    expect(find.text('Sin reflejos'), findsOneWidget);
    expect(find.text('Escribir el número'), findsOneWidget);
  });

  testWidgets('tres cuadros iguales capturan y siguen solos, sin guardar '
      'ninguna foto', (tester) async {
    await pump(tester);
    await scan(tester);

    expect(camera.isStreaming, isTrue);
    expect(find.text('Leyendo tus datos…'), findsOneWidget);

    await frame(tester);
    await frame(tester);
    expect(find.text('Cédula capturada'), findsNothing);

    await frame(tester);
    await tester.pump();
    expect(find.text('Cédula capturada'), findsOneWidget);
    expect(camera.isStreaming, isFalse);
    expect(read, isNull);

    await tester.pump(CedulaScanScreen.capturedFor);
    await tester.pumpAndSettle();
    expect(read, isNull, reason: 'la persona revisa el numero antes de seguir');
    expect(find.text('Escribe tu número de cédula'), findsOneWidget);
    expect(
      find.text('Revisa que sea el mismo de tu cédula de identidad.'),
      findsOneWidget,
    );
    expect(find.text('25244954'), findsOneWidget);

    await submit(tester);
    expect(read, ('V', '25244954'));
    expect(sentCaptcha, 'GYQ8JZ');
  });

  testWidgets('se corrige un dígito mal leído antes de seguir', (tester) async {
    await pump(tester);
    await scan(tester);
    await frame(tester);
    await frame(tester);
    await frame(tester);
    await tester.pump();
    await tester.pump(CedulaScanScreen.capturedFor);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('cedula_number_field')),
        matching: find.byType(EditableText),
      ),
      '25244984',
    );
    await submit(tester);

    expect(read, ('V', '25244984'));
  });

  testWidgets('la cédula de extranjero conserva su letra', (tester) async {
    text.text = _cedula.replaceFirst('V 25.244.954', 'E 81.234.567');
    await pump(tester);
    await scan(tester);
    await frame(tester);
    await frame(tester);
    await frame(tester);
    await tester.pump();
    await tester.pump(CedulaScanScreen.capturedFor);
    await tester.pumpAndSettle();

    await submit(tester);

    expect(read, ('E', '81234567'));
  });

  testWidgets('"Prefiero escanear" permite leerla otra vez', (tester) async {
    await pump(tester);
    await scan(tester);
    await frame(tester);
    await frame(tester);
    await frame(tester);
    await tester.pump();
    await tester.pump(CedulaScanScreen.capturedFor);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cedula_back_to_scan')));
    await tester.pumpAndSettle();
    expect(find.text('Escanea tu cédula'), findsOneWidget);
    expect(find.text('Cédula capturada'), findsNothing);

    await scan(tester);
    await frame(tester);
    await frame(tester);
    expect(find.text('Cédula capturada'), findsNothing);
    await frame(tester);
    await tester.pump();
    expect(find.text('Cédula capturada'), findsOneWidget);

    await tester.pump(CedulaScanScreen.capturedFor);
    await tester.pumpAndSettle();
  });

  testWidgets('otro documento no se captura', (tester) async {
    text.text = '$_cedula\nLICENCIA DE CONDUCIR';
    await pump(tester);
    await scan(tester);

    for (var i = 0; i < 5; i++) {
      await frame(tester);
    }

    expect(find.text('Cédula capturada'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no lee dos cuadros a la vez', (tester) async {
    await pump(tester);
    await scan(tester);

    camera
      ..emitFrame()
      ..emitFrame();
    await tester.pump();

    expect(text.calls, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('un cuadro que falla no detiene la lectura', (tester) async {
    text.fails = true;
    await pump(tester);
    await scan(tester);

    await frame(tester);

    expect(camera.isStreaming, isTrue);
    expect(find.byKey(const Key('cedula_scan_error')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sin lectura a tiempo ofrece escribir el número', (tester) async {
    await pump(tester, timeout: const Duration(seconds: 1));
    await scan(tester);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('cedula_scan_error')), findsOneWidget);
    expect(camera.isStreaming, isFalse);
  });

  testWidgets('sin permiso de cámara lo dice y no abre la cámara', (
    tester,
  ) async {
    await pump(tester, permission: PermissionOutcome.denied);
    await scan(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('cedula_scan_error')), findsOneWidget);
    expect(camera.isReady, isFalse);
  });

  testWidgets('si la cámara no abre lo dice', (tester) async {
    camera = FakeCameraFacade(failOnInitialize: CameraFailure.noCamera);
    await pump(tester);
    await scan(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('cedula_scan_error')), findsOneWidget);
  });

  testWidgets('salir de la pantalla libera la cámara', (tester) async {
    await pump(tester);
    await scan(tester);
    expect(camera.isReady, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(camera.isReady, isFalse);
  });

  testWidgets('en el simulador lee una cédula de demo sin cámara', (
    tester,
  ) async {
    await pump(tester, emulator: true);
    await scan(tester);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump();
    expect(find.text('Cédula capturada'), findsOneWidget);
    expect(camera.isReady, isFalse);

    await tester.pump(CedulaScanScreen.capturedFor);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('cedula_number_field')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      '12345678',
    );

    await submit(tester);
    expect(read, ('V', '12345678'));
  });

  group('escribir el número', () {
    Future<void> toManual(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('cedula_manual_button')));
      await tester.pumpAndSettle();
    }

    Finder field() => find.descendant(
      of: find.byKey(const Key('cedula_number_field')),
      matching: find.byType(EditableText),
    );

    bool enabled(WidgetTester tester) =>
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.byKey(const Key('cedula_manual_continue')),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed !=
        null;

    testWidgets('pide entre 6 y 8 dígitos y el captcha', (tester) async {
      await pump(tester);
      await toManual(tester);

      expect(find.text('Escribe tu número de cédula'), findsOneWidget);
      await tester.enterText(field(), '12345');
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'GYQ8JZ',
      );
      await tester.pump();
      expect(enabled(tester), isFalse, reason: 'faltan digitos');

      await tester.enterText(field(), '123456789');
      await tester.enterText(find.byKey(const Key('login_captcha_field')), '');
      await tester.pump();
      expect(enabled(tester), isFalse, reason: 'falta el captcha');

      await submit(tester);
      expect(read, ('V', '12345678'));
    });

    testWidgets('un captcha errado se muestra y se limpia', (tester) async {
      await pump(tester);
      captchaError = 'El código de verificación no coincide. Intenta de nuevo.';
      await toManual(tester);
      await tester.enterText(field(), '12345678');

      await submit(tester);
      await tester.pumpAndSettle();

      expect(find.text(captchaError!), findsOneWidget);
      expect(enabled(tester), isFalse, reason: 'hay que escribirlo otra vez');
    });

    testWidgets('desde una empresa no pide captcha: basta la cédula', (
      tester,
    ) async {
      await pump(tester, requiresCaptcha: false);
      await toManual(tester);

      expect(find.byKey(const Key('login_captcha_field')), findsNothing);
      await tester.enterText(field(), '17855550');
      await tester.pump();
      expect(enabled(tester), isTrue);

      await submit(tester);
      expect(read, ('V', '17855550'));
      expect(sentCaptcha, isEmpty);
    });

    testWidgets('sin captcha, el error va en un aviso', (tester) async {
      await pump(tester, requiresCaptcha: false);
      captchaError = 'Usted ya completó este proceso.';
      await toManual(tester);
      await tester.enterText(field(), '17855550');

      await submit(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cedula_open_error')), findsOneWidget);
      expect(find.text(captchaError!), findsOneWidget);
      expect(enabled(tester), isTrue, reason: 'se puede volver a intentar');
    });

    testWidgets('si el backend pide el captcha, aparece con el foco y el '
        'error sigue en el aviso', (tester) async {
      await pump(tester, requiresCaptcha: false);
      captchaError = 'Usted ya completó este proceso.';
      await toManual(tester);
      await tester.enterText(field(), '17855550');
      await submit(tester);
      await tester.pumpAndSettle();

      // La respuesta encendio el aviso: la ruta vuelve a armar la pantalla
      // con el captcha.
      await pump(tester);
      await tester.pumpAndSettle();

      final captcha = find.descendant(
        of: find.byKey(const Key('login_captcha_field')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(captcha).focusNode.hasFocus, isTrue);
      expect(find.byKey(const Key('cedula_open_error')), findsOneWidget);
      expect(
        find.byKey(const Key('login_captcha_error_message')),
        findsNothing,
      );
      expect(enabled(tester), isFalse, reason: 'falta el captcha');
    });

    testWidgets('se puede volver a escanear', (tester) async {
      await pump(tester);
      await toManual(tester);

      await tester.tap(find.byKey(const Key('cedula_back_to_scan')));
      await tester.pumpAndSettle();

      expect(find.text('Escanea tu cédula'), findsOneWidget);
    });
  });
}
