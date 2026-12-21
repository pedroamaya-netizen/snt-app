// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inscription_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente de la busqueda en el padron del onboarding.
///
/// Los catalogos del domicilio y las escrituras del expediente propio viven
/// en `core/taxpayer/taxpayer_providers.dart`: Perfil tambien los usa.

@ProviderFor(inscriptionApi)
final inscriptionApiProvider = InscriptionApiProvider._();

/// Cliente de la busqueda en el padron del onboarding.
///
/// Los catalogos del domicilio y las escrituras del expediente propio viven
/// en `core/taxpayer/taxpayer_providers.dart`: Perfil tambien los usa.

final class InscriptionApiProvider
    extends $FunctionalProvider<InscriptionApi, InscriptionApi, InscriptionApi>
    with $Provider<InscriptionApi> {
  /// Cliente de la busqueda en el padron del onboarding.
  ///
  /// Los catalogos del domicilio y las escrituras del expediente propio viven
  /// en `core/taxpayer/taxpayer_providers.dart`: Perfil tambien los usa.
  InscriptionApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inscriptionApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inscriptionApiHash();

  @$internal
  @override
  $ProviderElement<InscriptionApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  InscriptionApi create(Ref ref) {
    return inscriptionApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InscriptionApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InscriptionApi>(value),
    );
  }
}

String _$inscriptionApiHash() => r'6ac7bcd0471c9cc63bf69feb6eab4d6a81bc1941';

/// Busqueda en el padron, real o de demo segun el flavor.

@ProviderFor(registryRepository)
final registryRepositoryProvider = RegistryRepositoryProvider._();

/// Busqueda en el padron, real o de demo segun el flavor.

final class RegistryRepositoryProvider
    extends
        $FunctionalProvider<
          RegistryRepository,
          RegistryRepository,
          RegistryRepository
        >
    with $Provider<RegistryRepository> {
  /// Busqueda en el padron, real o de demo segun el flavor.
  RegistryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'registryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$registryRepositoryHash();

  @$internal
  @override
  $ProviderElement<RegistryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RegistryRepository create(Ref ref) {
    return registryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RegistryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RegistryRepository>(value),
    );
  }
}

String _$registryRepositoryHash() =>
    r'9a010c3b1aeee3cd526c9d920016ed26568b527f';

/// Paises del padron, para la nacionalidad de una cedula `E`. Anonimo y real
/// en todos los flavors.

@ProviderFor(countryCatalog)
final countryCatalogProvider = CountryCatalogProvider._();

/// Paises del padron, para la nacionalidad de una cedula `E`. Anonimo y real
/// en todos los flavors.

final class CountryCatalogProvider
    extends $FunctionalProvider<CountryCatalog, CountryCatalog, CountryCatalog>
    with $Provider<CountryCatalog> {
  /// Paises del padron, para la nacionalidad de una cedula `E`. Anonimo y real
  /// en todos los flavors.
  CountryCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'countryCatalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$countryCatalogHash();

  @$internal
  @override
  $ProviderElement<CountryCatalog> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CountryCatalog create(Ref ref) {
    return countryCatalog(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CountryCatalog value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CountryCatalog>(value),
    );
  }
}

String _$countryCatalogHash() => r'5a528655c03bf02ecfa5414fb366c3e443433740';
