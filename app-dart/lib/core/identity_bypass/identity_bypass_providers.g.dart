// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'identity_bypass_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Atajo "Saltar verificación" del flavor dev.
///
/// Fuera de dev no se puede construir. La condicion es constante: en staging
/// y prod el resto del cuerpo es codigo muerto y el compilador elimina
/// [ApiIdentityBypass] con la ruta del endpoint. Los llamadores igual lo
/// ponen detras de `AppConfig.identityBypassIncluded`; esto es el segundo
/// cerrojo.

@ProviderFor(identityBypass)
final identityBypassProvider = IdentityBypassProvider._();

/// Atajo "Saltar verificación" del flavor dev.
///
/// Fuera de dev no se puede construir. La condicion es constante: en staging
/// y prod el resto del cuerpo es codigo muerto y el compilador elimina
/// [ApiIdentityBypass] con la ruta del endpoint. Los llamadores igual lo
/// ponen detras de `AppConfig.identityBypassIncluded`; esto es el segundo
/// cerrojo.

final class IdentityBypassProvider
    extends $FunctionalProvider<IdentityBypass, IdentityBypass, IdentityBypass>
    with $Provider<IdentityBypass> {
  /// Atajo "Saltar verificación" del flavor dev.
  ///
  /// Fuera de dev no se puede construir. La condicion es constante: en staging
  /// y prod el resto del cuerpo es codigo muerto y el compilador elimina
  /// [ApiIdentityBypass] con la ruta del endpoint. Los llamadores igual lo
  /// ponen detras de `AppConfig.identityBypassIncluded`; esto es el segundo
  /// cerrojo.
  IdentityBypassProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'identityBypassProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$identityBypassHash();

  @$internal
  @override
  $ProviderElement<IdentityBypass> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  IdentityBypass create(Ref ref) {
    return identityBypass(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IdentityBypass value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IdentityBypass>(value),
    );
  }
}

String _$identityBypassHash() => r'4f2f42cdae76be738e707916377651ddc80a23f2';
