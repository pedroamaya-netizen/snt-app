// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recovery_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente de la identificacion de "Recuperar mis datos".

@ProviderFor(accountRecoveryApi)
final accountRecoveryApiProvider = AccountRecoveryApiProvider._();

/// Cliente de la identificacion de "Recuperar mis datos".

final class AccountRecoveryApiProvider
    extends
        $FunctionalProvider<
          AccountRecoveryApi,
          AccountRecoveryApi,
          AccountRecoveryApi
        >
    with $Provider<AccountRecoveryApi> {
  /// Cliente de la identificacion de "Recuperar mis datos".
  AccountRecoveryApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountRecoveryApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountRecoveryApiHash();

  @$internal
  @override
  $ProviderElement<AccountRecoveryApi> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccountRecoveryApi create(Ref ref) {
    return accountRecoveryApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountRecoveryApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountRecoveryApi>(value),
    );
  }
}

String _$accountRecoveryApiHash() =>
    r'cc6319d1ddf972eb6a439d3b32174f98e8e82bfe';

/// Repositorio del modo empresa de "Recuperar mis datos", que solo se alcanza
/// con las cedulas de prueba de `USE_FAKE_AUTH` (la API real no da estados de
/// prueba). La reactivacion y la recuperacion de una persona van por sus
/// procesos reales (`AccountRecoveryFlow.usesProcess`).
///
/// En release es [UnavailableAccountRecoveryRepository]: la constante va
/// primero para que el AOT elimine el simulado y su persona de demo del
/// binario (SEG-MOV-006-01).

@ProviderFor(accountRecoveryRepository)
final accountRecoveryRepositoryProvider = AccountRecoveryRepositoryProvider._();

/// Repositorio del modo empresa de "Recuperar mis datos", que solo se alcanza
/// con las cedulas de prueba de `USE_FAKE_AUTH` (la API real no da estados de
/// prueba). La reactivacion y la recuperacion de una persona van por sus
/// procesos reales (`AccountRecoveryFlow.usesProcess`).
///
/// En release es [UnavailableAccountRecoveryRepository]: la constante va
/// primero para que el AOT elimine el simulado y su persona de demo del
/// binario (SEG-MOV-006-01).

final class AccountRecoveryRepositoryProvider
    extends
        $FunctionalProvider<
          AccountRecoveryRepository,
          AccountRecoveryRepository,
          AccountRecoveryRepository
        >
    with $Provider<AccountRecoveryRepository> {
  /// Repositorio del modo empresa de "Recuperar mis datos", que solo se alcanza
  /// con las cedulas de prueba de `USE_FAKE_AUTH` (la API real no da estados de
  /// prueba). La reactivacion y la recuperacion de una persona van por sus
  /// procesos reales (`AccountRecoveryFlow.usesProcess`).
  ///
  /// En release es [UnavailableAccountRecoveryRepository]: la constante va
  /// primero para que el AOT elimine el simulado y su persona de demo del
  /// binario (SEG-MOV-006-01).
  AccountRecoveryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountRecoveryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountRecoveryRepositoryHash();

  @$internal
  @override
  $ProviderElement<AccountRecoveryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccountRecoveryRepository create(Ref ref) {
    return accountRecoveryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountRecoveryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountRecoveryRepository>(value),
    );
  }
}

String _$accountRecoveryRepositoryHash() =>
    r'a25f00a8d72f3494a8191ca1c1957bb18f488c7d';

/// Cliente REST de la reactivacion (`/api/onboarding/process`).

@ProviderFor(reactivationApi)
final reactivationApiProvider = ReactivationApiProvider._();

/// Cliente REST de la reactivacion (`/api/onboarding/process`).

final class ReactivationApiProvider
    extends
        $FunctionalProvider<ReactivationApi, ReactivationApi, ReactivationApi>
    with $Provider<ReactivationApi> {
  /// Cliente REST de la reactivacion (`/api/onboarding/process`).
  ReactivationApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reactivationApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reactivationApiHash();

  @$internal
  @override
  $ProviderElement<ReactivationApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReactivationApi create(Ref ref) {
    return reactivationApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReactivationApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReactivationApi>(value),
    );
  }
}

String _$reactivationApiHash() => r'260c468ba1f5477666c2e3b8fb5c32a41c3c09eb';

/// Repositorio de "Ya tenía usuario del SENIAT", o `null` con
/// `USE_FAKE_AUTH`: ahi la reactivacion sigue el recorrido simulado de
/// "Recuperar mis datos", que se puede recorrer sin backend.

@ProviderFor(reactivationRepository)
final reactivationRepositoryProvider = ReactivationRepositoryProvider._();

/// Repositorio de "Ya tenía usuario del SENIAT", o `null` con
/// `USE_FAKE_AUTH`: ahi la reactivacion sigue el recorrido simulado de
/// "Recuperar mis datos", que se puede recorrer sin backend.

final class ReactivationRepositoryProvider
    extends
        $FunctionalProvider<
          ReactivationRepository?,
          ReactivationRepository?,
          ReactivationRepository?
        >
    with $Provider<ReactivationRepository?> {
  /// Repositorio de "Ya tenía usuario del SENIAT", o `null` con
  /// `USE_FAKE_AUTH`: ahi la reactivacion sigue el recorrido simulado de
  /// "Recuperar mis datos", que se puede recorrer sin backend.
  ReactivationRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reactivationRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reactivationRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReactivationRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReactivationRepository? create(Ref ref) {
    return reactivationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReactivationRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReactivationRepository?>(value),
    );
  }
}

String _$reactivationRepositoryHash() =>
    r'98cd36a811f7efa14bf1e61384f70519ecd61d48';

/// Entrada unica de «Activa tu cuenta» (`/api/onboarding/process/entry`,
/// B-34), o `null` con `USE_FAKE_AUTH`: ahi el router sigue la cadena de
/// aperturas simuladas.

@ProviderFor(activationEntryRepository)
final activationEntryRepositoryProvider = ActivationEntryRepositoryProvider._();

/// Entrada unica de «Activa tu cuenta» (`/api/onboarding/process/entry`,
/// B-34), o `null` con `USE_FAKE_AUTH`: ahi el router sigue la cadena de
/// aperturas simuladas.

final class ActivationEntryRepositoryProvider
    extends
        $FunctionalProvider<
          ActivationEntryRepository?,
          ActivationEntryRepository?,
          ActivationEntryRepository?
        >
    with $Provider<ActivationEntryRepository?> {
  /// Entrada unica de «Activa tu cuenta» (`/api/onboarding/process/entry`,
  /// B-34), o `null` con `USE_FAKE_AUTH`: ahi el router sigue la cadena de
  /// aperturas simuladas.
  ActivationEntryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activationEntryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activationEntryRepositoryHash();

  @$internal
  @override
  $ProviderElement<ActivationEntryRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActivationEntryRepository? create(Ref ref) {
    return activationEntryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActivationEntryRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActivationEntryRepository?>(value),
    );
  }
}

String _$activationEntryRepositoryHash() =>
    r'eba300b54cb4baa0445257400a11772a2c6a9ddb';

/// Domicilio fiscal dentro del proceso de la reactivacion
/// (`/api/onboarding/process/address`, B-36), o `null` con `USE_FAKE_AUTH`:
/// ahi el domicilio sigue despues de la clave, contra la cuenta simulada.

@ProviderFor(processAddressRepository)
final processAddressRepositoryProvider = ProcessAddressRepositoryProvider._();

/// Domicilio fiscal dentro del proceso de la reactivacion
/// (`/api/onboarding/process/address`, B-36), o `null` con `USE_FAKE_AUTH`:
/// ahi el domicilio sigue despues de la clave, contra la cuenta simulada.

final class ProcessAddressRepositoryProvider
    extends
        $FunctionalProvider<
          ProcessAddressRepository?,
          ProcessAddressRepository?,
          ProcessAddressRepository?
        >
    with $Provider<ProcessAddressRepository?> {
  /// Domicilio fiscal dentro del proceso de la reactivacion
  /// (`/api/onboarding/process/address`, B-36), o `null` con `USE_FAKE_AUTH`:
  /// ahi el domicilio sigue despues de la clave, contra la cuenta simulada.
  ProcessAddressRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'processAddressRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$processAddressRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProcessAddressRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProcessAddressRepository? create(Ref ref) {
    return processAddressRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProcessAddressRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProcessAddressRepository?>(value),
    );
  }
}

String _$processAddressRepositoryHash() =>
    r'8f61c52ba4d4f037495ce634ba7f31c5263f668f';

/// Apertura y cierre con sesion del onboarding pendiente
/// (`/api/onboarding/process/pending`), o `null` con `USE_FAKE_AUTH`: ahi
/// no hay un JWT que el backend acepte.

@ProviderFor(pendingOnboardingRepository)
final pendingOnboardingRepositoryProvider =
    PendingOnboardingRepositoryProvider._();

/// Apertura y cierre con sesion del onboarding pendiente
/// (`/api/onboarding/process/pending`), o `null` con `USE_FAKE_AUTH`: ahi
/// no hay un JWT que el backend acepte.

final class PendingOnboardingRepositoryProvider
    extends
        $FunctionalProvider<
          PendingOnboardingRepository?,
          PendingOnboardingRepository?,
          PendingOnboardingRepository?
        >
    with $Provider<PendingOnboardingRepository?> {
  /// Apertura y cierre con sesion del onboarding pendiente
  /// (`/api/onboarding/process/pending`), o `null` con `USE_FAKE_AUTH`: ahi
  /// no hay un JWT que el backend acepte.
  PendingOnboardingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingOnboardingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingOnboardingRepositoryHash();

  @$internal
  @override
  $ProviderElement<PendingOnboardingRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PendingOnboardingRepository? create(Ref ref) {
    return pendingOnboardingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PendingOnboardingRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PendingOnboardingRepository?>(value),
    );
  }
}

String _$pendingOnboardingRepositoryHash() =>
    r'3f059f3a96adb77237d93e04c0a9535c37ddb634';

/// Cliente REST de "Recuperar mis datos" (`/api/recovery`).

@ProviderFor(identityRecoveryApi)
final identityRecoveryApiProvider = IdentityRecoveryApiProvider._();

/// Cliente REST de "Recuperar mis datos" (`/api/recovery`).

final class IdentityRecoveryApiProvider
    extends
        $FunctionalProvider<
          IdentityRecoveryApi,
          IdentityRecoveryApi,
          IdentityRecoveryApi
        >
    with $Provider<IdentityRecoveryApi> {
  /// Cliente REST de "Recuperar mis datos" (`/api/recovery`).
  IdentityRecoveryApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'identityRecoveryApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$identityRecoveryApiHash();

  @$internal
  @override
  $ProviderElement<IdentityRecoveryApi> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IdentityRecoveryApi create(Ref ref) {
    return identityRecoveryApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IdentityRecoveryApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IdentityRecoveryApi>(value),
    );
  }
}

String _$identityRecoveryApiHash() =>
    r'ddddc5e27ce019fc3a58f2b281d29b8a56ede2c1';

/// Repositorio real de "Recuperar mis datos", o `null` con `USE_FAKE_AUTH`:
/// ahi sigue el recorrido simulado de [accountRecoveryRepository]. Es el
/// mismo repositorio de la reactivacion sobre otras rutas.

@ProviderFor(identityRecoveryRepository)
final identityRecoveryRepositoryProvider =
    IdentityRecoveryRepositoryProvider._();

/// Repositorio real de "Recuperar mis datos", o `null` con `USE_FAKE_AUTH`:
/// ahi sigue el recorrido simulado de [accountRecoveryRepository]. Es el
/// mismo repositorio de la reactivacion sobre otras rutas.

final class IdentityRecoveryRepositoryProvider
    extends
        $FunctionalProvider<
          ReactivationRepository?,
          ReactivationRepository?,
          ReactivationRepository?
        >
    with $Provider<ReactivationRepository?> {
  /// Repositorio real de "Recuperar mis datos", o `null` con `USE_FAKE_AUTH`:
  /// ahi sigue el recorrido simulado de [accountRecoveryRepository]. Es el
  /// mismo repositorio de la reactivacion sobre otras rutas.
  IdentityRecoveryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'identityRecoveryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$identityRecoveryRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReactivationRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReactivationRepository? create(Ref ref) {
    return identityRecoveryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReactivationRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReactivationRepository?>(value),
    );
  }
}

String _$identityRecoveryRepositoryHash() =>
    r'3c4cabcf47921fb0680063b277f09e0c130454db';

/// Cliente REST de "Olvidé mi contraseña", sobre el cliente HTTP principal.

@ProviderFor(passwordRecoveryApi)
final passwordRecoveryApiProvider = PasswordRecoveryApiProvider._();

/// Cliente REST de "Olvidé mi contraseña", sobre el cliente HTTP principal.

final class PasswordRecoveryApiProvider
    extends
        $FunctionalProvider<
          PasswordRecoveryApi,
          PasswordRecoveryApi,
          PasswordRecoveryApi
        >
    with $Provider<PasswordRecoveryApi> {
  /// Cliente REST de "Olvidé mi contraseña", sobre el cliente HTTP principal.
  PasswordRecoveryApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'passwordRecoveryApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordRecoveryApiHash();

  @$internal
  @override
  $ProviderElement<PasswordRecoveryApi> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PasswordRecoveryApi create(Ref ref) {
    return passwordRecoveryApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PasswordRecoveryApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PasswordRecoveryApi>(value),
    );
  }
}

String _$passwordRecoveryApiHash() =>
    r'e170d5b630e3d9a7176117702f0e4e39fe039509';

/// Repositorio de "Olvidé mi contraseña": el de demo con `USE_FAKE_AUTH`, el
/// real si no.

@ProviderFor(passwordRecoveryRepository)
final passwordRecoveryRepositoryProvider =
    PasswordRecoveryRepositoryProvider._();

/// Repositorio de "Olvidé mi contraseña": el de demo con `USE_FAKE_AUTH`, el
/// real si no.

final class PasswordRecoveryRepositoryProvider
    extends
        $FunctionalProvider<
          PasswordRecoveryRepository,
          PasswordRecoveryRepository,
          PasswordRecoveryRepository
        >
    with $Provider<PasswordRecoveryRepository> {
  /// Repositorio de "Olvidé mi contraseña": el de demo con `USE_FAKE_AUTH`, el
  /// real si no.
  PasswordRecoveryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'passwordRecoveryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordRecoveryRepositoryHash();

  @$internal
  @override
  $ProviderElement<PasswordRecoveryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PasswordRecoveryRepository create(Ref ref) {
    return passwordRecoveryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PasswordRecoveryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PasswordRecoveryRepository>(value),
    );
  }
}

String _$passwordRecoveryRepositoryHash() =>
    r'5e47c1a733afdd10eba18e017e3aff551f88f636';
