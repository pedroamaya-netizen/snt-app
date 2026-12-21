import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseSignatureStatus', () {
    test('mapea los tres valores conocidos', () {
      expect(parseSignatureStatus('official'), AppSignatureStatus.official);
      expect(
        parseSignatureStatus('unofficial'),
        AppSignatureStatus.unofficial,
      );
      expect(parseSignatureStatus('unknown'), AppSignatureStatus.unknown);
    });

    test('un valor raro o nulo es unknown', () {
      expect(parseSignatureStatus('otra-cosa'), AppSignatureStatus.unknown);
      expect(parseSignatureStatus(42), AppSignatureStatus.unknown);
      expect(parseSignatureStatus(null), AppSignatureStatus.unknown);
    });
  });

  test('solo official permite operaciones sensibles', () {
    expect(AppSignatureStatus.official.allowsSensitive, isTrue);
    expect(AppSignatureStatus.unofficial.allowsSensitive, isFalse);
    expect(AppSignatureStatus.unknown.allowsSensitive, isFalse);
  });

  test('en debug devuelve official sin invocar el canal', () async {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('com.dlink.seniat/runtime');
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return 'unofficial';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final status = await const PlatformRuntimeEnvironmentService()
        .signatureStatus();

    expect(status, AppSignatureStatus.official);
    expect(calls, isEmpty);
  });

  group('environmentSignals', () {
    const channel = MethodChannel('com.dlink.seniat/runtime');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    void mock(Future<Object?> Function(MethodCall call) handler) {
      messenger.setMockMethodCallHandler(channel, handler);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }

    test('mapea la lista del canal', () async {
      mock((call) async => ['debugger', 'emulator']);

      final signals = await const PlatformRuntimeEnvironmentService()
          .environmentSignals();

      expect(signals, {
        EnvironmentSignal.debugger,
        EnvironmentSignal.emulator,
      });
    });

    test('PlatformException es vacio', () async {
      mock((call) async => throw PlatformException(code: 'x'));

      expect(
        await const PlatformRuntimeEnvironmentService().environmentSignals(),
        isEmpty,
      );
    });

    test('MissingPluginException es vacio', () async {
      mock((call) async => throw MissingPluginException());

      expect(
        await const PlatformRuntimeEnvironmentService().environmentSignals(),
        isEmpty,
      );
    });

    test('null es vacio', () async {
      mock((call) async => null);

      expect(
        await const PlatformRuntimeEnvironmentService().environmentSignals(),
        isEmpty,
      );
    });

    testWidgets('un lado nativo que no responde es vacio a los 2 s', (
      tester,
    ) async {
      // Reloj falso de testWidgets: el canal nunca contesta.
      final never = Completer<Object?>();
      mock((call) => never.future);

      Set<EnvironmentSignal>? signals;
      unawaited(
        const PlatformRuntimeEnvironmentService().environmentSignals().then(
          (value) => signals = value,
        ),
      );

      await tester.pump(const Duration(milliseconds: 1999));
      expect(signals, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(signals, isEmpty);
    });
  });
}
