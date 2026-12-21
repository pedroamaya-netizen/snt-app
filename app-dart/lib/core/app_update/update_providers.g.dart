// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fuente de la version minima.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— no hay consola y nada se bloquea, igual que con el push.
///
/// En `dev` la consola se consulta cada 5 minutos como mucho, para probar un
/// cambio sin esperar; en `staging` y `prod`, cada 30.

@ProviderFor(updatePolicySource)
final updatePolicySourceProvider = UpdatePolicySourceProvider._();

/// Fuente de la version minima.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— no hay consola y nada se bloquea, igual que con el push.
///
/// En `dev` la consola se consulta cada 5 minutos como mucho, para probar un
/// cambio sin esperar; en `staging` y `prod`, cada 30.

final class UpdatePolicySourceProvider
    extends
        $FunctionalProvider<
          UpdatePolicySource,
          UpdatePolicySource,
          UpdatePolicySource
        >
    with $Provider<UpdatePolicySource> {
  /// Fuente de la version minima.
  ///
  /// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
  /// lo arranca— no hay consola y nada se bloquea, igual que con el push.
  ///
  /// En `dev` la consola se consulta cada 5 minutos como mucho, para probar un
  /// cambio sin esperar; en `staging` y `prod`, cada 30.
  UpdatePolicySourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updatePolicySourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updatePolicySourceHash();

  @$internal
  @override
  $ProviderElement<UpdatePolicySource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UpdatePolicySource create(Ref ref) {
    return updatePolicySource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdatePolicySource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdatePolicySource>(value),
    );
  }
}

String _$updatePolicySourceHash() =>
    r'aa5633a2e5c3302206627ec0ab79e25a1a11f3b7';

/// Lee el numero de build instalado (el `+N` del `pubspec.yaml`).

@ProviderFor(installedBuild)
final installedBuildProvider = InstalledBuildProvider._();

/// Lee el numero de build instalado (el `+N` del `pubspec.yaml`).

final class InstalledBuildProvider
    extends
        $FunctionalProvider<
          InstalledBuildReader,
          InstalledBuildReader,
          InstalledBuildReader
        >
    with $Provider<InstalledBuildReader> {
  /// Lee el numero de build instalado (el `+N` del `pubspec.yaml`).
  InstalledBuildProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'installedBuildProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$installedBuildHash();

  @$internal
  @override
  $ProviderElement<InstalledBuildReader> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InstalledBuildReader create(Ref ref) {
    return installedBuild(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InstalledBuildReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InstalledBuildReader>(value),
    );
  }
}

String _$installedBuildHash() => r'8eb64a4c23aecb7bbefc6e15ac37634249f58537';

/// Si esta version todavia puede usarse. Ver [UpdateGate].
///
/// Vuelve a preguntar a la consola cada vez que la app vuelve a primer
/// plano: quien la deja abierta el dia del corte no espera a reabrirla.

@ProviderFor(updateGate)
final updateGateProvider = UpdateGateProvider._();

/// Si esta version todavia puede usarse. Ver [UpdateGate].
///
/// Vuelve a preguntar a la consola cada vez que la app vuelve a primer
/// plano: quien la deja abierta el dia del corte no espera a reabrirla.

final class UpdateGateProvider
    extends $FunctionalProvider<UpdateGate, UpdateGate, UpdateGate>
    with $Provider<UpdateGate> {
  /// Si esta version todavia puede usarse. Ver [UpdateGate].
  ///
  /// Vuelve a preguntar a la consola cada vez que la app vuelve a primer
  /// plano: quien la deja abierta el dia del corte no espera a reabrirla.
  UpdateGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updateGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updateGateHash();

  @$internal
  @override
  $ProviderElement<UpdateGate> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UpdateGate create(Ref ref) {
    return updateGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdateGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdateGate>(value),
    );
  }
}

String _$updateGateHash() => r'9a887df4843b977cb66fad143fe7d197e23996f5';
