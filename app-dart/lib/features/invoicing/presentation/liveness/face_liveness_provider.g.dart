// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'face_liveness_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La fe de vida de Apacuana que usa esta build.
///
/// Es el unico punto de cambio: hoy la simulacion (solo `dev` con
/// `APACUANA_LIVENESS=simulated`) o la local de la DEMO (`local`, sin red);
/// cuando llegue el SDK, aqui va su implementacion y se borra
/// `liveness_simulated/`. Sin ninguna de las dos,
/// [UnavailableFaceLivenessLauncher].

@ProviderFor(faceLivenessLauncher)
final faceLivenessLauncherProvider = FaceLivenessLauncherProvider._();

/// La fe de vida de Apacuana que usa esta build.
///
/// Es el unico punto de cambio: hoy la simulacion (solo `dev` con
/// `APACUANA_LIVENESS=simulated`) o la local de la DEMO (`local`, sin red);
/// cuando llegue el SDK, aqui va su implementacion y se borra
/// `liveness_simulated/`. Sin ninguna de las dos,
/// [UnavailableFaceLivenessLauncher].

final class FaceLivenessLauncherProvider
    extends
        $FunctionalProvider<
          FaceLivenessLauncher,
          FaceLivenessLauncher,
          FaceLivenessLauncher
        >
    with $Provider<FaceLivenessLauncher> {
  /// La fe de vida de Apacuana que usa esta build.
  ///
  /// Es el unico punto de cambio: hoy la simulacion (solo `dev` con
  /// `APACUANA_LIVENESS=simulated`) o la local de la DEMO (`local`, sin red);
  /// cuando llegue el SDK, aqui va su implementacion y se borra
  /// `liveness_simulated/`. Sin ninguna de las dos,
  /// [UnavailableFaceLivenessLauncher].
  FaceLivenessLauncherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'faceLivenessLauncherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$faceLivenessLauncherHash();

  @$internal
  @override
  $ProviderElement<FaceLivenessLauncher> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FaceLivenessLauncher create(Ref ref) {
    return faceLivenessLauncher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FaceLivenessLauncher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FaceLivenessLauncher>(value),
    );
  }
}

String _$faceLivenessLauncherHash() =>
    r'181be3a14dc0fa0ab07fe60ec260abd0c5ec6b86';
