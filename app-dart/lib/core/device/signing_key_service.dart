import 'package:flutter/services.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

/// Los textos del dialogo biometrico que muestra el sistema al firmar con la
/// llave del telefono. Los pone quien firma, en espanol.
class SigningKeyPrompt {
  /// Crea los textos.
  const SigningKeyPrompt({
    required this.title,
    this.subtitle,
    this.cancel = 'Cancelar',
  });

  /// Titulo del dialogo.
  final String title;

  /// Linea bajo el titulo, si hace falta.
  final String? subtitle;

  /// Texto del boton para no firmar.
  final String cancel;
}

/// Llave de firma del telefono, no exportable.
///
/// Es nativa (`DeviceKeyChannel.kt`, AndroidKeyStore): la llave privada nace
/// en el telefono y nunca sale; Dart solo ve la llave publica y las firmas.
/// Sin implementacion nativa (iOS por ahora), sin bloqueo de pantalla o sin
/// biometria fuerte, `generate` da `DeviceKeyFailure` con razon
/// `unsupported`. Nada lanza.
abstract interface class SigningKeyService {
  /// Crea (reemplazando la que haya en ese alias) la llave P-256 de [alias]
  /// y devuelve su `SubjectPublicKeyInfo` en DER.
  ///
  /// Revisa antes el bloqueo de pantalla y la biometria. Se llama solo con
  /// alias temporales nuevos, nunca con el de una llave con certificado.
  Future<Result<Uint8List>> generate(String alias);

  /// Firma [data] con ECDSA SHA-256 y devuelve la firma en DER.
  ///
  /// En Android 9 o mas el sistema muestra su dialogo biometrico con
  /// [prompt] y la autorizacion vale solo para esta firma. En Android 8
  /// responde `notAuthenticated` si no hubo una autenticacion en los ultimos
  /// 30 s: ver [signWithUserPresence]. Una llave de ventana de la version
  /// anterior se firma con el dialogo del sistema (biometria o credencial del
  /// telefono) en Android 10 o mas, y como en Android 8 en 8 y 9.
  Future<Result<Uint8List>> sign(
    String alias,
    Uint8List data, {
    required SigningKeyPrompt prompt,
  });

  /// Si ya existe la llave de [alias].
  Future<Result<bool>> exists(String alias);

  /// Borra la llave de [alias], si existe.
  Future<Result<void>> delete(String alias);
}

/// Firma con [keys] y, si la llave pide una autenticacion reciente (Android 8,
/// sin dialogo propio), confirma con [reconfirm] y reintenta una vez.
///
/// En Android 9 o mas la firma ya trae su dialogo: [reconfirm] no se llama y
/// no hay doble confirmacion. [reconfirm] devuelve `true` si se confirmo.
Future<Result<Uint8List>> signWithUserPresence(
  SigningKeyService keys, {
  required String alias,
  required Uint8List data,
  required SigningKeyPrompt prompt,
  required Future<bool> Function() reconfirm,
}) async {
  final first = await keys.sign(alias, data, prompt: prompt);
  if (first case Error(
    failure: DeviceKeyFailure(reason: DeviceKeyFailureReason.notAuthenticated),
  )) {
    if (!await reconfirm()) return first;
    return keys.sign(alias, data, prompt: prompt);
  }
  return first;
}

/// Implementacion sobre el canal nativo.
class PlatformSigningKeyService implements SigningKeyService {
  /// Crea el servicio.
  const PlatformSigningKeyService();

  /// Nombre del canal, igual al de `DeviceKeyChannel.kt`.
  static const channelName = 'com.dlink.seniat/device_key';

  static const _channel = MethodChannel(channelName);

  @override
  Future<Result<Uint8List>> generate(String alias) => _call<Uint8List>(
    'generate',
    {'alias': alias},
  );

  @override
  Future<Result<Uint8List>> sign(
    String alias,
    Uint8List data, {
    required SigningKeyPrompt prompt,
  }) => _call<Uint8List>('sign', {
    'alias': alias,
    'bytes': data,
    'title': prompt.title,
    'subtitle': prompt.subtitle,
    'cancel': prompt.cancel,
  });

  @override
  Future<Result<bool>> exists(String alias) => _call<bool>(
    'exists',
    {'alias': alias},
  );

  @override
  Future<Result<void>> delete(String alias) async {
    final result = await _call<Object?>('delete', {'alias': alias});
    return switch (result) {
      Success() => const Success(null),
      Error(:final failure) => Error(failure),
    };
  }

  Future<Result<T>> _call<T>(
    String method,
    Map<String, Object?> arguments,
  ) async {
    try {
      final value = await _channel.invokeMethod<T>(method, arguments);
      if (value == null && null is! T) {
        return const Error(
          DeviceKeyFailure(reason: DeviceKeyFailureReason.failed),
        );
      }
      return Success(value as T);
    } on MissingPluginException {
      return const Error(
        DeviceKeyFailure(
          reason: DeviceKeyFailureReason.unsupported,
          message: 'Este teléfono todavía no soporta la llave de seguridad.',
        ),
      );
    } on PlatformException catch (e) {
      return Error(_fromCode(e.code));
    }
  }

  static DeviceKeyFailure _fromCode(String code) => switch (code) {
    'NOT_AUTHENTICATED' => DeviceKeyFailure(
      reason: DeviceKeyFailureReason.notAuthenticated,
      message: 'Confirma que eres tú para usar la llave de tu teléfono.',
      code: code,
    ),
    'USER_CANCELED' => DeviceKeyFailure(
      reason: DeviceKeyFailureReason.canceled,
      message: 'No confirmaste con tu huella o tu rostro.',
      code: code,
    ),
    'KEY_INVALIDATED' => DeviceKeyFailure(
      reason: DeviceKeyFailureReason.invalidated,
      code: code,
    ),
    'KEY_NOT_FOUND' => DeviceKeyFailure(
      reason: DeviceKeyFailureReason.notFound,
      code: code,
    ),
    'NO_LOCK_SCREEN' => DeviceKeyFailure(
      reason: DeviceKeyFailureReason.unsupported,
      message: 'Activa el bloqueo de pantalla de tu teléfono.',
      code: code,
    ),
    'NO_BIOMETRICS' => DeviceKeyFailure(
      reason: DeviceKeyFailureReason.unsupported,
      message:
          'Registra tu huella o tu rostro en los ajustes del teléfono para '
          'usar la llave de seguridad.',
      code: code,
    ),
    'LOCKED_OUT' => DeviceKeyFailure(
      reason: DeviceKeyFailureReason.failed,
      message:
          'Hubo demasiados intentos con tu huella o tu rostro. Espera un '
          'momento e inténtalo de nuevo.',
      code: code,
    ),
    _ => DeviceKeyFailure(reason: DeviceKeyFailureReason.failed, code: code),
  };
}
