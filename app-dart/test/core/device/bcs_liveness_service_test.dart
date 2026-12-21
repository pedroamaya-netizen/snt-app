import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/bcs_liveness_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dlink.seniat/bcs');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return 'DONE';
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('PlatformBcsLivenessService.verify', () {
    test('envia el codigo y el ambiente al bridge nativo', () async {
      const service = PlatformBcsLivenessService(environment: 'staging');

      final result = await service.verify('trx-code');

      expect(result, BcsVerificationResult.done);
      expect(calls.single.method, 'faceVerify');
      expect(calls.single.arguments, {
        'code': 'trx-code',
        'environment': 'staging',
      });
    });

    test('envia el ambiente vacio para usar el default del SDK', () async {
      const service = PlatformBcsLivenessService(environment: '');

      await service.verify('trx-code');

      expect(
        (calls.single.arguments as Map<Object?, Object?>)['environment'],
        '',
      );
    });
  });
}
