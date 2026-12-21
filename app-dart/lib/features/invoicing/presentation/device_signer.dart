import 'dart:convert';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/signing_biometrics.dart';

/// El mensaje cuando la llave pide confirmar de nuevo con biometria.
const deviceSignReconfirmMessage =
    'Vuelve a confirmar con tu huella o tu rostro.';

/// El mensaje cuando la proforma no trae huella que firmar.
const missingFingerprintMessage =
    'No pudimos preparar la firma de la proforma. Inténtalo de nuevo.';

/// El mensaje cuando el core exige la firma del telefono y este telefono no
/// tiene la llave del certificado (reinstalacion, otro telefono, otra
/// persona en el mismo telefono). Nunca se cae a la clave: el core ya no la
/// acepta.
const missingDeviceKeyMessage =
    'Este teléfono no tiene la llave del certificado. Revócalo en Certificado '
    'de facturación y solicítalo de nuevo desde este teléfono.';

/// El mensaje cuando la llave existia pero ya no se puede usar
/// (`KEY_NOT_FOUND` o `KEY_INVALIDATED` al firmar).
const lostDeviceKeyMessage =
    'Este teléfono ya no tiene la llave de tu certificado. Para volver a '
    'firmar facturas desde la app, solicita el certificado de nuevo.';

/// El mensaje cuando no se sabe si la cuenta firma con el telefono o con la
/// clave (no se pudo leer el modulo): no se manda nada.
const deviceModeUnknownMessage =
    'No pudimos confirmar cómo se firma tu factura. Revisa tu conexión e '
    'inténtalo de nuevo.';

/// El dialogo biometrico del sistema al firmar una factura.
const invoiceSignPrompt = SigningKeyPrompt(
  title: 'Firmar la factura',
  subtitle: 'Confirma que eres tú con tu huella o tu rostro',
);

/// Firma [fingerprint] (la `huella` de la proforma, tal como la devolvio el
/// core) con la llave del telefono [alias] y devuelve la firma DER en base64.
///
/// [alias] es la llave adoptada de la sesion (`deviceSigningKeyProvider`);
/// `null` es que este telefono no la tiene, y se devuelve
/// [missingDeviceKeyMessage] sin pedir nada.
///
/// Se firman los bytes UTF-8 del texto, sin tocarlo. En Android 9 o mas la
/// firma muestra el dialogo biometrico del sistema ([prompt]) y no hace falta
/// otra confirmacion; en Android 8 se confirma con [reconfirm] y se reintenta.
/// Nada se registra. Si falla, el [Failure] trae el texto a mostrar.
Future<Result<String>> signFingerprintWithDevice({
  required SigningKeyService keys,
  required String? alias,
  required String fingerprint,
  required Future<bool> Function() reconfirm,
  SigningKeyPrompt prompt = invoiceSignPrompt,
}) async {
  if (alias == null) {
    return const Error(ValidationFailure(message: missingDeviceKeyMessage));
  }
  final signed = await signWithUserPresence(
    keys,
    alias: alias,
    data: Uint8List.fromList(utf8.encode(fingerprint)),
    prompt: prompt,
    reconfirm: reconfirm,
  );
  return switch (signed) {
    Success(:final value) => Success(base64Encode(value)),
    Error(:final failure) => Error(_forScreen(failure)),
  };
}

Failure _forScreen(Failure failure) {
  if (failure is! DeviceKeyFailure) return failure;
  final message = switch (failure.reason) {
    DeviceKeyFailureReason.notAuthenticated ||
    DeviceKeyFailureReason.canceled => deviceSignReconfirmMessage,
    DeviceKeyFailureReason.notFound ||
    DeviceKeyFailureReason.invalidated => lostDeviceKeyMessage,
    DeviceKeyFailureReason.unsupported ||
    DeviceKeyFailureReason.failed => failure.message,
  };
  return DeviceKeyFailure(
    reason: failure.reason,
    message: message,
    code: failure.code,
  );
}

/// Espera [pending] (`hasDeviceCertificateProvider.future`) y devuelve si la
/// hoja de firma va en modo telefono (sin campo de clave).
///
/// Un fallo al leerlo cuenta como que **si**: asi nunca se pide la clave a
/// una cuenta que firma con el telefono. Quien firma vuelve a preguntar al
/// core antes de mandar nada y, si sigue sin saberse, no manda nada (ver
/// [deviceModeUnknownMessage]). El fallo queda en el log de debug.
Future<bool> settleHasDeviceCertificate(Future<bool> pending) async {
  try {
    return await pending;
  } on Object catch (error) {
    debugLog('invoicing', 'no se supo si firma con el teléfono: $error');
    return true;
  }
}

/// El mensaje cuando la hoja se abrio en modo telefono pero el core dice que
/// la cuenta firma con la clave.
const keyModeChangedMessage =
    'Tu cuenta firma con la clave del certificado. Cierra y vuelve a '
    'intentarlo.';

/// Lo que dice el core sobre si la cuenta firma con el telefono, o  si
/// no se pudo saber. Un fallo guardado se descarta y se pregunta una vez mas.
Future<bool?> deviceSigningRequired(Ref ref) async {
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      return await ref.read(hasDeviceCertificateProvider.future);
    } on Object {
      ref.invalidate(hasDeviceCertificateProvider);
    }
  }
  return null;
}

/// Con que se autoriza la conversion de la proforma o una nota: la firma del
/// telefono sobre [fingerprint] (la huella de la proforma, o el texto de la
/// nota de `noteSigningIntent`) si el core la exige, o la clave [key] si no.
///
/// Si no se sabe que exige el core, o si lo exige y este telefono no tiene la
/// llave, devuelve el fallo a mostrar y **no** se manda la clave.
Future<Result<ConversionAuthorization>> conversionAuthorization(
  Ref ref, {
  required String key,
  required String? fingerprint,
  String reconfirmReason = 'Confirma que eres tú para firmar la factura',
  SigningKeyPrompt prompt = invoiceSignPrompt,
}) async {
  // Antes de tocar la llave ni el dialogo biometrico: un entorno bloqueado
  // no firma. Corre a proposito antes de `deviceSigningRequired`: asi tambien
  // se frena la firma con clave, que es mas estricto que el «con la llave del
  // telefono» de la spec y responde a la decision B «firmar facturas».
  if (!await ref
      .read(environmentCheckProvider.notifier)
      .checkBeforeSensitive()) {
    return const Error(ValidationFailure(message: environmentStoppedMessage));
  }
  switch (await deviceSigningRequired(ref)) {
    case null:
      return const Error(ValidationFailure(message: deviceModeUnknownMessage));
    case false:
      if (key.isEmpty) {
        return const Error(ValidationFailure(message: keyModeChangedMessage));
      }
      return Success(ConversionAuthorization.key(key));
    case true:
      break;
  }
  if (fingerprint == null || fingerprint.isEmpty) {
    return const Error(ValidationFailure(message: missingFingerprintMessage));
  }
  String? alias;
  try {
    alias = await ref.read(deviceSigningKeyProvider.future);
  } on Object {
    alias = null;
  }
  final signed = await signFingerprintWithDevice(
    keys: ref.read(signingKeyServiceProvider),
    alias: alias,
    fingerprint: fingerprint,
    reconfirm: () async =>
        await confirmSigningBiometrics(ref, reason: reconfirmReason) == null,
    prompt: prompt,
  );
  return switch (signed) {
    Success(:final value) => Success(ConversionAuthorization.device(value)),
    Error(:final failure) => Error(failure),
  };
}

/// La biometria antes de abrir la firma. En modo telefono no pide nada: el
/// dialogo del sistema sale al firmar con la llave, y pedirla aqui seria
/// confirmar dos veces. Con la clave, la confirma con local_auth.
Future<String?> confirmBiometricsBeforeSigning(
  Ref ref, {
  required String reason,
}) async {
  if (await settleHasDeviceCertificate(
    ref.read(hasDeviceCertificateProvider.future),
  )) {
    return null;
  }
  return confirmSigningBiometrics(ref, reason: reason);
}

/// Lo que hay que rehacer cuando el core rechaza la firma por el modo: el
/// core cambio de opinion sobre si la cuenta firma con el telefono, asi que
/// el modulo guardado tambien quedo viejo.
void onSigningFailure(Ref ref, Failure failure) {
  if (failure.code
      case 'FIRMA_DISPOSITIVO_REQUERIDA' ||
          'CERTIFICADO_DISPOSITIVO_NO_ACTIVO') {
    ref.read(invoicingModuleCacheProvider).invalidate();
    ref.invalidate(hasDeviceCertificateProvider);
  }
}
