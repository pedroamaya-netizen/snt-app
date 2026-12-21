// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_taxpayer.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Contribuyente de la sesion activa, o `null` si no hay sesion.
///
/// **`core` declara, `bootstrap.dart` implementa.** La identidad sale de
/// `GET /api/auth/me`, que es de la feature de auth, y `core` no puede
/// importarla (regla 7 de CLAUDE.md). Es el mismo patron que
/// `sessionRevokerProvider`: aca vive el contrato con un default inofensivo, y
/// la raiz de composicion lo sobreescribe con el valor real.
///
/// El default `null` es exactamente "la app todavia no sabe quien es el
/// contribuyente": todo lo que depende de esto se comporta como antes de que
/// existiera. Es lo que ven los tests que no lo sobreescriben.

@ProviderFor(sessionTaxpayer)
final sessionTaxpayerProvider = SessionTaxpayerProvider._();

/// Contribuyente de la sesion activa, o `null` si no hay sesion.
///
/// **`core` declara, `bootstrap.dart` implementa.** La identidad sale de
/// `GET /api/auth/me`, que es de la feature de auth, y `core` no puede
/// importarla (regla 7 de CLAUDE.md). Es el mismo patron que
/// `sessionRevokerProvider`: aca vive el contrato con un default inofensivo, y
/// la raiz de composicion lo sobreescribe con el valor real.
///
/// El default `null` es exactamente "la app todavia no sabe quien es el
/// contribuyente": todo lo que depende de esto se comporta como antes de que
/// existiera. Es lo que ven los tests que no lo sobreescriben.

final class SessionTaxpayerProvider
    extends
        $FunctionalProvider<
          TaxpayerIdentity?,
          TaxpayerIdentity?,
          TaxpayerIdentity?
        >
    with $Provider<TaxpayerIdentity?> {
  /// Contribuyente de la sesion activa, o `null` si no hay sesion.
  ///
  /// **`core` declara, `bootstrap.dart` implementa.** La identidad sale de
  /// `GET /api/auth/me`, que es de la feature de auth, y `core` no puede
  /// importarla (regla 7 de CLAUDE.md). Es el mismo patron que
  /// `sessionRevokerProvider`: aca vive el contrato con un default inofensivo, y
  /// la raiz de composicion lo sobreescribe con el valor real.
  ///
  /// El default `null` es exactamente "la app todavia no sabe quien es el
  /// contribuyente": todo lo que depende de esto se comporta como antes de que
  /// existiera. Es lo que ven los tests que no lo sobreescriben.
  SessionTaxpayerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionTaxpayerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionTaxpayerHash();

  @$internal
  @override
  $ProviderElement<TaxpayerIdentity?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaxpayerIdentity? create(Ref ref) {
    return sessionTaxpayer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerIdentity? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerIdentity?>(value),
    );
  }
}

String _$sessionTaxpayerHash() => r'60fe5f889ad76f6ee3e53b64e44aa1f3889dd55c';

/// Usuario con el que se inicio sesion, o `null` si no se sabe.
///
/// **No siempre es el RIF:** en las cuentas viejas es el usuario del portal.
/// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.

@ProviderFor(sessionUsername)
final sessionUsernameProvider = SessionUsernameProvider._();

/// Usuario con el que se inicio sesion, o `null` si no se sabe.
///
/// **No siempre es el RIF:** en las cuentas viejas es el usuario del portal.
/// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.

final class SessionUsernameProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Usuario con el que se inicio sesion, o `null` si no se sabe.
  ///
  /// **No siempre es el RIF:** en las cuentas viejas es el usuario del portal.
  /// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.
  SessionUsernameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionUsernameProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionUsernameHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return sessionUsername(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$sessionUsernameHash() => r'48eea28aef56748aeeaffdf11f0ad5e579541457';

/// Estado de la identidad de la sesion.
///
/// Mismo patron que [sessionTaxpayer]: default inofensivo aca, valor real
/// inyectado desde `bootstrap.dart`.

@ProviderFor(sessionTaxpayerStatus)
final sessionTaxpayerStatusProvider = SessionTaxpayerStatusProvider._();

/// Estado de la identidad de la sesion.
///
/// Mismo patron que [sessionTaxpayer]: default inofensivo aca, valor real
/// inyectado desde `bootstrap.dart`.

final class SessionTaxpayerStatusProvider
    extends
        $FunctionalProvider<
          SessionTaxpayerStatus,
          SessionTaxpayerStatus,
          SessionTaxpayerStatus
        >
    with $Provider<SessionTaxpayerStatus> {
  /// Estado de la identidad de la sesion.
  ///
  /// Mismo patron que [sessionTaxpayer]: default inofensivo aca, valor real
  /// inyectado desde `bootstrap.dart`.
  SessionTaxpayerStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionTaxpayerStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionTaxpayerStatusHash();

  @$internal
  @override
  $ProviderElement<SessionTaxpayerStatus> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionTaxpayerStatus create(Ref ref) {
    return sessionTaxpayerStatus(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionTaxpayerStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionTaxpayerStatus>(value),
    );
  }
}

String _$sessionTaxpayerStatusHash() =>
    r'5d3789fa7599b1fc17c37141d947609501db0c91';

/// Vuelve a pedir la identidad cuando quedo en
/// [SessionTaxpayerStatus.failed].
///
/// `core` no conoce a quien la pide; `bootstrap.dart` inyecta la accion real.
/// El default no hace nada.

@ProviderFor(sessionTaxpayerRetry)
final sessionTaxpayerRetryProvider = SessionTaxpayerRetryProvider._();

/// Vuelve a pedir la identidad cuando quedo en
/// [SessionTaxpayerStatus.failed].
///
/// `core` no conoce a quien la pide; `bootstrap.dart` inyecta la accion real.
/// El default no hace nada.

final class SessionTaxpayerRetryProvider
    extends
        $FunctionalProvider<void Function(), void Function(), void Function()>
    with $Provider<void Function()> {
  /// Vuelve a pedir la identidad cuando quedo en
  /// [SessionTaxpayerStatus.failed].
  ///
  /// `core` no conoce a quien la pide; `bootstrap.dart` inyecta la accion real.
  /// El default no hace nada.
  SessionTaxpayerRetryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionTaxpayerRetryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionTaxpayerRetryHash();

  @$internal
  @override
  $ProviderElement<void Function()> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void Function() create(Ref ref) {
    return sessionTaxpayerRetry(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void Function()>(value),
    );
  }
}

String _$sessionTaxpayerRetryHash() =>
    r'fd0c16c1e18a75f5eb5317c5714cad59cf77d6d2';

/// Vuelve a leer las empresas de la sesion y devuelve si se pudo.
///
/// `auth/me` lee las empresas de la base en cada llamada: tras aceptar una
/// invitacion basta releerlo para que aparezca. `core` no conoce a auth;
/// `bootstrap.dart` inyecta la accion real.
/// El default no hace nada.

@ProviderFor(sessionLinksReload)
final sessionLinksReloadProvider = SessionLinksReloadProvider._();

/// Vuelve a leer las empresas de la sesion y devuelve si se pudo.
///
/// `auth/me` lee las empresas de la base en cada llamada: tras aceptar una
/// invitacion basta releerlo para que aparezca. `core` no conoce a auth;
/// `bootstrap.dart` inyecta la accion real.
/// El default no hace nada.

final class SessionLinksReloadProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(),
          Future<bool> Function(),
          Future<bool> Function()
        >
    with $Provider<Future<bool> Function()> {
  /// Vuelve a leer las empresas de la sesion y devuelve si se pudo.
  ///
  /// `auth/me` lee las empresas de la base en cada llamada: tras aceptar una
  /// invitacion basta releerlo para que aparezca. `core` no conoce a auth;
  /// `bootstrap.dart` inyecta la accion real.
  /// El default no hace nada.
  SessionLinksReloadProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionLinksReloadProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionLinksReloadHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function() create(Ref ref) {
    return sessionLinksReload(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function()>(value),
    );
  }
}

String _$sessionLinksReloadHash() =>
    r'620c8c26460170d9cc14ca0291c8332866ec3e5e';

/// Empresas y origen de la sesion activa.
///
/// Mismo patron que [sessionTaxpayer]: `core` declara un default inofensivo y
/// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.

@ProviderFor(sessionLinks)
final sessionLinksProvider = SessionLinksProvider._();

/// Empresas y origen de la sesion activa.
///
/// Mismo patron que [sessionTaxpayer]: `core` declara un default inofensivo y
/// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.

final class SessionLinksProvider
    extends $FunctionalProvider<SessionLinks, SessionLinks, SessionLinks>
    with $Provider<SessionLinks> {
  /// Empresas y origen de la sesion activa.
  ///
  /// Mismo patron que [sessionTaxpayer]: `core` declara un default inofensivo y
  /// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.
  SessionLinksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionLinksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionLinksHash();

  @$internal
  @override
  $ProviderElement<SessionLinks> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionLinks create(Ref ref) {
    return sessionLinks(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionLinks value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionLinks>(value),
    );
  }
}

String _$sessionLinksHash() => r'47595fd1f091861aa165eff8c605d5c56d178f05';
