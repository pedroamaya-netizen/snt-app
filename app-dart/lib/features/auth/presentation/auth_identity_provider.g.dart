// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_identity_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Estado de la identidad de la sesion, derivado de la sesion y de auth.
///
/// `bootstrap()` sobreescribe `sessionTaxpayerStatusProvider` con este.
///
/// **No se lee el `.value` de `authProvider` para decidir.** Riverpod 3
/// conserva el valor anterior mientras un `AsyncValue` carga o falla: tras una
/// expulsion por 401 seguia diciendo `AuthAuthenticated` con el usuario
/// anterior, y durante un login nuevo seguia diciendo `unauthenticated`. Lo
/// que manda es el estado de la sesion, y despues si auth esta cargando o
/// fallo.
///
/// El [SessionController] es un `ChangeNotifier`: observarlo con `ref.watch`
/// no reconstruye nada cuando notifica, asi que se suscribe con `addListener`
/// e invalida el provider, igual que `ActiveProfileNotifier`.

@ProviderFor(authTaxpayerStatus)
final authTaxpayerStatusProvider = AuthTaxpayerStatusProvider._();

/// Estado de la identidad de la sesion, derivado de la sesion y de auth.
///
/// `bootstrap()` sobreescribe `sessionTaxpayerStatusProvider` con este.
///
/// **No se lee el `.value` de `authProvider` para decidir.** Riverpod 3
/// conserva el valor anterior mientras un `AsyncValue` carga o falla: tras una
/// expulsion por 401 seguia diciendo `AuthAuthenticated` con el usuario
/// anterior, y durante un login nuevo seguia diciendo `unauthenticated`. Lo
/// que manda es el estado de la sesion, y despues si auth esta cargando o
/// fallo.
///
/// El [SessionController] es un `ChangeNotifier`: observarlo con `ref.watch`
/// no reconstruye nada cuando notifica, asi que se suscribe con `addListener`
/// e invalida el provider, igual que `ActiveProfileNotifier`.

final class AuthTaxpayerStatusProvider
    extends
        $FunctionalProvider<
          SessionTaxpayerStatus,
          SessionTaxpayerStatus,
          SessionTaxpayerStatus
        >
    with $Provider<SessionTaxpayerStatus> {
  /// Estado de la identidad de la sesion, derivado de la sesion y de auth.
  ///
  /// `bootstrap()` sobreescribe `sessionTaxpayerStatusProvider` con este.
  ///
  /// **No se lee el `.value` de `authProvider` para decidir.** Riverpod 3
  /// conserva el valor anterior mientras un `AsyncValue` carga o falla: tras una
  /// expulsion por 401 seguia diciendo `AuthAuthenticated` con el usuario
  /// anterior, y durante un login nuevo seguia diciendo `unauthenticated`. Lo
  /// que manda es el estado de la sesion, y despues si auth esta cargando o
  /// fallo.
  ///
  /// El [SessionController] es un `ChangeNotifier`: observarlo con `ref.watch`
  /// no reconstruye nada cuando notifica, asi que se suscribe con `addListener`
  /// e invalida el provider, igual que `ActiveProfileNotifier`.
  AuthTaxpayerStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authTaxpayerStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authTaxpayerStatusHash();

  @$internal
  @override
  $ProviderElement<SessionTaxpayerStatus> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionTaxpayerStatus create(Ref ref) {
    return authTaxpayerStatus(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionTaxpayerStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionTaxpayerStatus>(value),
    );
  }
}

String _$authTaxpayerStatusHash() =>
    r'55a7018f50859a60f4649c580bd38afc8b2b6bd3';

/// Contribuyente de la sesion, o `null` si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionTaxpayerProvider` con este. Solo expone
/// la identidad cuando el estado es `ready`: en cualquier otro momento el
/// `.value` de `authProvider` puede ser el de la cuenta anterior.

@ProviderFor(authTaxpayerIdentity)
final authTaxpayerIdentityProvider = AuthTaxpayerIdentityProvider._();

/// Contribuyente de la sesion, o `null` si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionTaxpayerProvider` con este. Solo expone
/// la identidad cuando el estado es `ready`: en cualquier otro momento el
/// `.value` de `authProvider` puede ser el de la cuenta anterior.

final class AuthTaxpayerIdentityProvider
    extends
        $FunctionalProvider<
          TaxpayerIdentity?,
          TaxpayerIdentity?,
          TaxpayerIdentity?
        >
    with $Provider<TaxpayerIdentity?> {
  /// Contribuyente de la sesion, o `null` si el estado no es
  /// [SessionTaxpayerStatus.ready].
  ///
  /// `bootstrap()` sobreescribe `sessionTaxpayerProvider` con este. Solo expone
  /// la identidad cuando el estado es `ready`: en cualquier otro momento el
  /// `.value` de `authProvider` puede ser el de la cuenta anterior.
  AuthTaxpayerIdentityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authTaxpayerIdentityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authTaxpayerIdentityHash();

  @$internal
  @override
  $ProviderElement<TaxpayerIdentity?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaxpayerIdentity? create(Ref ref) {
    return authTaxpayerIdentity(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerIdentity? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerIdentity?>(value),
    );
  }
}

String _$authTaxpayerIdentityHash() =>
    r'74f627816840f38f437cec8080ad92d88ebcc5b6';

/// Usuario de la sesion, o `null` si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionUsernameProvider` con este.

@ProviderFor(authSessionUsername)
final authSessionUsernameProvider = AuthSessionUsernameProvider._();

/// Usuario de la sesion, o `null` si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionUsernameProvider` con este.

final class AuthSessionUsernameProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Usuario de la sesion, o `null` si el estado no es
  /// [SessionTaxpayerStatus.ready].
  ///
  /// `bootstrap()` sobreescribe `sessionUsernameProvider` con este.
  AuthSessionUsernameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authSessionUsernameProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authSessionUsernameHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return authSessionUsername(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$authSessionUsernameHash() =>
    r'19d3e2d269b84745e436348118bb98d9faaf3c73';

/// Vuelve a pedir `GET /api/auth/me`.
///
/// `bootstrap()` sobreescribe `sessionTaxpayerRetryProvider` con este.

@ProviderFor(authTaxpayerRetry)
final authTaxpayerRetryProvider = AuthTaxpayerRetryProvider._();

/// Vuelve a pedir `GET /api/auth/me`.
///
/// `bootstrap()` sobreescribe `sessionTaxpayerRetryProvider` con este.

final class AuthTaxpayerRetryProvider
    extends
        $FunctionalProvider<void Function(), void Function(), void Function()>
    with $Provider<void Function()> {
  /// Vuelve a pedir `GET /api/auth/me`.
  ///
  /// `bootstrap()` sobreescribe `sessionTaxpayerRetryProvider` con este.
  AuthTaxpayerRetryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authTaxpayerRetryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authTaxpayerRetryHash();

  @$internal
  @override
  $ProviderElement<void Function()> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void Function() create(Ref ref) {
    return authTaxpayerRetry(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void Function()>(value),
    );
  }
}

String _$authTaxpayerRetryHash() => r'fb45a0edc6e0df8897b21a140309a7e212f202f7';

/// Empresas y origen de la sesion, o [SessionLinks.none] si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionLinksProvider` con este. Mismo criterio
/// que [authTaxpayerIdentity]: fuera de `ready`, el `.value` de auth puede ser
/// el de la cuenta anterior.

@ProviderFor(authSessionLinks)
final authSessionLinksProvider = AuthSessionLinksProvider._();

/// Empresas y origen de la sesion, o [SessionLinks.none] si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionLinksProvider` con este. Mismo criterio
/// que [authTaxpayerIdentity]: fuera de `ready`, el `.value` de auth puede ser
/// el de la cuenta anterior.

final class AuthSessionLinksProvider
    extends $FunctionalProvider<SessionLinks, SessionLinks, SessionLinks>
    with $Provider<SessionLinks> {
  /// Empresas y origen de la sesion, o [SessionLinks.none] si el estado no es
  /// [SessionTaxpayerStatus.ready].
  ///
  /// `bootstrap()` sobreescribe `sessionLinksProvider` con este. Mismo criterio
  /// que [authTaxpayerIdentity]: fuera de `ready`, el `.value` de auth puede ser
  /// el de la cuenta anterior.
  AuthSessionLinksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authSessionLinksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authSessionLinksHash();

  @$internal
  @override
  $ProviderElement<SessionLinks> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionLinks create(Ref ref) {
    return authSessionLinks(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionLinks value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionLinks>(value),
    );
  }
}

String _$authSessionLinksHash() => r'77b2fb11e1ac55bbf900fd6e5260af1d1f7b047c';

/// Relee `auth/me` para traer las empresas nuevas: con el token opaco lo lee
/// de la base en cada llamada, sin renovar nada.
///
/// `bootstrap()` sobreescribe `sessionLinksReloadProvider` con este. Con
/// `USE_FAKE_AUTH` no hay servidor que releer.

@ProviderFor(authSessionLinksReload)
final authSessionLinksReloadProvider = AuthSessionLinksReloadProvider._();

/// Relee `auth/me` para traer las empresas nuevas: con el token opaco lo lee
/// de la base en cada llamada, sin renovar nada.
///
/// `bootstrap()` sobreescribe `sessionLinksReloadProvider` con este. Con
/// `USE_FAKE_AUTH` no hay servidor que releer.

final class AuthSessionLinksReloadProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(),
          Future<bool> Function(),
          Future<bool> Function()
        >
    with $Provider<Future<bool> Function()> {
  /// Relee `auth/me` para traer las empresas nuevas: con el token opaco lo lee
  /// de la base en cada llamada, sin renovar nada.
  ///
  /// `bootstrap()` sobreescribe `sessionLinksReloadProvider` con este. Con
  /// `USE_FAKE_AUTH` no hay servidor que releer.
  AuthSessionLinksReloadProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authSessionLinksReloadProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authSessionLinksReloadHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function() create(Ref ref) {
    return authSessionLinksReload(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function()>(value),
    );
  }
}

String _$authSessionLinksReloadHash() =>
    r'51f1379b9edcc7b51eed6def5861fd97f3dec0c4';
