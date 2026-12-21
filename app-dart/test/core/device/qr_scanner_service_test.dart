import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/qr_scanner_service.dart';

const _channel = MethodChannel('com.dlink.seniat/barcode');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  test('manda el cuadro completo, con bytesPerRow para iOS', () async {
    MethodCall? received;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      received = call;
      return ['SENIAT:RIF:V123456789'];
    });

    final codes = await const PlatformQrScannerService().scan(
      CameraFrame(
        bytes: Uint8List(8 * 2),
        width: 1,
        height: 2,
        bytesPerRow: 8,
        rotation: 90,
      ),
    );

    expect(codes, ['SENIAT:RIF:V123456789']);
    expect(received?.method, 'scan');
    final args = received!.arguments as Map<Object?, Object?>;
    expect(args['width'], 1);
    expect(args['height'], 2);
    // Las filas BGRA de iOS pueden traer relleno: sin esto, Vision leeria
    // el cuadro corrido.
    expect(args['bytesPerRow'], 8);
    expect(args['rotation'], 90);
  });

  test('sin codigos devuelve una lista vacia', () async {
    messenger.setMockMethodCallHandler(_channel, (_) async => null);

    final codes = await const PlatformQrScannerService().scan(
      CameraFrame(
        bytes: Uint8List(4),
        width: 1,
        height: 1,
        bytesPerRow: 4,
        rotation: 0,
      ),
    );

    expect(codes, isEmpty);
  });

  test('iOS registra el canal del lector y compila su archivo', () {
    // Sin el registro, cada cuadro lanza MissingPluginException y el lector
    // muestra «Lector no disponible» en todo iPhone (incidencia 2026-12-02).
    final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(delegate, contains('BarcodeScanChannel.register('));

    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    expect(project, contains('BarcodeScanChannel.swift in Sources'));

    final channel = File(
      'ios/Runner/BarcodeScanChannel.swift',
    ).readAsStringSync();
    expect(channel, contains('"com.dlink.seniat/barcode"'));
  });
}
