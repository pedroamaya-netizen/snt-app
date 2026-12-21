import 'package:biometric_signature/biometric_signature.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';

/// Desenlace de una operacion con la llave del dispositivo.
///
/// Es un tipo propio y no el `BiometricError` del plugin para que el resto de
/// la app no dependa del paquete: solo este archivo lo importa.
sealed class DeviceKeyResult<T> {
  const DeviceKeyResult();
}

/// La operacion salio bien y trae su [value].
final class DeviceKeyDone<T> extends DeviceKeyResult<T> {
  /// Crea el resultado.
  const DeviceKeyDone(this.value);

  /// La llave publica o la firma, en base64.
  final T value;
}

/// La persona cancelo el aviso del sistema, o el sistema lo cerro. No es un
/// error que haya que explicar.
final class DeviceKeyCancelled<T> extends DeviceKeyResult<T> {
  /// Crea el resultado.
  const DeviceKeyCancelled();
}

/// La llave ya no sirve: cambio la biometria del telefono o no existe.
final class DeviceKeyInvalidated<T> extends DeviceKeyResult<T> {
  /// Crea el resultado.
  const DeviceKeyInvalidated();
}

/// El telefono no puede usar biometria: sin sensor, sin huella o rostro
/// registrado, o con una actualizacion de seguridad pendiente.
final class DeviceKeyUnavailable<T> extends DeviceKeyResult<T> {
  /// Crea el resultado.
  const DeviceKeyUnavailable();
}

/// Cualquier otro fallo, con un [message] que se puede mostrar.
final class DeviceKeyFailed<T> extends DeviceKeyResult<T> {
  /// Crea el resultado.
  const DeviceKeyFailed(this.message);

  /// Texto para la persona, en espanol.
  final String message;
}

/// Llave EC P-256 del ingreso biometrico, guardada en el Secure Enclave
/// (iOS) o en el Keystore (Android) y protegida por la biometria.
///
/// La llave privada nunca sale del chip: la app solo recibe la publica, para
/// registrarla en el backend, y las firmas de los retos.
abstract interface class DeviceKeyService {
  /// Crea la llave (reemplaza la que hubiera) y devuelve la publica en
  /// SubjectPublicKeyInfo DER, base64. Pide la biometria con [reason].
  Future<DeviceKeyResult<String>> createKey({required String reason});

  /// Firma [message] (UTF-8) con SHA256withECDSA y devuelve la firma DER en
  /// base64. Pide la biometria con [reason].
  Future<DeviceKeyResult<String>> sign(
    String message, {
    required String reason,
  });

  /// Borra la llave. Nunca lanza.
  Future<void> deleteKey();

  /// `true` si la llave existe y el sistema no la invalido (huella o rostro
  /// nuevo, D2). **No** abre el aviso del sistema. Nunca lanza: ante un fallo
  /// devuelve `true`, y el proximo [sign] dira la verdad.
  Future<bool> isKeyValid();
}

/// Implementacion sobre `biometric_signature`.
///
/// Verificado en el codigo nativo de 13.3.0: iOS exporta la publica como
/// SubjectPublicKeyInfo y firma con `ecdsaSignatureMessageX962SHA256` (DER);
/// Android firma con `SHA256withECDSA`. Es el formato que pide auth-service.
class PluginDeviceKeyService implements DeviceKeyService {
  /// Crea el servicio. [plugin] se inyecta en los tests.
  PluginDeviceKeyService({BiometricSignature? plugin})
    : _plugin = plugin ?? BiometricSignature();

  /// Alias de la unica llave de la app.
  static const keyAlias = 'seniat_biometric_signin';

  /// Texto cuando el sistema bloqueo la biometria por intentos fallidos.
  static const lockedOutMessage =
      'La biometría está bloqueada por demasiados intentos. Ingresa con tu '
      'clave.';

  /// Texto para cualquier fallo sin explicacion propia.
  static const failedMessage =
      'No pudimos usar la biometría de este teléfono. Intenta de nuevo.';

  static const _cancelText = 'Cancelar';

  final BiometricSignature _plugin;

  @override
  Future<DeviceKeyResult<String>> createKey({required String reason}) async {
    try {
      await deleteKey();
      final result = await _plugin.createKeys(
        keyAlias: keyAlias,
        config: CreateKeysConfig(
          signatureType: SignatureType.ecdsa,
          // La persona demuestra la biometria al activar, no solo al entrar.
          enforceBiometric: true,
          // D2 del diseno: una huella o rostro nuevo invalida la llave.
          setInvalidatedByBiometricEnrollment: true,
          // Sin PIN: quien sepa el codigo del telefono no entra a la cuenta.
          useDeviceCredentials: false,
          enableDecryption: false,
          cancelButtonText: _cancelText,
        ),
        promptMessage: reason,
      );
      return _map('createKey', result.code, result.error, result.publicKey);
    } on Object catch (error) {
      _logFailure('createKey', null, error.toString());
      return const DeviceKeyFailed(failedMessage);
    }
  }

  @override
  Future<DeviceKeyResult<String>> sign(
    String message, {
    required String reason,
  }) async {
    try {
      final result = await _plugin.createSignature(
        payload: message,
        keyAlias: keyAlias,
        config: CreateSignatureConfig(
          allowDeviceCredentials: false,
          cancelButtonText: _cancelText,
        ),
        promptMessage: reason,
      );
      return _map('sign', result.code, result.error, result.signature);
    } on Object catch (error) {
      _logFailure('sign', null, error.toString());
      return const DeviceKeyFailed(failedMessage);
    }
  }

  @override
  Future<void> deleteKey() async {
    try {
      await _plugin.deleteKeys(keyAlias: keyAlias);
    } on Object {
      // Una llave que no se pudo borrar no abre nada sin su registro en el
      // backend, y el proximo createKey vuelve a intentarlo.
    }
  }

  @override
  Future<bool> isKeyValid() async {
    try {
      return await _plugin.biometricKeyExists(
        keyAlias: keyAlias,
        checkValidity: true,
      );
    } on Object {
      return true;
    }
  }

  DeviceKeyResult<String> _map(
    String operation,
    BiometricError? code,
    String? error,
    String? value,
  ) {
    final mapped = switch (code) {
      BiometricError.success when value != null && value.isNotEmpty =>
        DeviceKeyDone(value),
      BiometricError.userCanceled ||
      BiometricError.systemCanceled => const DeviceKeyCancelled<String>(),
      BiometricError.keyInvalidated ||
      BiometricError.keyNotFound => const DeviceKeyInvalidated<String>(),
      BiometricError.notAvailable ||
      BiometricError.notEnrolled ||
      BiometricError.notSupported ||
      BiometricError.securityUpdateRequired =>
        const DeviceKeyUnavailable<String>(),
      BiometricError.lockedOut ||
      BiometricError.lockedOutPermanent => const DeviceKeyFailed<String>(
        lockedOutMessage,
      ),
      _ => const DeviceKeyFailed<String>(failedMessage),
    };
    if (mapped is! DeviceKeyDone<String>) _logFailure(operation, code, error);
    return mapped;
  }

  /// Deja en el log de depuracion el codigo y el texto crudos del plugin:
  /// varios codigos distintos terminan en [failedMessage] y sin esto no se
  /// sabe cual fue (vinculacion fallida en Android, 2026-11-30). El texto del
  /// plugin no trae datos personales. Solo en debug: ver [debugLog].
  void _logFailure(String operation, BiometricError? code, String? error) =>
      debugLog('device_key', '$operation code=${code?.name} error=$error');
}
