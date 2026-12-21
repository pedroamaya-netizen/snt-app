import 'package:biometric_signature/biometric_signature.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_key_service.dart';

class _MockPlugin extends Mock implements BiometricSignature {}

const _publicKey =
    'MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEFGqPHEFN6or0Rs82AvCYT4/GVhbXiYBnvc'
    'ghvq/C+95TP/Nrat9uriqiw5BesCqqpL9kbDb0jdd1AqBiqOMkbw==';

void main() {
  late _MockPlugin plugin;
  late PluginDeviceKeyService service;

  setUpAll(() {
    registerFallbackValue(CreateKeysConfig());
    registerFallbackValue(CreateSignatureConfig());
    registerFallbackValue(KeyFormat.base64);
    registerFallbackValue(SignatureFormat.base64);
  });

  setUp(() {
    plugin = _MockPlugin();
    service = PluginDeviceKeyService(plugin: plugin);
    when(
      () => plugin.deleteKeys(keyAlias: any(named: 'keyAlias')),
    ).thenAnswer((_) async => true);
  });

  void stubCreate(KeyCreationResult result) => when(
    () => plugin.createKeys(
      keyAlias: any(named: 'keyAlias'),
      config: any(named: 'config'),
      keyFormat: any(named: 'keyFormat'),
      promptMessage: any(named: 'promptMessage'),
    ),
  ).thenAnswer((_) async => result);

  void stubSign(SignatureResult result) => when(
    () => plugin.createSignature(
      payload: any(named: 'payload'),
      keyAlias: any(named: 'keyAlias'),
      config: any(named: 'config'),
      signatureFormat: any(named: 'signatureFormat'),
      keyFormat: any(named: 'keyFormat'),
      promptMessage: any(named: 'promptMessage'),
    ),
  ).thenAnswer((_) async => result);

  group('createKey', () {
    test(
      'borra la llave previa, crea EC con invalidacion y devuelve la publica',
      () async {
        stubCreate(
          KeyCreationResult(
            publicKey: _publicKey,
            code: BiometricError.success,
          ),
        );

        final result = await service.createKey(reason: 'Activa');

        expect(result, isA<DeviceKeyDone<String>>());
        expect((result as DeviceKeyDone<String>).value, _publicKey);
        verifyInOrder([
          () => plugin.deleteKeys(keyAlias: PluginDeviceKeyService.keyAlias),
          () => plugin.createKeys(
            keyAlias: PluginDeviceKeyService.keyAlias,
            config: any(named: 'config'),
            promptMessage: 'Activa',
          ),
        ]);
        // verifyInOrder marca las llamadas como verificadas: se repite para
        // poder capturar la configuracion.
        clearInteractions(plugin);
        await service.createKey(reason: 'Activa');
        final config =
            verify(
                  () => plugin.createKeys(
                    keyAlias: PluginDeviceKeyService.keyAlias,
                    config: captureAny(named: 'config'),
                    promptMessage: 'Activa',
                  ),
                ).captured.single
                as CreateKeysConfig;
        expect(config.signatureType, SignatureType.ecdsa);
        expect(config.enforceBiometric, isTrue);
        expect(config.setInvalidatedByBiometricEnrollment, isTrue);
        expect(config.useDeviceCredentials, isFalse);
        expect(config.enableDecryption, isFalse);
      },
    );

    test('userCanceled y systemCanceled son DeviceKeyCancelled', () async {
      for (final code in [
        BiometricError.userCanceled,
        BiometricError.systemCanceled,
      ]) {
        stubCreate(KeyCreationResult(code: code));
        expect(
          await service.createKey(reason: 'Activa'),
          isA<DeviceKeyCancelled<String>>(),
        );
      }
    });

    test('notEnrolled es DeviceKeyUnavailable', () async {
      stubCreate(KeyCreationResult(code: BiometricError.notEnrolled));
      expect(
        await service.createKey(reason: 'Activa'),
        isA<DeviceKeyUnavailable<String>>(),
      );
    });

    test('una excepcion del plugin es DeviceKeyFailed', () async {
      when(
        () => plugin.createKeys(
          keyAlias: any(named: 'keyAlias'),
          config: any(named: 'config'),
          keyFormat: any(named: 'keyFormat'),
          promptMessage: any(named: 'promptMessage'),
        ),
      ).thenThrow(Exception('canal roto'));
      expect(
        await service.createKey(reason: 'Activa'),
        isA<DeviceKeyFailed<String>>(),
      );
    });
  });

  group('sign', () {
    test('firma el mensaje con el alias y devuelve la firma base64', () async {
      stubSign(
        SignatureResult(signature: 'MEUCIQ==', code: BiometricError.success),
      );

      final result = await service.sign('mensaje\nlinea', reason: 'Entra');

      expect((result as DeviceKeyDone<String>).value, 'MEUCIQ==');
      final config =
          verify(
                () => plugin.createSignature(
                  payload: 'mensaje\nlinea',
                  keyAlias: PluginDeviceKeyService.keyAlias,
                  config: captureAny(named: 'config'),
                  promptMessage: 'Entra',
                ),
              ).captured.single
              as CreateSignatureConfig;
      expect(config.allowDeviceCredentials, isFalse);
    });

    test('keyInvalidated y keyNotFound son DeviceKeyInvalidated', () async {
      for (final code in [
        BiometricError.keyInvalidated,
        BiometricError.keyNotFound,
      ]) {
        stubSign(SignatureResult(code: code));
        expect(
          await service.sign('m', reason: 'Entra'),
          isA<DeviceKeyInvalidated<String>>(),
        );
      }
    });

    test('lockedOut es DeviceKeyFailed con el texto de bloqueo', () async {
      stubSign(SignatureResult(code: BiometricError.lockedOut));
      final result = await service.sign('m', reason: 'Entra');
      expect(
        (result as DeviceKeyFailed<String>).message,
        PluginDeviceKeyService.lockedOutMessage,
      );
    });

    test('una excepcion del plugin es DeviceKeyFailed', () async {
      when(
        () => plugin.createSignature(
          payload: any(named: 'payload'),
          keyAlias: any(named: 'keyAlias'),
          config: any(named: 'config'),
          signatureFormat: any(named: 'signatureFormat'),
          keyFormat: any(named: 'keyFormat'),
          promptMessage: any(named: 'promptMessage'),
        ),
      ).thenThrow(Exception('canal roto'));
      expect(
        await service.sign('m', reason: 'Entra'),
        isA<DeviceKeyFailed<String>>(),
      );
    });
  });

  test('deleteKey borra el alias y no propaga errores', () async {
    when(
      () => plugin.deleteKeys(keyAlias: any(named: 'keyAlias')),
    ).thenThrow(Exception('keystore'));
    await service.deleteKey();
    verify(
      () => plugin.deleteKeys(keyAlias: PluginDeviceKeyService.keyAlias),
    ).called(1);
  });

  group('isKeyValid', () {
    test('pregunta con checkValidity y el alias de la app', () async {
      when(
        () => plugin.biometricKeyExists(
          keyAlias: any(named: 'keyAlias'),
          checkValidity: any(named: 'checkValidity'),
        ),
      ).thenAnswer((_) async => false);

      expect(await service.isKeyValid(), isFalse);
      verify(
        () => plugin.biometricKeyExists(
          keyAlias: PluginDeviceKeyService.keyAlias,
          checkValidity: true,
        ),
      ).called(1);
    });

    test(
      'si el plugin lanza, la da por valida (no borrar por fallo)',
      () async {
        when(
          () => plugin.biometricKeyExists(
            keyAlias: any(named: 'keyAlias'),
            checkValidity: any(named: 'checkValidity'),
          ),
        ).thenThrow(Exception('keystore'));

        expect(await service.isKeyValid(), isTrue);
      },
    );
  });
}
