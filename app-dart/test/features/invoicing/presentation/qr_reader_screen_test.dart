import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/qr_scanner_service.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/presentation/screens/qr_reader_screen.dart';

const _valid = 'seniat://app/certificado?rif=V123456789';
const _proformaId = '3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c';
const _proforma = 'seniat://app/factura?proforma=$_proformaId';
const _noteD = 'eyJ2IjoxLCJ0IjoiTkMifQ';
const _note = 'seniat://app/nota?d=$_noteD';
const _foreign = 'https://ejemplo.com';
const _client = 'SENIAT:RIF:j-40345678-9';
const _rejection =
    'No reconocemos ese código. Pídele al cliente que abra «Mi código para '
    'facturas» en su app.';

/// Lector que contesta lo que diga [onScan].
class _FakeScanner implements QrScannerService {
  _FakeScanner(this.onScan);

  final Future<List<String>> Function(CameraFrame frame) onScan;
  int calls = 0;

  @override
  Future<List<String>> scan(CameraFrame frame) {
    calls++;
    return onScan(frame);
  }
}

void main() {
  late FakeCameraFacade camera;
  late List<Uri> codes;
  late List<String> clients;
  var typed = 0;

  setUp(() {
    camera = FakeCameraFacade();
    codes = [];
    clients = [];
    typed = 0;
  });

  Future<void> pump(
    WidgetTester tester,
    QrScannerService scanner, {
    CameraFacade Function()? factory,
    bool clientOnly = false,
    bool withType = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: QrReaderScreen(
          cameraFactory: factory ?? () => camera,
          scanner: scanner,
          onCode: clientOnly ? null : codes.add,
          onClient: clients.add,
          clientOnly: clientOnly,
          onTypeRif: withType ? () => typed++ : null,
          onBack: () {},
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> frame(WidgetTester tester) async {
    camera.emitFrame();
    await tester.pump();
    await tester.pump();
  }

  testWidgets(
    'el primer QR valido se entrega una sola vez y paran los cuadros',
    (tester) async {
      final scanner = _FakeScanner((_) async => [_valid]);
      await pump(tester, scanner);
      expect(find.text('Escanear código'), findsOneWidget);

      await frame(tester);
      await frame(tester);
      await frame(tester);

      expect(codes, [Uri.parse('/certificado?rif=V123456789')]);
      expect(camera.isStreaming, isFalse);
      expect(scanner.calls, 1);
    },
  );

  testWidgets('el codigo de un cliente entrega su RIF a onClient una vez', (
    tester,
  ) async {
    final scanner = _FakeScanner((_) async => [_client]);
    await pump(tester, scanner);

    await frame(tester);
    await frame(tester);

    expect(clients, ['J403456789']);
    expect(codes, isEmpty);
    expect(camera.isStreaming, isFalse);
    expect(find.text(_rejection), findsNothing);
  });

  testWidgets('un texto que no es codigo de la app muestra el rechazo', (
    tester,
  ) async {
    final scanner = _FakeScanner((_) async => ['hola mundo']);
    await pump(tester, scanner);

    await frame(tester);

    expect(find.text(_rejection), findsOneWidget);
    expect(clients, isEmpty);
    expect(codes, isEmpty);
  });

  testWidgets('clientOnly rechaza el QR del certificado y acepta el cliente', (
    tester,
  ) async {
    var next = [_valid];
    final scanner = _FakeScanner((_) async => next);
    await pump(tester, scanner, clientOnly: true);

    await frame(tester);
    expect(find.text(_rejection), findsOneWidget);
    expect(codes, isEmpty);
    expect(clients, isEmpty);
    expect(camera.isStreaming, isTrue);

    next = [_client];
    await frame(tester);
    expect(clients, ['J403456789']);
  });

  testWidgets('el QR de firma de una proforma entrega su ruta una sola vez', (
    tester,
  ) async {
    final scanner = _FakeScanner(
      (_) async => [
        'seniat://app/factura?proforma=${_proformaId.toUpperCase()}',
      ],
    );
    await pump(tester, scanner);

    await frame(tester);
    await frame(tester);

    expect(codes, [Uri.parse('/factura?proforma=$_proformaId')]);
    expect(camera.isStreaming, isFalse);
    expect(scanner.calls, 1);
  });

  testWidgets('el QR de una nota entrega su ruta una sola vez', (tester) async {
    final scanner = _FakeScanner((_) async => [_note]);
    await pump(tester, scanner);

    await frame(tester);
    await frame(tester);

    expect(codes, [Uri.parse('/nota?d=$_noteD')]);
    expect(camera.isStreaming, isFalse);
    expect(scanner.calls, 1);
  });

  testWidgets('el QR de un despacho entrega su ruta', (tester) async {
    final scanner = _FakeScanner(
      (_) async => ['seniat://app/despacho?d=$_noteD'],
    );
    await pump(tester, scanner);

    await frame(tester);

    expect(codes, [Uri.parse('/despacho?d=$_noteD')]);
  });

  testWidgets('clientOnly rechaza el QR de una nota', (tester) async {
    final scanner = _FakeScanner((_) async => [_note]);
    await pump(tester, scanner, clientOnly: true);

    await frame(tester);

    expect(find.text(_rejection), findsOneWidget);
    expect(codes, isEmpty);
  });

  testWidgets('un QR de nota con otro parametro se rechaza', (tester) async {
    final scanner = _FakeScanner(
      (_) async => ['seniat://app/nota?nota=$_noteD'],
    );
    await pump(tester, scanner);

    await frame(tester);

    expect(find.text(_rejection), findsOneWidget);
    expect(codes, isEmpty);
  });

  testWidgets('clientOnly rechaza el QR de firma de una proforma', (
    tester,
  ) async {
    final scanner = _FakeScanner((_) async => [_proforma]);
    await pump(tester, scanner, clientOnly: true);

    await frame(tester);

    expect(find.text(_rejection), findsOneWidget);
    expect(codes, isEmpty);
    expect(camera.isStreaming, isTrue);
  });

  testWidgets('un QR de proforma con el id malo se rechaza', (tester) async {
    final scanner = _FakeScanner(
      (_) async => ['seniat://app/factura?proforma=123'],
    );
    await pump(tester, scanner);

    await frame(tester);

    expect(find.text(_rejection), findsOneWidget);
    expect(codes, isEmpty);
  });

  testWidgets('Escribir el RIF solo aparece con onTypeRif y lo llama', (
    tester,
  ) async {
    final scanner = _FakeScanner((_) async => const []);
    await pump(tester, scanner);
    expect(find.text('Escribir el RIF'), findsNothing);

    await pump(tester, scanner, withType: true);
    await tester.tap(find.byKey(const Key('qr_reader_type_rif')));

    expect(typed, 1);
  });

  testWidgets('un QR ajeno avisa y sigue leyendo; uno valido despues entra', (
    tester,
  ) async {
    var next = [_foreign];
    final scanner = _FakeScanner((_) async => next);
    await pump(tester, scanner);

    await frame(tester);
    expect(find.text(_rejection), findsOneWidget);
    expect(codes, isEmpty);
    expect(camera.isStreaming, isTrue);

    next = [_valid];
    await frame(tester);
    expect(codes, hasLength(1));
  });

  testWidgets('con un cuadro en lectura no se mandan mas al lector', (
    tester,
  ) async {
    final pending = Completer<List<String>>();
    final scanner = _FakeScanner((_) => pending.future);
    await pump(tester, scanner);

    await frame(tester);
    await frame(tester);
    await frame(tester);
    expect(scanner.calls, 1);

    pending.complete(const []);
    await tester.pump();
    await frame(tester);
    expect(scanner.calls, 2);
  });

  testWidgets('sin permiso de camara muestra el error y Reintentar', (
    tester,
  ) async {
    var attempts = 0;
    final scanner = _FakeScanner((_) async => const []);
    await pump(
      tester,
      scanner,
      factory: () {
        attempts++;
        return attempts == 1
            ? FakeCameraFacade(failOnInitialize: CameraFailure.permissionDenied)
            : camera;
      },
    );

    expect(find.text('Sin permiso para la cámara'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Reintentar'), findsNothing);
    expect(find.text('Escanear código'), findsOneWidget);
    expect(camera.isStreaming, isTrue);
  });

  testWidgets('sin el canal nativo avisa que el lector no esta disponible', (
    tester,
  ) async {
    final scanner = _FakeScanner((_) => throw MissingPluginException());
    await pump(tester, scanner);

    await frame(tester);

    expect(
      find.text(
        'El lector de códigos todavía no está disponible en este teléfono.',
      ),
      findsOneWidget,
    );
    expect(codes, isEmpty);
  });
}
