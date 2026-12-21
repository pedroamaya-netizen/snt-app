// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_onboarding_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Estado del flujo de activacion de persona juridica.
///
/// Vive aparte de `Onboarding` a proposito: aunque los dos son "activar una
/// cuenta", el de persona natural gestiona *una persona* y este gestiona *una
/// empresa y quien opera en su nombre*. Meterlos en el mismo agregado obligaria
/// a que la mitad de los campos estuvieran siempre en `null`.
///
/// Como el otro, es un `Notifier` sincronico: su `build` no hace I/O. Las
/// consultas ([checkPersonRegistration], [resolveAccessStanding]) se invocan
/// a mano, asi que el reintento automatico de Riverpod 3 no aplica.

@ProviderFor(CompanyOnboarding)
final companyOnboardingProvider = CompanyOnboardingProvider._();

/// Estado del flujo de activacion de persona juridica.
///
/// Vive aparte de `Onboarding` a proposito: aunque los dos son "activar una
/// cuenta", el de persona natural gestiona *una persona* y este gestiona *una
/// empresa y quien opera en su nombre*. Meterlos en el mismo agregado obligaria
/// a que la mitad de los campos estuvieran siempre en `null`.
///
/// Como el otro, es un `Notifier` sincronico: su `build` no hace I/O. Las
/// consultas ([checkPersonRegistration], [resolveAccessStanding]) se invocan
/// a mano, asi que el reintento automatico de Riverpod 3 no aplica.
final class CompanyOnboardingProvider
    extends $NotifierProvider<CompanyOnboarding, CompanyOnboardingData> {
  /// Estado del flujo de activacion de persona juridica.
  ///
  /// Vive aparte de `Onboarding` a proposito: aunque los dos son "activar una
  /// cuenta", el de persona natural gestiona *una persona* y este gestiona *una
  /// empresa y quien opera en su nombre*. Meterlos en el mismo agregado obligaria
  /// a que la mitad de los campos estuvieran siempre en `null`.
  ///
  /// Como el otro, es un `Notifier` sincronico: su `build` no hace I/O. Las
  /// consultas ([checkPersonRegistration], [resolveAccessStanding]) se invocan
  /// a mano, asi que el reintento automatico de Riverpod 3 no aplica.
  CompanyOnboardingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyOnboardingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyOnboardingHash();

  @$internal
  @override
  CompanyOnboarding create() => CompanyOnboarding();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyOnboardingData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyOnboardingData>(value),
    );
  }
}

String _$companyOnboardingHash() => r'3e5c917886d1a591dbed3a58e8ea6384e044316f';

/// Estado del flujo de activacion de persona juridica.
///
/// Vive aparte de `Onboarding` a proposito: aunque los dos son "activar una
/// cuenta", el de persona natural gestiona *una persona* y este gestiona *una
/// empresa y quien opera en su nombre*. Meterlos en el mismo agregado obligaria
/// a que la mitad de los campos estuvieran siempre en `null`.
///
/// Como el otro, es un `Notifier` sincronico: su `build` no hace I/O. Las
/// consultas ([checkPersonRegistration], [resolveAccessStanding]) se invocan
/// a mano, asi que el reintento automatico de Riverpod 3 no aplica.

abstract class _$CompanyOnboarding extends $Notifier<CompanyOnboardingData> {
  CompanyOnboardingData build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<CompanyOnboardingData, CompanyOnboardingData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CompanyOnboardingData, CompanyOnboardingData>,
              CompanyOnboardingData,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
