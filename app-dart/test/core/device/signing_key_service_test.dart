import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

const _prompt = SigningKeyPrompt(
  title: 'Firmar la factura',
  subtitle: 'Confirma que eres tú',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = PlatformSigningKeyService();
  const channel = MethodChannel(PlatformSigningKeyService.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void mock(Future<Object?>? Function(MethodCall call)? handler) =>
      messenger.setMockMethodCallHandler(channel, handler);

  tearDown(() => mock(null));

  DeviceKeyFailure failureOf(Result<Object?> result) =>
      (result as Error<Object?>).failure as DeviceKeyFailure;

  test('a missing implementation is unsupported', () async {
    mock(null);

    final result = await service.generate('a');

    expect(failureOf(result).reason, DeviceKeyFailureReason.unsupported);
  });

  test('NOT_AUTHENTICATED maps to a typed failure', () async {
    mock((_) async => throw PlatformException(code: 'NOT_AUTHENTICATED'));

    final result = await service.sign('a', Uint8List(1), prompt: _prompt);

    final failure = failureOf(result);
    expect(failure.reason, DeviceKeyFailureReason.notAuthenticated);
    expect(failure.code, 'NOT_AUTHENTICATED');
  });

  for (final (code, reason) in const [
    ('USER_CANCELED', DeviceKeyFailureReason.canceled),
    ('KEY_INVALIDATED', DeviceKeyFailureReason.invalidated),
    ('KEY_NOT_FOUND', DeviceKeyFailureReason.notFound),
    ('NO_LOCK_SCREEN', DeviceKeyFailureReason.unsupported),
    ('NO_BIOMETRICS', DeviceKeyFailureReason.unsupported),
    ('LOCKED_OUT', DeviceKeyFailureReason.failed),
    ('DEVICE_KEY_FAILED', DeviceKeyFailureReason.failed),
  ]) {
    test('$code maps to $reason and keeps the code', () async {
      mock((_) async => throw PlatformException(code: code));

      final failure = failureOf(
        await service.sign('a', Uint8List(1), prompt: _prompt),
      );

      expect(failure.reason, reason);
      expect(failure.code, code);
    });
  }

  test('NO_BIOMETRICS asks to enroll a fingerprint or face', () async {
    mock((_) async => throw PlatformException(code: 'NO_BIOMETRICS'));

    final failure = failureOf(await service.generate('a'));

    expect(failure.message, contains('Registra tu huella o tu rostro'));
  });

  test('generate and sign send alias, bytes and the prompt texts', () async {
    final calls = <MethodCall>[];
    mock((call) async {
      calls.add(call);
      return Uint8List.fromList([9, 8, 7]);
    });

    final spki = await service.generate('seniat_invoicing_V1_ab');
    final sig = await service.sign(
      'seniat_invoicing_V1_ab',
      Uint8List.fromList([1]),
      prompt: _prompt,
    );

    expect((spki as Success<Uint8List>).value, [9, 8, 7]);
    expect((sig as Success<Uint8List>).value, [9, 8, 7]);
    expect(calls.map((c) => c.method), ['generate', 'sign']);
    expect(calls.first.arguments, {'alias': 'seniat_invoicing_V1_ab'});
    final args = calls.last.arguments as Map;
    expect(args['bytes'], [1]);
    expect(args['title'], 'Firmar la factura');
    expect(args['subtitle'], 'Confirma que eres tú');
    expect(args['cancel'], 'Cancelar');
  });

  test('exists and delete', () async {
    mock((call) async => call.method == 'exists' ? true : null);

    expect((await service.exists('a') as Success<bool>).value, isTrue);
    expect(await service.delete('a'), isA<Success<void>>());
  });

  group('signWithUserPresence', () {
    test('on Android 9+ the native prompt is the only one', () async {
      mock((_) async => Uint8List.fromList([1]));
      var confirmations = 0;

      final result = await signWithUserPresence(
        service,
        alias: 'a',
        data: Uint8List(1),
        prompt: _prompt,
        reconfirm: () async {
          confirmations++;
          return true;
        },
      );

      expect(result, isA<Success<Uint8List>>());
      expect(confirmations, 0);
    });

    test('NOT_AUTHENTICATED confirms once and retries', () async {
      var calls = 0;
      mock((_) async {
        calls++;
        if (calls == 1) throw PlatformException(code: 'NOT_AUTHENTICATED');
        return Uint8List.fromList([1]);
      });
      var confirmations = 0;

      final result = await signWithUserPresence(
        service,
        alias: 'a',
        data: Uint8List(1),
        prompt: _prompt,
        reconfirm: () async {
          confirmations++;
          return true;
        },
      );

      expect(result, isA<Success<Uint8List>>());
      expect(confirmations, 1);
      expect(calls, 2);
    });

    test('a refused confirmation does not retry', () async {
      var calls = 0;
      mock((_) async {
        calls++;
        throw PlatformException(code: 'NOT_AUTHENTICATED');
      });

      final result = await signWithUserPresence(
        service,
        alias: 'a',
        data: Uint8List(1),
        prompt: _prompt,
        reconfirm: () async => false,
      );

      expect(
        failureOf(result).reason,
        DeviceKeyFailureReason.notAuthenticated,
      );
      expect(calls, 1);
    });
  });
}
