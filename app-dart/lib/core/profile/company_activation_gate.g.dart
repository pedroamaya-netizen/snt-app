// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_activation_gate.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Quien dice si una empresa esta activada.

@ProviderFor(companyActivationGate)
final companyActivationGateProvider = CompanyActivationGateProvider._();

/// Quien dice si una empresa esta activada.

final class CompanyActivationGateProvider
    extends
        $FunctionalProvider<
          CompanyActivationGate,
          CompanyActivationGate,
          CompanyActivationGate
        >
    with $Provider<CompanyActivationGate> {
  /// Quien dice si una empresa esta activada.
  CompanyActivationGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyActivationGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyActivationGateHash();

  @$internal
  @override
  $ProviderElement<CompanyActivationGate> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyActivationGate create(Ref ref) {
    return companyActivationGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyActivationGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyActivationGate>(value),
    );
  }
}

String _$companyActivationGateHash() =>
    r'dbe9991ece0e5c4707db3dd3ed4c813edb0b51c4';
