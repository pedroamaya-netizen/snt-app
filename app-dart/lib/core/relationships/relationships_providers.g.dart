// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'relationships_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST de relaciones sobre el cliente HTTP principal.

@ProviderFor(relationshipsApi)
final relationshipsApiProvider = RelationshipsApiProvider._();

/// Cliente REST de relaciones sobre el cliente HTTP principal.

final class RelationshipsApiProvider
    extends
        $FunctionalProvider<
          RelationshipsApi,
          RelationshipsApi,
          RelationshipsApi
        >
    with $Provider<RelationshipsApi> {
  /// Cliente REST de relaciones sobre el cliente HTTP principal.
  RelationshipsApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'relationshipsApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$relationshipsApiHash();

  @$internal
  @override
  $ProviderElement<RelationshipsApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RelationshipsApi create(Ref ref) {
    return relationshipsApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RelationshipsApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RelationshipsApi>(value),
    );
  }
}

String _$relationshipsApiHash() => r'932f2061a83889287d6a5325ad00ad7c46b92171';

/// Fuente de relaciones. Siempre la real: los fakes viven en los
/// repositorios demo de cada feature.

@ProviderFor(relationshipsSource)
final relationshipsSourceProvider = RelationshipsSourceProvider._();

/// Fuente de relaciones. Siempre la real: los fakes viven en los
/// repositorios demo de cada feature.

final class RelationshipsSourceProvider
    extends
        $FunctionalProvider<
          RelationshipsSource,
          RelationshipsSource,
          RelationshipsSource
        >
    with $Provider<RelationshipsSource> {
  /// Fuente de relaciones. Siempre la real: los fakes viven en los
  /// repositorios demo de cada feature.
  RelationshipsSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'relationshipsSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$relationshipsSourceHash();

  @$internal
  @override
  $ProviderElement<RelationshipsSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RelationshipsSource create(Ref ref) {
    return relationshipsSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RelationshipsSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RelationshipsSource>(value),
    );
  }
}

String _$relationshipsSourceHash() =>
    r'5ebad891f01d2dc60a41d853db9cfc2981fb2a8d';
