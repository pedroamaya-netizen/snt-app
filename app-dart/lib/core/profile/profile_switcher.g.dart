// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_switcher.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Implementacion activa. La sobreescribe `bootstrap.dart`.

@ProviderFor(profileSwitcher)
final profileSwitcherProvider = ProfileSwitcherProvider._();

/// Implementacion activa. La sobreescribe `bootstrap.dart`.

final class ProfileSwitcherProvider
    extends
        $FunctionalProvider<ProfileSwitcher, ProfileSwitcher, ProfileSwitcher>
    with $Provider<ProfileSwitcher> {
  /// Implementacion activa. La sobreescribe `bootstrap.dart`.
  ProfileSwitcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileSwitcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileSwitcherHash();

  @$internal
  @override
  $ProviderElement<ProfileSwitcher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ProfileSwitcher create(Ref ref) {
    return profileSwitcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileSwitcher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileSwitcher>(value),
    );
  }
}

String _$profileSwitcherHash() => r'194e2edf846fe6df99bb35af8a1f8af581a9ca24';
