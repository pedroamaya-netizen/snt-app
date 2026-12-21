// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'biometric_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST del ingreso biometrico.

@ProviderFor(biometricApi)
final biometricApiProvider = BiometricApiProvider._();

/// Cliente REST del ingreso biometrico.

final class BiometricApiProvider
    extends $FunctionalProvider<BiometricApi, BiometricApi, BiometricApi>
    with $Provider<BiometricApi> {
  /// Cliente REST del ingreso biometrico.
  BiometricApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricApiHash();

  @$internal
  @override
  $ProviderElement<BiometricApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BiometricApi create(Ref ref) {
    return biometricApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiometricApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiometricApi>(value),
    );
  }
}

String _$biometricApiHash() => r'374ee67fc44053d57e6f336d162639572701abe7';

/// Endpoints del ingreso biometrico. Con `USE_FAKE_AUTH` (solo dev), el fake;
/// la constante va primero para que el fake no llegue al binario de release.

@ProviderFor(biometricRepository)
final biometricRepositoryProvider = BiometricRepositoryProvider._();

/// Endpoints del ingreso biometrico. Con `USE_FAKE_AUTH` (solo dev), el fake;
/// la constante va primero para que el fake no llegue al binario de release.

final class BiometricRepositoryProvider
    extends
        $FunctionalProvider<
          BiometricRepository,
          BiometricRepository,
          BiometricRepository
        >
    with $Provider<BiometricRepository> {
  /// Endpoints del ingreso biometrico. Con `USE_FAKE_AUTH` (solo dev), el fake;
  /// la constante va primero para que el fake no llegue al binario de release.
  BiometricRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricRepositoryHash();

  @$internal
  @override
  $ProviderElement<BiometricRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BiometricRepository create(Ref ref) {
    return biometricRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiometricRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiometricRepository>(value),
    );
  }
}

String _$biometricRepositoryHash() =>
    r'f9682b3b7b688dd1a4d808fae3bfaa41c09d9c44';

/// Registro local del equipo. Ver [BiometricCredentialStore].

@ProviderFor(biometricCredentialStore)
final biometricCredentialStoreProvider = BiometricCredentialStoreProvider._();

/// Registro local del equipo. Ver [BiometricCredentialStore].

final class BiometricCredentialStoreProvider
    extends
        $FunctionalProvider<
          BiometricCredentialStore,
          BiometricCredentialStore,
          BiometricCredentialStore
        >
    with $Provider<BiometricCredentialStore> {
  /// Registro local del equipo. Ver [BiometricCredentialStore].
  BiometricCredentialStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricCredentialStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricCredentialStoreHash();

  @$internal
  @override
  $ProviderElement<BiometricCredentialStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BiometricCredentialStore create(Ref ref) {
    return biometricCredentialStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiometricCredentialStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiometricCredentialStore>(value),
    );
  }
}

String _$biometricCredentialStoreHash() =>
    r'a7fb05ed3e77eb21a930a13076f21690ef745c6c';

/// Ingreso biometrico: activar, entrar, desactivar. Ver [BiometricSignin].

@ProviderFor(biometricSignin)
final biometricSigninProvider = BiometricSigninProvider._();

/// Ingreso biometrico: activar, entrar, desactivar. Ver [BiometricSignin].

final class BiometricSigninProvider
    extends
        $FunctionalProvider<BiometricSignin, BiometricSignin, BiometricSignin>
    with $Provider<BiometricSignin> {
  /// Ingreso biometrico: activar, entrar, desactivar. Ver [BiometricSignin].
  BiometricSigninProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricSigninProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricSigninHash();

  @$internal
  @override
  $ProviderElement<BiometricSignin> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BiometricSignin create(Ref ref) {
    return biometricSignin(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiometricSignin value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiometricSignin>(value),
    );
  }
}

String _$biometricSigninHash() => r'b01d4aede31a58ee26414bcaef84d59f9b45657a';

/// Clave retenida en memoria hasta el paso de biometria de los flujos de
/// alta. Ver [PendingBiometricPassword].

@ProviderFor(pendingBiometricPassword)
final pendingBiometricPasswordProvider = PendingBiometricPasswordProvider._();

/// Clave retenida en memoria hasta el paso de biometria de los flujos de
/// alta. Ver [PendingBiometricPassword].

final class PendingBiometricPasswordProvider
    extends
        $FunctionalProvider<
          PendingBiometricPassword,
          PendingBiometricPassword,
          PendingBiometricPassword
        >
    with $Provider<PendingBiometricPassword> {
  /// Clave retenida en memoria hasta el paso de biometria de los flujos de
  /// alta. Ver [PendingBiometricPassword].
  PendingBiometricPasswordProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingBiometricPasswordProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingBiometricPasswordHash();

  @$internal
  @override
  $ProviderElement<PendingBiometricPassword> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PendingBiometricPassword create(Ref ref) {
    return pendingBiometricPassword(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PendingBiometricPassword value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PendingBiometricPassword>(value),
    );
  }
}

String _$pendingBiometricPasswordHash() =>
    r'f6fd93239053e8d949f34623951e9aab3b47dba3';

/// Estado local de la vinculacion y comprobante del RIF guardado.

@ProviderFor(phoneLinkStore)
final phoneLinkStoreProvider = PhoneLinkStoreProvider._();

/// Estado local de la vinculacion y comprobante del RIF guardado.

final class PhoneLinkStoreProvider
    extends $FunctionalProvider<PhoneLinkStore, PhoneLinkStore, PhoneLinkStore>
    with $Provider<PhoneLinkStore> {
  /// Estado local de la vinculacion y comprobante del RIF guardado.
  PhoneLinkStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneLinkStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneLinkStoreHash();

  @$internal
  @override
  $ProviderElement<PhoneLinkStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhoneLinkStore create(Ref ref) {
    return phoneLinkStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhoneLinkStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhoneLinkStore>(value),
    );
  }
}

String _$phoneLinkStoreHash() => r'b06de39cf4bf67bcf474d87bd605199c648dfcb1';

/// Orquestador de la vinculacion del telefono. Ver [PhoneLinkService].

@ProviderFor(phoneLinkService)
final phoneLinkServiceProvider = PhoneLinkServiceProvider._();

/// Orquestador de la vinculacion del telefono. Ver [PhoneLinkService].

final class PhoneLinkServiceProvider
    extends
        $FunctionalProvider<
          PhoneLinkService,
          PhoneLinkService,
          PhoneLinkService
        >
    with $Provider<PhoneLinkService> {
  /// Orquestador de la vinculacion del telefono. Ver [PhoneLinkService].
  PhoneLinkServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneLinkServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneLinkServiceHash();

  @$internal
  @override
  $ProviderElement<PhoneLinkService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhoneLinkService create(Ref ref) {
    return phoneLinkService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhoneLinkService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhoneLinkService>(value),
    );
  }
}

String _$phoneLinkServiceHash() => r'f34cac0780963bb0174d16eee259ac76cba426b9';

/// `true` si el Inicio invita a entrar con la huella o el rostro: la
/// biometria es opcional desde el 30/11 y, mientras no este activa en este
/// telefono, el carrusel la recomienda primero. Ver
/// [BiometricSignin.shouldInvite]. Se invalida al activarla o desactivarla.

@ProviderFor(biometricInvite)
final biometricInviteProvider = BiometricInviteProvider._();

/// `true` si el Inicio invita a entrar con la huella o el rostro: la
/// biometria es opcional desde el 30/11 y, mientras no este activa en este
/// telefono, el carrusel la recomienda primero. Ver
/// [BiometricSignin.shouldInvite]. Se invalida al activarla o desactivarla.

final class BiometricInviteProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// `true` si el Inicio invita a entrar con la huella o el rostro: la
  /// biometria es opcional desde el 30/11 y, mientras no este activa en este
  /// telefono, el carrusel la recomienda primero. Ver
  /// [BiometricSignin.shouldInvite]. Se invalida al activarla o desactivarla.
  BiometricInviteProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'biometricInviteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricInviteHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return biometricInvite(ref);
  }
}

String _$biometricInviteHash() => r'0d51c86f89ec8663bc3e220d9b031b303c87a454';
