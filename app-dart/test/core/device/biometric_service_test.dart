import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';

class _MockLocalAuth extends Mock implements LocalAuthentication {}

void main() {
  late _MockLocalAuth auth;
  late PlatformBiometricService service;

  void answer(Future<bool> Function() result) {
    when(
      () => auth.authenticate(
        localizedReason: any(named: 'localizedReason'),
        biometricOnly: any(named: 'biometricOnly'),
        persistAcrossBackgrounding: any(named: 'persistAcrossBackgrounding'),
      ),
    ).thenAnswer((_) => result());
  }

  void throwCode(LocalAuthExceptionCode code) =>
      answer(() async => throw LocalAuthException(code: code));

  setUp(() {
    auth = _MockLocalAuth();
    service = PlatformBiometricService(auth: auth);
  });

  group('authenticate', () {
    test('confirmada: BiometricConfirmed, y pide solo biometria', () async {
      answer(() async => true);

      final result = await service.authenticate(reason: 'Confirma');

      expect(result, isA<BiometricConfirmed>());
      expect(result.confirmed, isTrue);
      verify(
        () => auth.authenticate(
          localizedReason: 'Confirma',
          biometricOnly: true,
          persistAcrossBackgrounding: true,
        ),
      ).called(1);
    });

    test('false sin excepcion (iOS): no reconocida', () async {
      answer(() async => false);

      final result = await service.authenticate(reason: 'Confirma');

      expect(result, isA<BiometricNotRecognized>());
      expect(result.confirmed, isFalse);
    });

    // El caso de QA: tras varias huellas fallidas el sistema bloquea, y la
    // app lo confundia con «Cancelar».
    test('bloqueo temporal: no es una cancelacion', () async {
      throwCode(LocalAuthExceptionCode.temporaryLockout);

      final result = await service.authenticate(reason: 'Confirma');

      expect(
        result,
        isA<BiometricLockedOut>().having(
          (r) => r.untilDeviceUnlock,
          'untilDeviceUnlock',
          isFalse,
        ),
      );
      expect(result.confirmed, isFalse);
    });

    test('bloqueo hasta desbloquear el telefono con su codigo', () async {
      throwCode(LocalAuthExceptionCode.biometricLockout);

      final result = await service.authenticate(reason: 'Confirma');

      expect(
        result,
        isA<BiometricLockedOut>().having(
          (r) => r.untilDeviceUnlock,
          'untilDeviceUnlock',
          isTrue,
        ),
      );
    });

    test('cancelar sigue siendo cancelar', () async {
      throwCode(LocalAuthExceptionCode.userCanceled);

      expect(
        await service.authenticate(reason: 'Confirma'),
        isA<BiometricCancelled>(),
      );
    });
  });

  group('message', () {
    test('confirmar y cancelar no se explican', () {
      expect(const BiometricConfirmed().message, isNull);
      expect(const BiometricCancelled().message, isNull);
    });

    test('cada problema tiene su texto', () {
      expect(
        const BiometricLockedOut(untilDeviceUnlock: false).message,
        BiometricAuthResult.lockedOutMessage,
      );
      expect(
        const BiometricLockedOut(untilDeviceUnlock: true).message,
        BiometricAuthResult.lockedUntilUnlockMessage,
      );
      expect(
        const BiometricNotRecognized().message,
        BiometricAuthResult.notRecognizedMessage,
      );
      expect(
        const BiometricUnavailable().message,
        BiometricAuthResult.unavailableMessage,
      );
      expect(
        const BiometricFailed().message,
        BiometricAuthResult.failedMessage,
      );
    });
  });

  group('resultFor cubre cada codigo del plugin', () {
    const expected = <LocalAuthExceptionCode, Type>{
      LocalAuthExceptionCode.userCanceled: BiometricCancelled,
      LocalAuthExceptionCode.systemCanceled: BiometricCancelled,
      LocalAuthExceptionCode.timeout: BiometricCancelled,
      LocalAuthExceptionCode.userRequestedFallback: BiometricCancelled,
      LocalAuthExceptionCode.temporaryLockout: BiometricLockedOut,
      LocalAuthExceptionCode.biometricLockout: BiometricLockedOut,
      LocalAuthExceptionCode.noCredentialsSet: BiometricUnavailable,
      LocalAuthExceptionCode.noBiometricsEnrolled: BiometricUnavailable,
      LocalAuthExceptionCode.noBiometricHardware: BiometricUnavailable,
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
          BiometricUnavailable,
      LocalAuthExceptionCode.authInProgress: BiometricFailed,
      LocalAuthExceptionCode.uiUnavailable: BiometricFailed,
      LocalAuthExceptionCode.deviceError: BiometricFailed,
      LocalAuthExceptionCode.unknownError: BiometricFailed,
    };

    test('la tabla lista todos los codigos', () {
      expect(expected.keys.toSet(), LocalAuthExceptionCode.values.toSet());
    });

    for (final MapEntry(key: code, value: type) in expected.entries) {
      test('$code -> $type', () {
        final result = PlatformBiometricService.resultFor(code);
        expect(result.runtimeType, type);
        expect(result.confirmed, isFalse);
      });
    }
  });
}
