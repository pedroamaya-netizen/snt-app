// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_profile_switcher.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Implementacion que `bootstrap()` inyecta en `profileSwitcherProvider`.

@ProviderFor(authProfileSwitcher)
final authProfileSwitcherProvider = AuthProfileSwitcherProvider._();

/// Implementacion que `bootstrap()` inyecta en `profileSwitcherProvider`.

final class AuthProfileSwitcherProvider
    extends
        $FunctionalProvider<ProfileSwitcher, ProfileSwitcher, ProfileSwitcher>
    with $Provider<ProfileSwitcher> {
  /// Implementacion que `bootstrap()` inyecta en `profileSwitcherProvider`.
  AuthProfileSwitcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authProfileSwitcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authProfileSwitcherHash();

  @$internal
  @override
  $ProviderElement<ProfileSwitcher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ProfileSwitcher create(Ref ref) {
    return authProfileSwitcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileSwitcher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileSwitcher>(value),
    );
  }
}

String _$authProfileSwitcherHash() =>
    r'178c3cdb3f6f332f5f86ead7456a24bbb451b834';
