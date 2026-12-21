// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_switch_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cuanto se queda a la vista «Cambiando a …» cuando el cambio sale bien:
/// 1,6 s, como en el prototipo. Los tests lo bajan a cero.

@ProviderFor(profileSwitchPause)
final profileSwitchPauseProvider = ProfileSwitchPauseProvider._();

/// Cuanto se queda a la vista «Cambiando a …» cuando el cambio sale bien:
/// 1,6 s, como en el prototipo. Los tests lo bajan a cero.

final class ProfileSwitchPauseProvider
    extends $FunctionalProvider<Duration, Duration, Duration>
    with $Provider<Duration> {
  /// Cuanto se queda a la vista «Cambiando a …» cuando el cambio sale bien:
  /// 1,6 s, como en el prototipo. Los tests lo bajan a cero.
  ProfileSwitchPauseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileSwitchPauseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileSwitchPauseHash();

  @$internal
  @override
  $ProviderElement<Duration> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Duration create(Ref ref) {
    return profileSwitchPause(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$profileSwitchPauseHash() =>
    r'acb494d3e3be76411fa73a12bf5a1ba1f250bd1f';

/// Orquesta el cambio de perfil desde cualquier punto de la app.
///
/// Es el **unico** camino para cambiar de perfil: el selector del Inicio, el
/// Perfil, el Centro de notificaciones y el fin del onboarding llaman a
/// [select]. El perfil activo no se elige, se deriva de la identidad: este
/// notifier pide la identidad nueva y `activeProfileProvider` la refleja solo.

@ProviderFor(ProfileSwitchNotifier)
final profileSwitchProvider = ProfileSwitchNotifierProvider._();

/// Orquesta el cambio de perfil desde cualquier punto de la app.
///
/// Es el **unico** camino para cambiar de perfil: el selector del Inicio, el
/// Perfil, el Centro de notificaciones y el fin del onboarding llaman a
/// [select]. El perfil activo no se elige, se deriva de la identidad: este
/// notifier pide la identidad nueva y `activeProfileProvider` la refleja solo.
final class ProfileSwitchNotifierProvider
    extends $NotifierProvider<ProfileSwitchNotifier, ProfileSwitchState> {
  /// Orquesta el cambio de perfil desde cualquier punto de la app.
  ///
  /// Es el **unico** camino para cambiar de perfil: el selector del Inicio, el
  /// Perfil, el Centro de notificaciones y el fin del onboarding llaman a
  /// [select]. El perfil activo no se elige, se deriva de la identidad: este
  /// notifier pide la identidad nueva y `activeProfileProvider` la refleja solo.
  ProfileSwitchNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileSwitchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileSwitchNotifierHash();

  @$internal
  @override
  ProfileSwitchNotifier create() => ProfileSwitchNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileSwitchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileSwitchState>(value),
    );
  }
}

String _$profileSwitchNotifierHash() =>
    r'5ec45f6e13db87ce8d2350c86cbc3f4260996b9a';

/// Orquesta el cambio de perfil desde cualquier punto de la app.
///
/// Es el **unico** camino para cambiar de perfil: el selector del Inicio, el
/// Perfil, el Centro de notificaciones y el fin del onboarding llaman a
/// [select]. El perfil activo no se elige, se deriva de la identidad: este
/// notifier pide la identidad nueva y `activeProfileProvider` la refleja solo.

abstract class _$ProfileSwitchNotifier extends $Notifier<ProfileSwitchState> {
  ProfileSwitchState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ProfileSwitchState, ProfileSwitchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProfileSwitchState, ProfileSwitchState>,
              ProfileSwitchState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
