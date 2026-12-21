// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'credentials_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de credenciales.
///
/// Observa la identidad de sesion.

@ProviderFor(credentialsRepository)
final credentialsRepositoryProvider = CredentialsRepositoryProvider._();

/// Repositorio de credenciales.
///
/// Observa la identidad de sesion.

final class CredentialsRepositoryProvider
    extends
        $FunctionalProvider<
          CredentialsRepository,
          CredentialsRepository,
          CredentialsRepository
        >
    with $Provider<CredentialsRepository> {
  /// Repositorio de credenciales.
  ///
  /// Observa la identidad de sesion.
  CredentialsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'credentialsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$credentialsRepositoryHash();

  @$internal
  @override
  $ProviderElement<CredentialsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CredentialsRepository create(Ref ref) {
    return credentialsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CredentialsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CredentialsRepository>(value),
    );
  }
}

String _$credentialsRepositoryHash() =>
    r'2a9a665437d7c5b6389edff099ea6fe952acb481';

/// Implementacion real de [SavedRifFetcher] para inyectar desde `bootstrap`:
/// descarga el comprobante del perfil y lo serializa como JSON opaco.

@ProviderFor(credentialsSavedRifFetcher)
final credentialsSavedRifFetcherProvider =
    CredentialsSavedRifFetcherProvider._();

/// Implementacion real de [SavedRifFetcher] para inyectar desde `bootstrap`:
/// descarga el comprobante del perfil y lo serializa como JSON opaco.

final class CredentialsSavedRifFetcherProvider
    extends
        $FunctionalProvider<SavedRifFetcher, SavedRifFetcher, SavedRifFetcher>
    with $Provider<SavedRifFetcher> {
  /// Implementacion real de [SavedRifFetcher] para inyectar desde `bootstrap`:
  /// descarga el comprobante del perfil y lo serializa como JSON opaco.
  CredentialsSavedRifFetcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'credentialsSavedRifFetcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$credentialsSavedRifFetcherHash();

  @$internal
  @override
  $ProviderElement<SavedRifFetcher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SavedRifFetcher create(Ref ref) {
    return credentialsSavedRifFetcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavedRifFetcher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavedRifFetcher>(value),
    );
  }
}

String _$credentialsSavedRifFetcherHash() =>
    r'80246eb5165b4c110f140f7336fa4b9066d3f756';
