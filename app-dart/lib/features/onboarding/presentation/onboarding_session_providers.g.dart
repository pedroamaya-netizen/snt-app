// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_session_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente de `/api/onboarding/**`.

@ProviderFor(onboardingSessionApi)
final onboardingSessionApiProvider = OnboardingSessionApiProvider._();

/// Cliente de `/api/onboarding/**`.

final class OnboardingSessionApiProvider
    extends
        $FunctionalProvider<
          OnboardingSessionApi,
          OnboardingSessionApi,
          OnboardingSessionApi
        >
    with $Provider<OnboardingSessionApi> {
  /// Cliente de `/api/onboarding/**`.
  OnboardingSessionApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingSessionApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingSessionApiHash();

  @$internal
  @override
  $ProviderElement<OnboardingSessionApi> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OnboardingSessionApi create(Ref ref) {
    return onboardingSessionApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingSessionApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingSessionApi>(value),
    );
  }
}

String _$onboardingSessionApiHash() =>
    r'14379aece8fc65f537123843305a5b50b7459ba7';

/// Sesion de onboarding, real o de demo segun el flavor.
///
/// Una sola instancia: el fake guarda las sesiones en memoria.

@ProviderFor(onboardingSessionRepository)
final onboardingSessionRepositoryProvider =
    OnboardingSessionRepositoryProvider._();

/// Sesion de onboarding, real o de demo segun el flavor.
///
/// Una sola instancia: el fake guarda las sesiones en memoria.

final class OnboardingSessionRepositoryProvider
    extends
        $FunctionalProvider<
          OnboardingSessionRepository,
          OnboardingSessionRepository,
          OnboardingSessionRepository
        >
    with $Provider<OnboardingSessionRepository> {
  /// Sesion de onboarding, real o de demo segun el flavor.
  ///
  /// Una sola instancia: el fake guarda las sesiones en memoria.
  OnboardingSessionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingSessionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingSessionRepositoryHash();

  @$internal
  @override
  $ProviderElement<OnboardingSessionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OnboardingSessionRepository create(Ref ref) {
    return onboardingSessionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingSessionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingSessionRepository>(value),
    );
  }
}

String _$onboardingSessionRepositoryHash() =>
    r'0badb7f2204c5b8e6cb07493ba6fab5a9f30e216';

/// Cliente de `/api/onboarding/process/new-person` y la certificacion.

@ProviderFor(newPersonApi)
final newPersonApiProvider = NewPersonApiProvider._();

/// Cliente de `/api/onboarding/process/new-person` y la certificacion.

final class NewPersonApiProvider
    extends $FunctionalProvider<NewPersonApi, NewPersonApi, NewPersonApi>
    with $Provider<NewPersonApi> {
  /// Cliente de `/api/onboarding/process/new-person` y la certificacion.
  NewPersonApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'newPersonApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$newPersonApiHash();

  @$internal
  @override
  $ProviderElement<NewPersonApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NewPersonApi create(Ref ref) {
    return newPersonApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NewPersonApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NewPersonApi>(value),
    );
  }
}

String _$newPersonApiHash() => r'814522807cb5289076504e35048459e7af178a14';

/// "Soy nuevo", real o de demo segun el flavor.

@ProviderFor(newPersonRepository)
final newPersonRepositoryProvider = NewPersonRepositoryProvider._();

/// "Soy nuevo", real o de demo segun el flavor.

final class NewPersonRepositoryProvider
    extends
        $FunctionalProvider<
          NewPersonRepository,
          NewPersonRepository,
          NewPersonRepository
        >
    with $Provider<NewPersonRepository> {
  /// "Soy nuevo", real o de demo segun el flavor.
  NewPersonRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'newPersonRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$newPersonRepositoryHash();

  @$internal
  @override
  $ProviderElement<NewPersonRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NewPersonRepository create(Ref ref) {
    return newPersonRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NewPersonRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NewPersonRepository>(value),
    );
  }
}

String _$newPersonRepositoryHash() =>
    r'66f662a4f62be7be2383e42e930ac5faa1cfb1ea';
