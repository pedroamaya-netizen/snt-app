// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Estado del flujo de activacion de la cuenta digital.
///
/// Es un `Notifier` sincronico y **no** un `AsyncNotifier`: su `build` no hace
/// I/O. Eso lo deja fuera del problema del reintento automatico de Riverpod 3
/// que documenta CLAUDE.md.
///
/// Sirve a "Soy nuevo" y a los contactos que pide la activacion de una
/// empresa. Quien ya tenia cuenta hace su onboarding por la reactivacion
/// (`AccountRecoveryFlow`, decision del 2026-11-11); de el aca solo queda
/// [startAsCompanyOperator], que guarda a que empresa volver al terminar.
///
/// Sostiene los datos mientras el usuario recorre las pantallas. Al terminar o
/// al salir del flujo, [reset] lo devuelve a cero: sin eso, volver a entrar
/// mostraria el correo y las fotos de la vez anterior.

@ProviderFor(Onboarding)
final onboardingProvider = OnboardingProvider._();

/// Estado del flujo de activacion de la cuenta digital.
///
/// Es un `Notifier` sincronico y **no** un `AsyncNotifier`: su `build` no hace
/// I/O. Eso lo deja fuera del problema del reintento automatico de Riverpod 3
/// que documenta CLAUDE.md.
///
/// Sirve a "Soy nuevo" y a los contactos que pide la activacion de una
/// empresa. Quien ya tenia cuenta hace su onboarding por la reactivacion
/// (`AccountRecoveryFlow`, decision del 2026-11-11); de el aca solo queda
/// [startAsCompanyOperator], que guarda a que empresa volver al terminar.
///
/// Sostiene los datos mientras el usuario recorre las pantallas. Al terminar o
/// al salir del flujo, [reset] lo devuelve a cero: sin eso, volver a entrar
/// mostraria el correo y las fotos de la vez anterior.
final class OnboardingProvider
    extends $NotifierProvider<Onboarding, OnboardingData> {
  /// Estado del flujo de activacion de la cuenta digital.
  ///
  /// Es un `Notifier` sincronico y **no** un `AsyncNotifier`: su `build` no hace
  /// I/O. Eso lo deja fuera del problema del reintento automatico de Riverpod 3
  /// que documenta CLAUDE.md.
  ///
  /// Sirve a "Soy nuevo" y a los contactos que pide la activacion de una
  /// empresa. Quien ya tenia cuenta hace su onboarding por la reactivacion
  /// (`AccountRecoveryFlow`, decision del 2026-11-11); de el aca solo queda
  /// [startAsCompanyOperator], que guarda a que empresa volver al terminar.
  ///
  /// Sostiene los datos mientras el usuario recorre las pantallas. Al terminar o
  /// al salir del flujo, [reset] lo devuelve a cero: sin eso, volver a entrar
  /// mostraria el correo y las fotos de la vez anterior.
  OnboardingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingHash();

  @$internal
  @override
  Onboarding create() => Onboarding();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingData>(value),
    );
  }
}

String _$onboardingHash() => r'7cc1287c0f2582ba95f25b87dfcd9b26bc62aabf';

/// Estado del flujo de activacion de la cuenta digital.
///
/// Es un `Notifier` sincronico y **no** un `AsyncNotifier`: su `build` no hace
/// I/O. Eso lo deja fuera del problema del reintento automatico de Riverpod 3
/// que documenta CLAUDE.md.
///
/// Sirve a "Soy nuevo" y a los contactos que pide la activacion de una
/// empresa. Quien ya tenia cuenta hace su onboarding por la reactivacion
/// (`AccountRecoveryFlow`, decision del 2026-11-11); de el aca solo queda
/// [startAsCompanyOperator], que guarda a que empresa volver al terminar.
///
/// Sostiene los datos mientras el usuario recorre las pantallas. Al terminar o
/// al salir del flujo, [reset] lo devuelve a cero: sin eso, volver a entrar
/// mostraria el correo y las fotos de la vez anterior.

abstract class _$Onboarding extends $Notifier<OnboardingData> {
  OnboardingData build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<OnboardingData, OnboardingData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OnboardingData, OnboardingData>,
              OnboardingData,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
