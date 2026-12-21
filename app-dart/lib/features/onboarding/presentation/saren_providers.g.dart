// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saren_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST de la consulta a SAREN.

@ProviderFor(sarenApi)
final sarenApiProvider = SarenApiProvider._();

/// Cliente REST de la consulta a SAREN.

final class SarenApiProvider
    extends $FunctionalProvider<SarenApi, SarenApi, SarenApi>
    with $Provider<SarenApi> {
  /// Cliente REST de la consulta a SAREN.
  SarenApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sarenApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sarenApiHash();

  @$internal
  @override
  $ProviderElement<SarenApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SarenApi create(Ref ref) {
    return sarenApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SarenApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SarenApi>(value),
    );
  }
}

String _$sarenApiHash() => r'748f85274bb01af037af8f17947f8f0e6b1727f5';

/// Consulta a SAREN, real o de demo segun el flavor.

@ProviderFor(sarenRepository)
final sarenRepositoryProvider = SarenRepositoryProvider._();

/// Consulta a SAREN, real o de demo segun el flavor.

final class SarenRepositoryProvider
    extends
        $FunctionalProvider<SarenRepository, SarenRepository, SarenRepository>
    with $Provider<SarenRepository> {
  /// Consulta a SAREN, real o de demo segun el flavor.
  SarenRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sarenRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sarenRepositoryHash();

  @$internal
  @override
  $ProviderElement<SarenRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SarenRepository create(Ref ref) {
    return sarenRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SarenRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SarenRepository>(value),
    );
  }
}

String _$sarenRepositoryHash() => r'dcdc16472145f91ac3c7960ed4e77be3930cfd58';
