import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/config/flavor.dart';
import 'package:seniat/core/device/bcs_liveness_service.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_identity_service.dart';
import 'package:seniat/core/device/device_key_service.dart';
import 'package:seniat/core/device/external_link_service.dart';
import 'package:seniat/core/device/file_picker_service.dart';
import 'package:seniat/core/device/file_share_service.dart';
import 'package:seniat/core/device/image_picker_service.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/device/qr_scanner_service.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/device/text_recognition_service.dart';

import 'package:seniat/core/device/demo_web_services.dart';

part 'device_providers.g.dart';

/// Permisos del sistema.
@Riverpod(keepAlive: true)
PermissionService permissionService(Ref ref) =>
    const PlatformPermissionService();

/// Biometria nativa.
@Riverpod(keepAlive: true)
BiometricService biometricService(Ref ref) =>
    kIsWeb ? const DemoBiometricService() : PlatformBiometricService();

/// Llave del ingreso biometrico. Ver [DeviceKeyService].
@Riverpod(keepAlive: true)
DeviceKeyService deviceKeyService(Ref ref) =>
    kIsWeb ? const DemoDeviceKeyService() : PluginDeviceKeyService();

/// Modelo, sistema y version de la app para el `signin`. Ver
/// [DeviceIdentityService].
@Riverpod(keepAlive: true)
DeviceIdentityService deviceIdentityService(Ref ref) =>
    PluginDeviceIdentityService();

/// Version de la app que ve la persona («0.22.0», sin el build) para el pie
/// del ingreso (pedido de Ezequiel, 2026-11-30; el diseno no la trae).
///
/// **Nunca falla**: si el plugin no responde devuelve `null` y el pie no se
/// muestra. Por eso no necesita apagar el retry automatico de Riverpod.
@Riverpod(keepAlive: true)
Future<String?> appVersion(Ref ref) async {
  try {
    final version = (await PackageInfo.fromPlatform()).version.trim();
    return version.isEmpty ? null : version;
  } on Object {
    return null;
  }
}

/// Bridge hacia la prueba de vida nativa de BCS.
@Riverpod(keepAlive: true)
BcsLivenessService bcsLivenessService(Ref ref) =>
    const PlatformBcsLivenessService(environment: AppConfig.bcsEnvironment);

/// Llave de firma del telefono para facturar (AndroidKeyStore / Secure
/// Enclave por canal nativo). Ver [SigningKeyService].
@Riverpod(keepAlive: true)
SigningKeyService signingKeyService(Ref ref) =>
    const PlatformSigningKeyService();

/// Abre los enlaces `https` fuera de la app.
@Riverpod(keepAlive: true)
ExternalLinkService externalLinkService(Ref ref) =>
    const PlatformExternalLinkService();

/// Hoja de compartir del sistema.
@Riverpod(keepAlive: true)
FileShareService fileShareService(Ref ref) => const PlatformFileShareService();

/// Selector de archivos del sistema.
@Riverpod(keepAlive: true)
FilePickerService filePickerService(Ref ref) =>
    const PlatformFilePickerService();

/// Selector de imagenes del sistema.
@Riverpod(keepAlive: true)
ImagePickerService imagePickerService(Ref ref) =>
    const PlatformImagePickerService();

/// Reconocimiento de texto en el dispositivo.
@Riverpod(keepAlive: true)
TextRecognitionService textRecognitionService(Ref ref) =>
    const PlatformTextRecognitionService();

/// Lector de codigos QR en el dispositivo.
@Riverpod(keepAlive: true)
QrScannerService qrScannerService(Ref ref) => const PlatformQrScannerService();

/// Detector nativo de emulador o simulador.
@Riverpod(keepAlive: true)
RuntimeEnvironmentService runtimeEnvironmentService(Ref ref) =>
    const PlatformRuntimeEnvironmentService();

/// Veredicto de firma de la app, resuelto en el arranque.
///
/// Parte de `official` solo en debug (los tests y `flutter run`); en release
/// parte de `unknown` para que, si el arranque no lo resolvio, falle cerrado.
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.
@Riverpod(keepAlive: true)
class AppSignature extends _$AppSignature {
  @override
  AppSignatureStatus build() =>
      (kDebugMode || kIsWeb) // DEMO WEB
      ? AppSignatureStatus.official
      : AppSignatureStatus.unknown;

  /// Fija el veredicto que devolvio el servicio de entorno.
  // ignore: use_setters_to_change_properties, es un metodo de Notifier
  void resolve(AppSignatureStatus status) => state = status;
}

/// Autoriza leer una cedula de demo en un emulador, que no tiene camara
/// trasera util, en "Recuperar mis datos".
///
/// La condicion depende del modo de compilacion y del flavor, no de un valor
/// configurable. Una build profile/release o un flavor que no sea dev nunca
/// puede habilitarla, incluso si la plataforma reporta que es un emulador.
///
/// La prueba de vida ya no tiene atajo de emulador: sin rostro el servidor
/// no confirmaba la identidad. Su reemplazo es "Saltar verificación"
/// (`AppConfig.identityBypassIncluded`).
@Riverpod(keepAlive: true)
bool emulatorCedulaScanShortcutEnabled(Ref ref) =>
    kDebugMode && AppConfig.flavor == Flavor.dev;

/// Fabrica de camaras.
///
/// Devuelve una **fabrica** y no una instancia porque cada pantalla de captura
/// necesita su propia camara con su propio ciclo de vida: si compartieran una,
/// salir de la prueba de vida liberaria la camara que la foto de cedula todavia
/// esta usando.
///
/// Los tests sobreescriben este provider con una que devuelva
/// [FakeCameraFacade]; ver `test/` para el patron.
@Riverpod(keepAlive: true)
CameraFacade Function() cameraFacadeFactory(Ref ref) =>
    PlatformCameraFacade.new;

/// Si se muestran las ayudas de demostracion del diseno.
///
/// Son los textos "Demo: use 123456." y los botones "Simular fallo" /
/// "Simular sin servicio". Se atan a [AppConfig.useFakeAuth], que por
/// construccion **solo puede ser `true` en el flavor dev**: aunque alguien
/// escriba `USE_FAKE_AUTH: true` en `staging.json` o `prod.json`, ahi devuelve
/// `false`. Asi un boton de simulacion no puede llegar a produccion por un
/// error de configuracion.
@Riverpod(keepAlive: true)
bool demoHelpersEnabled(Ref ref) => AppConfig.useFakeAuth;
