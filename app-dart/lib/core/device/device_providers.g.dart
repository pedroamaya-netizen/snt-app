// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Permisos del sistema.

@ProviderFor(permissionService)
final permissionServiceProvider = PermissionServiceProvider._();

/// Permisos del sistema.

final class PermissionServiceProvider
    extends
        $FunctionalProvider<
          PermissionService,
          PermissionService,
          PermissionService
        >
    with $Provider<PermissionService> {
  /// Permisos del sistema.
  PermissionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionServiceHash();

  @$internal
  @override
  $ProviderElement<PermissionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PermissionService create(Ref ref) {
    return permissionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionService>(value),
    );
  }
}

String _$permissionServiceHash() => r'39b3aa890d24e1e506f22cb502ea308224e8fa56';

/// Biometria nativa.

@ProviderFor(biometricService)
final biometricServiceProvider = BiometricServiceProvider._();

/// Biometria nativa.

final class BiometricServiceProvider
    extends
        $FunctionalProvider<
          BiometricService,
          BiometricService,
          BiometricService
        >
    with $Provider<BiometricService> {
  /// Biometria nativa.
  BiometricServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricServiceHash();

  @$internal
  @override
  $ProviderElement<BiometricService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BiometricService create(Ref ref) {
    return biometricService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiometricService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiometricService>(value),
    );
  }
}

String _$biometricServiceHash() => r'36c34e112870ce9d63568dd4a615d0f16cb7eac3';

/// Llave del ingreso biometrico. Ver [DeviceKeyService].

@ProviderFor(deviceKeyService)
final deviceKeyServiceProvider = DeviceKeyServiceProvider._();

/// Llave del ingreso biometrico. Ver [DeviceKeyService].

final class DeviceKeyServiceProvider
    extends
        $FunctionalProvider<
          DeviceKeyService,
          DeviceKeyService,
          DeviceKeyService
        >
    with $Provider<DeviceKeyService> {
  /// Llave del ingreso biometrico. Ver [DeviceKeyService].
  DeviceKeyServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceKeyServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceKeyServiceHash();

  @$internal
  @override
  $ProviderElement<DeviceKeyService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceKeyService create(Ref ref) {
    return deviceKeyService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceKeyService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceKeyService>(value),
    );
  }
}

String _$deviceKeyServiceHash() => r'fbb316f00c68e3190b8a44d0bfdb98d8b60671b9';

/// Modelo, sistema y version de la app para el `signin`. Ver
/// [DeviceIdentityService].

@ProviderFor(deviceIdentityService)
final deviceIdentityServiceProvider = DeviceIdentityServiceProvider._();

/// Modelo, sistema y version de la app para el `signin`. Ver
/// [DeviceIdentityService].

final class DeviceIdentityServiceProvider
    extends
        $FunctionalProvider<
          DeviceIdentityService,
          DeviceIdentityService,
          DeviceIdentityService
        >
    with $Provider<DeviceIdentityService> {
  /// Modelo, sistema y version de la app para el `signin`. Ver
  /// [DeviceIdentityService].
  DeviceIdentityServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceIdentityServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceIdentityServiceHash();

  @$internal
  @override
  $ProviderElement<DeviceIdentityService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeviceIdentityService create(Ref ref) {
    return deviceIdentityService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceIdentityService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceIdentityService>(value),
    );
  }
}

String _$deviceIdentityServiceHash() =>
    r'baeae051354b7da1957bebe723dd7e3bbddccf7c';

/// Version de la app que ve la persona («0.22.0», sin el build) para el pie
/// del ingreso (pedido de Ezequiel, 2026-11-30; el diseno no la trae).
///
/// **Nunca falla**: si el plugin no responde devuelve `null` y el pie no se
/// muestra. Por eso no necesita apagar el retry automatico de Riverpod.

@ProviderFor(appVersion)
final appVersionProvider = AppVersionProvider._();

/// Version de la app que ve la persona («0.22.0», sin el build) para el pie
/// del ingreso (pedido de Ezequiel, 2026-11-30; el diseno no la trae).
///
/// **Nunca falla**: si el plugin no responde devuelve `null` y el pie no se
/// muestra. Por eso no necesita apagar el retry automatico de Riverpod.

final class AppVersionProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// Version de la app que ve la persona («0.22.0», sin el build) para el pie
  /// del ingreso (pedido de Ezequiel, 2026-11-30; el diseno no la trae).
  ///
  /// **Nunca falla**: si el plugin no responde devuelve `null` y el pie no se
  /// muestra. Por eso no necesita apagar el retry automatico de Riverpod.
  AppVersionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appVersionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appVersionHash();

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    return appVersion(ref);
  }
}

String _$appVersionHash() => r'e88d3ca53ca8a0f16aa05ef22ea76a87959a6531';

/// Bridge hacia la prueba de vida nativa de BCS.

@ProviderFor(bcsLivenessService)
final bcsLivenessServiceProvider = BcsLivenessServiceProvider._();

/// Bridge hacia la prueba de vida nativa de BCS.

final class BcsLivenessServiceProvider
    extends
        $FunctionalProvider<
          BcsLivenessService,
          BcsLivenessService,
          BcsLivenessService
        >
    with $Provider<BcsLivenessService> {
  /// Bridge hacia la prueba de vida nativa de BCS.
  BcsLivenessServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bcsLivenessServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bcsLivenessServiceHash();

  @$internal
  @override
  $ProviderElement<BcsLivenessService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BcsLivenessService create(Ref ref) {
    return bcsLivenessService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BcsLivenessService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BcsLivenessService>(value),
    );
  }
}

String _$bcsLivenessServiceHash() =>
    r'3053afb38b3f835e4e7e17479eb46719e9267555';

/// Llave de firma del telefono para facturar (AndroidKeyStore / Secure
/// Enclave por canal nativo). Ver [SigningKeyService].

@ProviderFor(signingKeyService)
final signingKeyServiceProvider = SigningKeyServiceProvider._();

/// Llave de firma del telefono para facturar (AndroidKeyStore / Secure
/// Enclave por canal nativo). Ver [SigningKeyService].

final class SigningKeyServiceProvider
    extends
        $FunctionalProvider<
          SigningKeyService,
          SigningKeyService,
          SigningKeyService
        >
    with $Provider<SigningKeyService> {
  /// Llave de firma del telefono para facturar (AndroidKeyStore / Secure
  /// Enclave por canal nativo). Ver [SigningKeyService].
  SigningKeyServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signingKeyServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signingKeyServiceHash();

  @$internal
  @override
  $ProviderElement<SigningKeyService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SigningKeyService create(Ref ref) {
    return signingKeyService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SigningKeyService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SigningKeyService>(value),
    );
  }
}

String _$signingKeyServiceHash() => r'2c907537dc5534e0b39bcbee885ca84e3f731268';

/// Abre los enlaces `https` fuera de la app.

@ProviderFor(externalLinkService)
final externalLinkServiceProvider = ExternalLinkServiceProvider._();

/// Abre los enlaces `https` fuera de la app.

final class ExternalLinkServiceProvider
    extends
        $FunctionalProvider<
          ExternalLinkService,
          ExternalLinkService,
          ExternalLinkService
        >
    with $Provider<ExternalLinkService> {
  /// Abre los enlaces `https` fuera de la app.
  ExternalLinkServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'externalLinkServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$externalLinkServiceHash();

  @$internal
  @override
  $ProviderElement<ExternalLinkService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExternalLinkService create(Ref ref) {
    return externalLinkService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExternalLinkService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExternalLinkService>(value),
    );
  }
}

String _$externalLinkServiceHash() =>
    r'9785b4469a3c6d38cfe5334e7c3e52be6bd3383f';

/// Hoja de compartir del sistema.

@ProviderFor(fileShareService)
final fileShareServiceProvider = FileShareServiceProvider._();

/// Hoja de compartir del sistema.

final class FileShareServiceProvider
    extends
        $FunctionalProvider<
          FileShareService,
          FileShareService,
          FileShareService
        >
    with $Provider<FileShareService> {
  /// Hoja de compartir del sistema.
  FileShareServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fileShareServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fileShareServiceHash();

  @$internal
  @override
  $ProviderElement<FileShareService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FileShareService create(Ref ref) {
    return fileShareService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FileShareService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FileShareService>(value),
    );
  }
}

String _$fileShareServiceHash() => r'59bc9ced8e881173fe278a43cc8bcb5ae4fa4736';

/// Selector de archivos del sistema.

@ProviderFor(filePickerService)
final filePickerServiceProvider = FilePickerServiceProvider._();

/// Selector de archivos del sistema.

final class FilePickerServiceProvider
    extends
        $FunctionalProvider<
          FilePickerService,
          FilePickerService,
          FilePickerService
        >
    with $Provider<FilePickerService> {
  /// Selector de archivos del sistema.
  FilePickerServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filePickerServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filePickerServiceHash();

  @$internal
  @override
  $ProviderElement<FilePickerService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FilePickerService create(Ref ref) {
    return filePickerService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilePickerService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilePickerService>(value),
    );
  }
}

String _$filePickerServiceHash() => r'0314d2da6be954b7ea56d3233b410c704d54aa4a';

/// Selector de imagenes del sistema.

@ProviderFor(imagePickerService)
final imagePickerServiceProvider = ImagePickerServiceProvider._();

/// Selector de imagenes del sistema.

final class ImagePickerServiceProvider
    extends
        $FunctionalProvider<
          ImagePickerService,
          ImagePickerService,
          ImagePickerService
        >
    with $Provider<ImagePickerService> {
  /// Selector de imagenes del sistema.
  ImagePickerServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'imagePickerServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$imagePickerServiceHash();

  @$internal
  @override
  $ProviderElement<ImagePickerService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ImagePickerService create(Ref ref) {
    return imagePickerService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ImagePickerService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ImagePickerService>(value),
    );
  }
}

String _$imagePickerServiceHash() =>
    r'0bd3fe0826345f556ac3109f7fad9d144e722c7c';

/// Reconocimiento de texto en el dispositivo.

@ProviderFor(textRecognitionService)
final textRecognitionServiceProvider = TextRecognitionServiceProvider._();

/// Reconocimiento de texto en el dispositivo.

final class TextRecognitionServiceProvider
    extends
        $FunctionalProvider<
          TextRecognitionService,
          TextRecognitionService,
          TextRecognitionService
        >
    with $Provider<TextRecognitionService> {
  /// Reconocimiento de texto en el dispositivo.
  TextRecognitionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textRecognitionServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textRecognitionServiceHash();

  @$internal
  @override
  $ProviderElement<TextRecognitionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TextRecognitionService create(Ref ref) {
    return textRecognitionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TextRecognitionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TextRecognitionService>(value),
    );
  }
}

String _$textRecognitionServiceHash() =>
    r'e88d86d55ad17ecc7faef1a1fdfa00f721a7fc6b';

/// Lector de codigos QR en el dispositivo.

@ProviderFor(qrScannerService)
final qrScannerServiceProvider = QrScannerServiceProvider._();

/// Lector de codigos QR en el dispositivo.

final class QrScannerServiceProvider
    extends
        $FunctionalProvider<
          QrScannerService,
          QrScannerService,
          QrScannerService
        >
    with $Provider<QrScannerService> {
  /// Lector de codigos QR en el dispositivo.
  QrScannerServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'qrScannerServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$qrScannerServiceHash();

  @$internal
  @override
  $ProviderElement<QrScannerService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  QrScannerService create(Ref ref) {
    return qrScannerService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QrScannerService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QrScannerService>(value),
    );
  }
}

String _$qrScannerServiceHash() => r'7b682871b971032f5ae6c4a87d129b0110995d8b';

/// Detector nativo de emulador o simulador.

@ProviderFor(runtimeEnvironmentService)
final runtimeEnvironmentServiceProvider = RuntimeEnvironmentServiceProvider._();

/// Detector nativo de emulador o simulador.

final class RuntimeEnvironmentServiceProvider
    extends
        $FunctionalProvider<
          RuntimeEnvironmentService,
          RuntimeEnvironmentService,
          RuntimeEnvironmentService
        >
    with $Provider<RuntimeEnvironmentService> {
  /// Detector nativo de emulador o simulador.
  RuntimeEnvironmentServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'runtimeEnvironmentServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$runtimeEnvironmentServiceHash();

  @$internal
  @override
  $ProviderElement<RuntimeEnvironmentService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RuntimeEnvironmentService create(Ref ref) {
    return runtimeEnvironmentService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RuntimeEnvironmentService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RuntimeEnvironmentService>(value),
    );
  }
}

String _$runtimeEnvironmentServiceHash() =>
    r'2d6c01adfc781373942e567e91bf1a9a39bff672';

/// Veredicto de firma de la app, resuelto en el arranque.
///
/// Parte de `official` solo en debug (los tests y `flutter run`); en release
/// parte de `unknown` para que, si el arranque no lo resolvio, falle cerrado.
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.

@ProviderFor(AppSignature)
final appSignatureProvider = AppSignatureProvider._();

/// Veredicto de firma de la app, resuelto en el arranque.
///
/// Parte de `official` solo en debug (los tests y `flutter run`); en release
/// parte de `unknown` para que, si el arranque no lo resolvio, falle cerrado.
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.
final class AppSignatureProvider
    extends $NotifierProvider<AppSignature, AppSignatureStatus> {
  /// Veredicto de firma de la app, resuelto en el arranque.
  ///
  /// Parte de `official` solo en debug (los tests y `flutter run`); en release
  /// parte de `unknown` para que, si el arranque no lo resolvio, falle cerrado.
  /// Es sincrono, asi que el reintento automatico de Riverpod no aplica.
  AppSignatureProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appSignatureProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appSignatureHash();

  @$internal
  @override
  AppSignature create() => AppSignature();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppSignatureStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppSignatureStatus>(value),
    );
  }
}

String _$appSignatureHash() => r'b9648c06c93f54b693cc0d9efa34537b8e614327';

/// Veredicto de firma de la app, resuelto en el arranque.
///
/// Parte de `official` solo en debug (los tests y `flutter run`); en release
/// parte de `unknown` para que, si el arranque no lo resolvio, falle cerrado.
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.

abstract class _$AppSignature extends $Notifier<AppSignatureStatus> {
  AppSignatureStatus build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AppSignatureStatus, AppSignatureStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppSignatureStatus, AppSignatureStatus>,
              AppSignatureStatus,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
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

@ProviderFor(emulatorCedulaScanShortcutEnabled)
final emulatorCedulaScanShortcutEnabledProvider =
    EmulatorCedulaScanShortcutEnabledProvider._();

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

final class EmulatorCedulaScanShortcutEnabledProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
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
  EmulatorCedulaScanShortcutEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'emulatorCedulaScanShortcutEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$emulatorCedulaScanShortcutEnabledHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return emulatorCedulaScanShortcutEnabled(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$emulatorCedulaScanShortcutEnabledHash() =>
    r'7bc46cf3c8d39daa42c87463baabaa38d944120e';

/// Fabrica de camaras.
///
/// Devuelve una **fabrica** y no una instancia porque cada pantalla de captura
/// necesita su propia camara con su propio ciclo de vida: si compartieran una,
/// salir de la prueba de vida liberaria la camara que la foto de cedula todavia
/// esta usando.
///
/// Los tests sobreescriben este provider con una que devuelva
/// [FakeCameraFacade]; ver `test/` para el patron.

@ProviderFor(cameraFacadeFactory)
final cameraFacadeFactoryProvider = CameraFacadeFactoryProvider._();

/// Fabrica de camaras.
///
/// Devuelve una **fabrica** y no una instancia porque cada pantalla de captura
/// necesita su propia camara con su propio ciclo de vida: si compartieran una,
/// salir de la prueba de vida liberaria la camara que la foto de cedula todavia
/// esta usando.
///
/// Los tests sobreescriben este provider con una que devuelva
/// [FakeCameraFacade]; ver `test/` para el patron.

final class CameraFacadeFactoryProvider
    extends
        $FunctionalProvider<
          CameraFacade Function(),
          CameraFacade Function(),
          CameraFacade Function()
        >
    with $Provider<CameraFacade Function()> {
  /// Fabrica de camaras.
  ///
  /// Devuelve una **fabrica** y no una instancia porque cada pantalla de captura
  /// necesita su propia camara con su propio ciclo de vida: si compartieran una,
  /// salir de la prueba de vida liberaria la camara que la foto de cedula todavia
  /// esta usando.
  ///
  /// Los tests sobreescriben este provider con una que devuelva
  /// [FakeCameraFacade]; ver `test/` para el patron.
  CameraFacadeFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cameraFacadeFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cameraFacadeFactoryHash();

  @$internal
  @override
  $ProviderElement<CameraFacade Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CameraFacade Function() create(Ref ref) {
    return cameraFacadeFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CameraFacade Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CameraFacade Function()>(value),
    );
  }
}

String _$cameraFacadeFactoryHash() =>
    r'4a05f5d30ae7da7309632ef307a27ef8562a1b7c';

/// Si se muestran las ayudas de demostracion del diseno.
///
/// Son los textos "Demo: use 123456." y los botones "Simular fallo" /
/// "Simular sin servicio". Se atan a [AppConfig.useFakeAuth], que por
/// construccion **solo puede ser `true` en el flavor dev**: aunque alguien
/// escriba `USE_FAKE_AUTH: true` en `staging.json` o `prod.json`, ahi devuelve
/// `false`. Asi un boton de simulacion no puede llegar a produccion por un
/// error de configuracion.

@ProviderFor(demoHelpersEnabled)
final demoHelpersEnabledProvider = DemoHelpersEnabledProvider._();

/// Si se muestran las ayudas de demostracion del diseno.
///
/// Son los textos "Demo: use 123456." y los botones "Simular fallo" /
/// "Simular sin servicio". Se atan a [AppConfig.useFakeAuth], que por
/// construccion **solo puede ser `true` en el flavor dev**: aunque alguien
/// escriba `USE_FAKE_AUTH: true` en `staging.json` o `prod.json`, ahi devuelve
/// `false`. Asi un boton de simulacion no puede llegar a produccion por un
/// error de configuracion.

final class DemoHelpersEnabledProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Si se muestran las ayudas de demostracion del diseno.
  ///
  /// Son los textos "Demo: use 123456." y los botones "Simular fallo" /
  /// "Simular sin servicio". Se atan a [AppConfig.useFakeAuth], que por
  /// construccion **solo puede ser `true` en el flavor dev**: aunque alguien
  /// escriba `USE_FAKE_AUTH: true` en `staging.json` o `prod.json`, ahi devuelve
  /// `false`. Asi un boton de simulacion no puede llegar a produccion por un
  /// error de configuracion.
  DemoHelpersEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'demoHelpersEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$demoHelpersEnabledHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return demoHelpersEnabled(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$demoHelpersEnabledHash() =>
    r'5f0ff92c67387aa04eafc4128cf9f856624e445f';
