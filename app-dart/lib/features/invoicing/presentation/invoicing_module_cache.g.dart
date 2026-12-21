// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invoicing_module_cache.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La [InvoicingModuleCache] de la cuenta activa.
///
/// Observa la cuenta y el usuario de la sesion: un cambio de identidad o de
/// perfil arma una cache nueva y vacia. `keepAlive` para que la lectura
/// sobreviva entre pantallas, que es justo lo que se quiere compartir.

@ProviderFor(invoicingModuleCache)
final invoicingModuleCacheProvider = InvoicingModuleCacheProvider._();

/// La [InvoicingModuleCache] de la cuenta activa.
///
/// Observa la cuenta y el usuario de la sesion: un cambio de identidad o de
/// perfil arma una cache nueva y vacia. `keepAlive` para que la lectura
/// sobreviva entre pantallas, que es justo lo que se quiere compartir.

final class InvoicingModuleCacheProvider
    extends
        $FunctionalProvider<
          InvoicingModuleCache,
          InvoicingModuleCache,
          InvoicingModuleCache
        >
    with $Provider<InvoicingModuleCache> {
  /// La [InvoicingModuleCache] de la cuenta activa.
  ///
  /// Observa la cuenta y el usuario de la sesion: un cambio de identidad o de
  /// perfil arma una cache nueva y vacia. `keepAlive` para que la lectura
  /// sobreviva entre pantallas, que es justo lo que se quiere compartir.
  InvoicingModuleCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'invoicingModuleCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicingModuleCacheHash();

  @$internal
  @override
  $ProviderElement<InvoicingModuleCache> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InvoicingModuleCache create(Ref ref) {
    return invoicingModuleCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InvoicingModuleCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InvoicingModuleCache>(value),
    );
  }
}

String _$invoicingModuleCacheHash() =>
    r'e87a463a7b48012a063887221bab603cc5d3d3bb';
