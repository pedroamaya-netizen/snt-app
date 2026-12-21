// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tax_account_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST de `tax-account-service` sobre el cliente HTTP principal.

@ProviderFor(taxAccountApi)
final taxAccountApiProvider = TaxAccountApiProvider._();

/// Cliente REST de `tax-account-service` sobre el cliente HTTP principal.

final class TaxAccountApiProvider
    extends $FunctionalProvider<TaxAccountApi, TaxAccountApi, TaxAccountApi>
    with $Provider<TaxAccountApi> {
  /// Cliente REST de `tax-account-service` sobre el cliente HTTP principal.
  TaxAccountApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taxAccountApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxAccountApiHash();

  @$internal
  @override
  $ProviderElement<TaxAccountApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaxAccountApi create(Ref ref) {
    return taxAccountApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxAccountApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxAccountApi>(value),
    );
  }
}

String _$taxAccountApiHash() => r'7e51a96758d2094d0c292d2c166811ce8e9a5187';

/// Fuente activa de la cuenta tributaria, real o falsa segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el fake
/// no puede colarse fuera de `dev`: con el login falso no hay un JWT que el
/// backend acepte, y la fuente real responderia 401 en cada pantalla.

@ProviderFor(taxAccountSource)
final taxAccountSourceProvider = TaxAccountSourceProvider._();

/// Fuente activa de la cuenta tributaria, real o falsa segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el fake
/// no puede colarse fuera de `dev`: con el login falso no hay un JWT que el
/// backend acepte, y la fuente real responderia 401 en cada pantalla.

final class TaxAccountSourceProvider
    extends
        $FunctionalProvider<
          TaxAccountSource,
          TaxAccountSource,
          TaxAccountSource
        >
    with $Provider<TaxAccountSource> {
  /// Fuente activa de la cuenta tributaria, real o falsa segun el flavor.
  ///
  /// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el fake
  /// no puede colarse fuera de `dev`: con el login falso no hay un JWT que el
  /// backend acepte, y la fuente real responderia 401 en cada pantalla.
  TaxAccountSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taxAccountSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxAccountSourceHash();

  @$internal
  @override
  $ProviderElement<TaxAccountSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaxAccountSource create(Ref ref) {
    return taxAccountSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxAccountSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxAccountSource>(value),
    );
  }
}

String _$taxAccountSourceHash() => r'4e8066273ac86560f86623b46d136c15e48ae0a1';
