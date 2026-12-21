// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'legal_onboarding_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente de `/api/onboarding/legal/**`.

@ProviderFor(legalOnboardingApi)
final legalOnboardingApiProvider = LegalOnboardingApiProvider._();

/// Cliente de `/api/onboarding/legal/**`.

final class LegalOnboardingApiProvider
    extends
        $FunctionalProvider<
          LegalOnboardingApi,
          LegalOnboardingApi,
          LegalOnboardingApi
        >
    with $Provider<LegalOnboardingApi> {
  /// Cliente de `/api/onboarding/legal/**`.
  LegalOnboardingApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'legalOnboardingApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$legalOnboardingApiHash();

  @$internal
  @override
  $ProviderElement<LegalOnboardingApi> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LegalOnboardingApi create(Ref ref) {
    return legalOnboardingApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LegalOnboardingApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LegalOnboardingApi>(value),
    );
  }
}

String _$legalOnboardingApiHash() =>
    r'fd44e6d007b49b727ac4e6c1f5a9d78a548182ce';

/// Inscripcion y activacion de empresas, real o de demo segun el flavor.
///
/// Una sola instancia: el fake guarda las inscripciones en memoria.

@ProviderFor(legalOnboardingRepository)
final legalOnboardingRepositoryProvider = LegalOnboardingRepositoryProvider._();

/// Inscripcion y activacion de empresas, real o de demo segun el flavor.
///
/// Una sola instancia: el fake guarda las inscripciones en memoria.

final class LegalOnboardingRepositoryProvider
    extends
        $FunctionalProvider<
          LegalOnboardingRepository,
          LegalOnboardingRepository,
          LegalOnboardingRepository
        >
    with $Provider<LegalOnboardingRepository> {
  /// Inscripcion y activacion de empresas, real o de demo segun el flavor.
  ///
  /// Una sola instancia: el fake guarda las inscripciones en memoria.
  LegalOnboardingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'legalOnboardingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$legalOnboardingRepositoryHash();

  @$internal
  @override
  $ProviderElement<LegalOnboardingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LegalOnboardingRepository create(Ref ref) {
    return legalOnboardingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LegalOnboardingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LegalOnboardingRepository>(value),
    );
  }
}

String _$legalOnboardingRepositoryHash() =>
    r'a83dc551c52baa33503393a5caa0df865e44c088';

/// Si una empresa esta activada, real o de demo segun el flavor.
/// `bootstrap()` sobreescribe `companyActivationGateProvider` con esto.

@ProviderFor(legalCompanyActivationGate)
final legalCompanyActivationGateProvider =
    LegalCompanyActivationGateProvider._();

/// Si una empresa esta activada, real o de demo segun el flavor.
/// `bootstrap()` sobreescribe `companyActivationGateProvider` con esto.

final class LegalCompanyActivationGateProvider
    extends
        $FunctionalProvider<
          CompanyActivationGate,
          CompanyActivationGate,
          CompanyActivationGate
        >
    with $Provider<CompanyActivationGate> {
  /// Si una empresa esta activada, real o de demo segun el flavor.
  /// `bootstrap()` sobreescribe `companyActivationGateProvider` con esto.
  LegalCompanyActivationGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'legalCompanyActivationGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$legalCompanyActivationGateHash();

  @$internal
  @override
  $ProviderElement<CompanyActivationGate> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyActivationGate create(Ref ref) {
    return legalCompanyActivationGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyActivationGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyActivationGate>(value),
    );
  }
}

String _$legalCompanyActivationGateHash() =>
    r'91f18d2454340fa7c9adf424d54b1b1c93adfaba';

/// Catalogos de la inscripcion de una empresa. Anonimos y reales en todos
/// los flavors, como los del domicilio.

@ProviderFor(companyCatalogRepository)
final companyCatalogRepositoryProvider = CompanyCatalogRepositoryProvider._();

/// Catalogos de la inscripcion de una empresa. Anonimos y reales en todos
/// los flavors, como los del domicilio.

final class CompanyCatalogRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyCatalogRepository,
          CompanyCatalogRepository,
          CompanyCatalogRepository
        >
    with $Provider<CompanyCatalogRepository> {
  /// Catalogos de la inscripcion de una empresa. Anonimos y reales en todos
  /// los flavors, como los del domicilio.
  CompanyCatalogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyCatalogRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyCatalogRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyCatalogRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyCatalogRepository create(Ref ref) {
    return companyCatalogRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyCatalogRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyCatalogRepository>(value),
    );
  }
}

String _$companyCatalogRepositoryHash() =>
    r'2383bd9af35355b95670a0573fc3bb4b02b8c1d4';
