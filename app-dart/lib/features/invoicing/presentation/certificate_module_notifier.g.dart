// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'certificate_module_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Donde se guarda el certificado del telefono de cada cuenta.

@ProviderFor(deviceCertificateStore)
final deviceCertificateStoreProvider = DeviceCertificateStoreProvider._();

/// Donde se guarda el certificado del telefono de cada cuenta.

final class DeviceCertificateStoreProvider
    extends
        $FunctionalProvider<
          DeviceCertificateStore,
          DeviceCertificateStore,
          DeviceCertificateStore
        >
    with $Provider<DeviceCertificateStore> {
  /// Donde se guarda el certificado del telefono de cada cuenta.
  DeviceCertificateStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceCertificateStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceCertificateStoreHash();

  @$internal
  @override
  $ProviderElement<DeviceCertificateStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeviceCertificateStore create(Ref ref) {
    return deviceCertificateStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceCertificateStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceCertificateStore>(value),
    );
  }
}

String _$deviceCertificateStoreHash() =>
    r'894f20c5782cfa4c51c30ce439b0af57724ab1a1';

/// El alias de la llave del telefono con la que firma la sesion, o `null`
/// si este telefono no la tiene (otro telefono, reinstalacion).
///
/// Solo cuenta la llave que el core acepto o la heredada (ver
/// [resolveDeviceKeyAlias]) y que de verdad sigue en el AndroidKeyStore.
/// `keepAlive`: se lee desde las hojas de firma, que no la escuchan; se
/// recalcula sola al cambiar la cuenta y con `ref.invalidate` cuando se
/// adopta una llave nueva.

@ProviderFor(deviceSigningKey)
final deviceSigningKeyProvider = DeviceSigningKeyProvider._();

/// El alias de la llave del telefono con la que firma la sesion, o `null`
/// si este telefono no la tiene (otro telefono, reinstalacion).
///
/// Solo cuenta la llave que el core acepto o la heredada (ver
/// [resolveDeviceKeyAlias]) y que de verdad sigue en el AndroidKeyStore.
/// `keepAlive`: se lee desde las hojas de firma, que no la escuchan; se
/// recalcula sola al cambiar la cuenta y con `ref.invalidate` cuando se
/// adopta una llave nueva.

final class DeviceSigningKeyProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// El alias de la llave del telefono con la que firma la sesion, o `null`
  /// si este telefono no la tiene (otro telefono, reinstalacion).
  ///
  /// Solo cuenta la llave que el core acepto o la heredada (ver
  /// [resolveDeviceKeyAlias]) y que de verdad sigue en el AndroidKeyStore.
  /// `keepAlive`: se lee desde las hojas de firma, que no la escuchan; se
  /// recalcula sola al cambiar la cuenta y con `ref.invalidate` cuando se
  /// adopta una llave nueva.
  DeviceSigningKeyProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'deviceSigningKeyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceSigningKeyHash();

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    return deviceSigningKey(ref);
  }
}

String _$deviceSigningKeyHash() => r'aa383e626bd0b5600175e014129eac6375408d5e';

/// Si la cuenta activa firma con la llave del telefono: lo que dice el core,
/// no lo que haya guardado aqui.
///
/// El core exige la firma del telefono cuando el alta llevo CSR, y solo
/// entonces manda `estadoDispositivo` (`deviceCertificateStatus != null`);
/// con eso el `pin` ya no autoriza la conversion. Es la unica fuente para
/// decidir entre la llave del telefono y la clave.
///
/// `keepAlive` para que no se descarte a mitad de una lectura de
/// `.future`; observa la identidad y el perfil, asi que se vuelve a leer al
/// cambiar de sesion, y se invalida al pedir el certificado y cuando el core
/// contesta `FIRMA_DISPOSITIVO_REQUERIDA`. Si el modulo no se puede leer y
/// este telefono tiene la llave, cuenta como que si; si tampoco, lanza.

@ProviderFor(hasDeviceCertificate)
final hasDeviceCertificateProvider = HasDeviceCertificateProvider._();

/// Si la cuenta activa firma con la llave del telefono: lo que dice el core,
/// no lo que haya guardado aqui.
///
/// El core exige la firma del telefono cuando el alta llevo CSR, y solo
/// entonces manda `estadoDispositivo` (`deviceCertificateStatus != null`);
/// con eso el `pin` ya no autoriza la conversion. Es la unica fuente para
/// decidir entre la llave del telefono y la clave.
///
/// `keepAlive` para que no se descarte a mitad de una lectura de
/// `.future`; observa la identidad y el perfil, asi que se vuelve a leer al
/// cambiar de sesion, y se invalida al pedir el certificado y cuando el core
/// contesta `FIRMA_DISPOSITIVO_REQUERIDA`. Si el modulo no se puede leer y
/// este telefono tiene la llave, cuenta como que si; si tampoco, lanza.

final class HasDeviceCertificateProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Si la cuenta activa firma con la llave del telefono: lo que dice el core,
  /// no lo que haya guardado aqui.
  ///
  /// El core exige la firma del telefono cuando el alta llevo CSR, y solo
  /// entonces manda `estadoDispositivo` (`deviceCertificateStatus != null`);
  /// con eso el `pin` ya no autoriza la conversion. Es la unica fuente para
  /// decidir entre la llave del telefono y la clave.
  ///
  /// `keepAlive` para que no se descarte a mitad de una lectura de
  /// `.future`; observa la identidad y el perfil, asi que se vuelve a leer al
  /// cambiar de sesion, y se invalida al pedir el certificado y cuando el core
  /// contesta `FIRMA_DISPOSITIVO_REQUERIDA`. Si el modulo no se puede leer y
  /// este telefono tiene la llave, cuenta como que si; si tampoco, lanza.
  HasDeviceCertificateProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'hasDeviceCertificateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hasDeviceCertificateHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return hasDeviceCertificate(ref);
  }
}

String _$hasDeviceCertificateHash() =>
    r'e09e185e7b864efcb72868b0ab73b6bb22faa832';

/// El modulo de facturacion de la cuenta, para la pantalla del certificado.
///
/// Lee solo `modulo-facturacion` (no los documentos del inicio), de la
/// lectura compartida (`InvoicingModuleCache`): abrir la pantalla no
/// sincroniza nada. La sincronizacion con el ente certificador es [sync],
/// que la persona pide con «Actualizar» (y que corre tras revocar).

@ProviderFor(CertificateModule)
final certificateModuleProvider = CertificateModuleProvider._();

/// El modulo de facturacion de la cuenta, para la pantalla del certificado.
///
/// Lee solo `modulo-facturacion` (no los documentos del inicio), de la
/// lectura compartida (`InvoicingModuleCache`): abrir la pantalla no
/// sincroniza nada. La sincronizacion con el ente certificador es [sync],
/// que la persona pide con «Actualizar» (y que corre tras revocar).
final class CertificateModuleProvider
    extends $AsyncNotifierProvider<CertificateModule, InvoicingModule> {
  /// El modulo de facturacion de la cuenta, para la pantalla del certificado.
  ///
  /// Lee solo `modulo-facturacion` (no los documentos del inicio), de la
  /// lectura compartida (`InvoicingModuleCache`): abrir la pantalla no
  /// sincroniza nada. La sincronizacion con el ente certificador es [sync],
  /// que la persona pide con «Actualizar» (y que corre tras revocar).
  CertificateModuleProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'certificateModuleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$certificateModuleHash();

  @$internal
  @override
  CertificateModule create() => CertificateModule();
}

String _$certificateModuleHash() => r'7ef70b86ba8136a294bb52f5c35b975fe14bfb03';

/// El modulo de facturacion de la cuenta, para la pantalla del certificado.
///
/// Lee solo `modulo-facturacion` (no los documentos del inicio), de la
/// lectura compartida (`InvoicingModuleCache`): abrir la pantalla no
/// sincroniza nada. La sincronizacion con el ente certificador es [sync],
/// que la persona pide con «Actualizar» (y que corre tras revocar).

abstract class _$CertificateModule extends $AsyncNotifier<InvoicingModule> {
  FutureOr<InvoicingModule> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<InvoicingModule>, InvoicingModule>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<InvoicingModule>, InvoicingModule>,
              AsyncValue<InvoicingModule>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
