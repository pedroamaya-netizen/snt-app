// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_rif_fetcher.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Default inofensivo: sin el override de `bootstrap.dart` no se guarda nada y
/// la vinculacion funciona igual.

@ProviderFor(savedRifFetcher)
final savedRifFetcherProvider = SavedRifFetcherProvider._();

/// Default inofensivo: sin el override de `bootstrap.dart` no se guarda nada y
/// la vinculacion funciona igual.

final class SavedRifFetcherProvider
    extends
        $FunctionalProvider<SavedRifFetcher, SavedRifFetcher, SavedRifFetcher>
    with $Provider<SavedRifFetcher> {
  /// Default inofensivo: sin el override de `bootstrap.dart` no se guarda nada y
  /// la vinculacion funciona igual.
  SavedRifFetcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedRifFetcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedRifFetcherHash();

  @$internal
  @override
  $ProviderElement<SavedRifFetcher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SavedRifFetcher create(Ref ref) {
    return savedRifFetcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavedRifFetcher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavedRifFetcher>(value),
    );
  }
}

String _$savedRifFetcherHash() => r'52c060486683dc234ce69fc79ae37a2a88cef03c';
