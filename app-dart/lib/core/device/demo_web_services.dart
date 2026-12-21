// DEMO WEB (copia fuera del repo): en el navegador no hay Secure Enclave ni
// biometria. Estas implementaciones responden como un telefono que confirma
// todo, para recorrer la demo. El mock local no verifica la firma.
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_key_service.dart';

/// Llave del telefono simulada: firma con un valor fijo.
class DemoDeviceKeyService implements DeviceKeyService {
  /// Crea la llave simulada.
  const DemoDeviceKeyService();

  static const _demoPublicKey =
      'MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEZGVtb2RlbW9kZW1vZGVtb2RlbW9kZW1vZGVt'
      'b2RlbW9kZW1vZGVtb2RlbW9kZW1vZGVtb2RlbW9kZW1vZGVtb2RlbW9kZW1vZA==';

  @override
  Future<DeviceKeyResult<String>> createKey({required String reason}) async =>
      const DeviceKeyDone(_demoPublicKey);

  @override
  Future<DeviceKeyResult<String>> sign(
    String message, {
    required String reason,
  }) async => const DeviceKeyDone('ZGVtby1maXJtYS1kZWwtdGVsZWZvbm8=');

  @override
  Future<void> deleteKey() async {}

  @override
  Future<bool> isKeyValid() async => true;
}

/// Biometria simulada: siempre confirma.
class DemoBiometricService implements BiometricService {
  /// Crea la biometria simulada.
  const DemoBiometricService();

  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.available;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricConfirmed();
}
