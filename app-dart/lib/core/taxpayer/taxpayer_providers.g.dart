// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'taxpayer_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST de `tax-payer` sobre el cliente HTTP principal.

@ProviderFor(taxpayerApi)
final taxpayerApiProvider = TaxpayerApiProvider._();

/// Cliente REST de `tax-payer` sobre el cliente HTTP principal.

final class TaxpayerApiProvider
    extends $FunctionalProvider<TaxpayerApi, TaxpayerApi, TaxpayerApi>
    with $Provider<TaxpayerApi> {
  /// Cliente REST de `tax-payer` sobre el cliente HTTP principal.
  TaxpayerApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taxpayerApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxpayerApiHash();

  @$internal
  @override
  $ProviderElement<TaxpayerApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaxpayerApi create(Ref ref) {
    return taxpayerApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerApi>(value),
    );
  }
}

String _$taxpayerApiHash() => r'f2f6098b3fa833481fcf006ac1be06b7d7326743';

/// Fuente activa del perfil del padron, real o falsa segun el flavor.
///
/// `keepAlive` porque la cache es justamente lo que evita pedir el perfil una
/// vez por pantalla. `AppConfig.useFakeAuth` ya cruza la bandera con el
/// flavor, asi que el fake no puede colarse fuera de `dev`.

@ProviderFor(taxpayerProfileSource)
final taxpayerProfileSourceProvider = TaxpayerProfileSourceProvider._();

/// Fuente activa del perfil del padron, real o falsa segun el flavor.
///
/// `keepAlive` porque la cache es justamente lo que evita pedir el perfil una
/// vez por pantalla. `AppConfig.useFakeAuth` ya cruza la bandera con el
/// flavor, asi que el fake no puede colarse fuera de `dev`.

final class TaxpayerProfileSourceProvider
    extends
        $FunctionalProvider<
          TaxpayerProfileSource,
          TaxpayerProfileSource,
          TaxpayerProfileSource
        >
    with $Provider<TaxpayerProfileSource> {
  /// Fuente activa del perfil del padron, real o falsa segun el flavor.
  ///
  /// `keepAlive` porque la cache es justamente lo que evita pedir el perfil una
  /// vez por pantalla. `AppConfig.useFakeAuth` ya cruza la bandera con el
  /// flavor, asi que el fake no puede colarse fuera de `dev`.
  TaxpayerProfileSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taxpayerProfileSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxpayerProfileSourceHash();

  @$internal
  @override
  $ProviderElement<TaxpayerProfileSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaxpayerProfileSource create(Ref ref) {
    return taxpayerProfileSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerProfileSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerProfileSource>(value),
    );
  }
}

String _$taxpayerProfileSourceHash() =>
    r'860112a4edd9955c323c65725bede30e554af111';

/// Cliente de los catalogos del domicilio.

@ProviderFor(catalogApi)
final catalogApiProvider = CatalogApiProvider._();

/// Cliente de los catalogos del domicilio.

final class CatalogApiProvider
    extends $FunctionalProvider<CatalogApi, CatalogApi, CatalogApi>
    with $Provider<CatalogApi> {
  /// Cliente de los catalogos del domicilio.
  CatalogApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'catalogApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$catalogApiHash();

  @$internal
  @override
  $ProviderElement<CatalogApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CatalogApi create(Ref ref) {
    return catalogApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CatalogApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CatalogApi>(value),
    );
  }
}

String _$catalogApiHash() => r'8053425e4fa84b80aad730ece737d7f709f44e78';

/// Catalogos del domicilio.
///
/// Siempre los reales, tambien con `USE_FAKE_AUTH`: son anonimos y existen en
/// dev, y un catalogo inventado probaria un formulario que no es el de la app.
/// `keepAlive` porque la cache del repositorio es lo que evita repetirlos.

@ProviderFor(addressCatalogRepository)
final addressCatalogRepositoryProvider = AddressCatalogRepositoryProvider._();

/// Catalogos del domicilio.
///
/// Siempre los reales, tambien con `USE_FAKE_AUTH`: son anonimos y existen en
/// dev, y un catalogo inventado probaria un formulario que no es el de la app.
/// `keepAlive` porque la cache del repositorio es lo que evita repetirlos.

final class AddressCatalogRepositoryProvider
    extends
        $FunctionalProvider<
          AddressCatalogRepository,
          AddressCatalogRepository,
          AddressCatalogRepository
        >
    with $Provider<AddressCatalogRepository> {
  /// Catalogos del domicilio.
  ///
  /// Siempre los reales, tambien con `USE_FAKE_AUTH`: son anonimos y existen en
  /// dev, y un catalogo inventado probaria un formulario que no es el de la app.
  /// `keepAlive` porque la cache del repositorio es lo que evita repetirlos.
  AddressCatalogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'addressCatalogRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$addressCatalogRepositoryHash();

  @$internal
  @override
  $ProviderElement<AddressCatalogRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AddressCatalogRepository create(Ref ref) {
    return addressCatalogRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AddressCatalogRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AddressCatalogRepository>(value),
    );
  }
}

String _$addressCatalogRepositoryHash() =>
    r'aab5b8c97871bb3db90c8a7eeb53b0e2810b559d';

/// Cliente de las escrituras del expediente propio.

@ProviderFor(taxpayerUpdateApi)
final taxpayerUpdateApiProvider = TaxpayerUpdateApiProvider._();

/// Cliente de las escrituras del expediente propio.

final class TaxpayerUpdateApiProvider
    extends
        $FunctionalProvider<
          TaxpayerUpdateApi,
          TaxpayerUpdateApi,
          TaxpayerUpdateApi
        >
    with $Provider<TaxpayerUpdateApi> {
  /// Cliente de las escrituras del expediente propio.
  TaxpayerUpdateApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taxpayerUpdateApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxpayerUpdateApiHash();

  @$internal
  @override
  $ProviderElement<TaxpayerUpdateApi> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaxpayerUpdateApi create(Ref ref) {
    return taxpayerUpdateApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerUpdateApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerUpdateApi>(value),
    );
  }
}

String _$taxpayerUpdateApiHash() => r'856c28c1368b517b63203b7585088d925f8d69b2';

/// Escrituras reales del correo, el telefono y el domicilio fiscal, y la
/// lectura del domicilio.
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
/// En el onboarding, que un recorrido use esta o
/// [demoTaxpayerUpdateRepository] lo decide `OnboardingData.writesToRegistry`,
/// no este provider.

@ProviderFor(taxpayerUpdateRepository)
final taxpayerUpdateRepositoryProvider = TaxpayerUpdateRepositoryProvider._();

/// Escrituras reales del correo, el telefono y el domicilio fiscal, y la
/// lectura del domicilio.
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
/// En el onboarding, que un recorrido use esta o
/// [demoTaxpayerUpdateRepository] lo decide `OnboardingData.writesToRegistry`,
/// no este provider.

final class TaxpayerUpdateRepositoryProvider
    extends
        $FunctionalProvider<
          TaxpayerUpdateRepository,
          TaxpayerUpdateRepository,
          TaxpayerUpdateRepository
        >
    with $Provider<TaxpayerUpdateRepository> {
  /// Escrituras reales del correo, el telefono y el domicilio fiscal, y la
  /// lectura del domicilio.
  ///
  /// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
  /// En el onboarding, que un recorrido use esta o
  /// [demoTaxpayerUpdateRepository] lo decide `OnboardingData.writesToRegistry`,
  /// no este provider.
  TaxpayerUpdateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taxpayerUpdateRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxpayerUpdateRepositoryHash();

  @$internal
  @override
  $ProviderElement<TaxpayerUpdateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaxpayerUpdateRepository create(Ref ref) {
    return taxpayerUpdateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerUpdateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerUpdateRepository>(value),
    );
  }
}

String _$taxpayerUpdateRepositoryHash() =>
    r'5d72d33a6e3e72586033d154aa9e9c0daaa0f759';

/// Escrituras de demo, para los recorridos sin una sesion real del
/// contribuyente. Es un provider y no una constante para que los tests la
/// reemplacen sin latencia.

@ProviderFor(demoTaxpayerUpdateRepository)
final demoTaxpayerUpdateRepositoryProvider =
    DemoTaxpayerUpdateRepositoryProvider._();

/// Escrituras de demo, para los recorridos sin una sesion real del
/// contribuyente. Es un provider y no una constante para que los tests la
/// reemplacen sin latencia.

final class DemoTaxpayerUpdateRepositoryProvider
    extends
        $FunctionalProvider<
          TaxpayerUpdateRepository,
          TaxpayerUpdateRepository,
          TaxpayerUpdateRepository
        >
    with $Provider<TaxpayerUpdateRepository> {
  /// Escrituras de demo, para los recorridos sin una sesion real del
  /// contribuyente. Es un provider y no una constante para que los tests la
  /// reemplacen sin latencia.
  DemoTaxpayerUpdateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'demoTaxpayerUpdateRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$demoTaxpayerUpdateRepositoryHash();

  @$internal
  @override
  $ProviderElement<TaxpayerUpdateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaxpayerUpdateRepository create(Ref ref) {
    return demoTaxpayerUpdateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerUpdateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerUpdateRepository>(value),
    );
  }
}

String _$demoTaxpayerUpdateRepositoryHash() =>
    r'bbbb30ebfe95a612f742cb69cbaa9be28c9de6b6';
