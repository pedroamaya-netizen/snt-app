// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'situation_gate.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El [SituationGate] de la app, ya mirando la sesion y el primer plano.
///
/// `bootstrap()` lo lee una vez despues de restaurar la sesion para que
/// arranque.

@ProviderFor(situationGate)
final situationGateProvider = SituationGateProvider._();

/// El [SituationGate] de la app, ya mirando la sesion y el primer plano.
///
/// `bootstrap()` lo lee una vez despues de restaurar la sesion para que
/// arranque.

final class SituationGateProvider
    extends $FunctionalProvider<SituationGate, SituationGate, SituationGate>
    with $Provider<SituationGate> {
  /// El [SituationGate] de la app, ya mirando la sesion y el primer plano.
  ///
  /// `bootstrap()` lo lee una vez despues de restaurar la sesion para que
  /// arranque.
  SituationGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'situationGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$situationGateHash();

  @$internal
  @override
  $ProviderElement<SituationGate> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SituationGate create(Ref ref) {
    return situationGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SituationGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SituationGate>(value),
    );
  }
}

String _$situationGateHash() => r'e8a50f841f9f8d57319a66c758828551612067a5';
