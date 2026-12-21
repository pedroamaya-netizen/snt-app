// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Almacenamiento seguro compartido por toda la app.

@ProviderFor(secureStorage)
final secureStorageProvider = SecureStorageProvider._();

/// Almacenamiento seguro compartido por toda la app.

final class SecureStorageProvider
    extends $FunctionalProvider<SecureStorage, SecureStorage, SecureStorage>
    with $Provider<SecureStorage> {
  /// Almacenamiento seguro compartido por toda la app.
  SecureStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secureStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secureStorageHash();

  @$internal
  @override
  $ProviderElement<SecureStorage> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SecureStorage create(Ref ref) {
    return secureStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SecureStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SecureStorage>(value),
    );
  }
}

String _$secureStorageHash() => r'f20ba604a7d9104621c6021ba2f8b6a2894fe15f';

/// Marcas del telefono que se borran al desinstalar. Ver [DeviceFlags].

@ProviderFor(deviceFlags)
final deviceFlagsProvider = DeviceFlagsProvider._();

/// Marcas del telefono que se borran al desinstalar. Ver [DeviceFlags].

final class DeviceFlagsProvider
    extends $FunctionalProvider<DeviceFlags, DeviceFlags, DeviceFlags>
    with $Provider<DeviceFlags> {
  /// Marcas del telefono que se borran al desinstalar. Ver [DeviceFlags].
  DeviceFlagsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceFlagsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceFlagsHash();

  @$internal
  @override
  $ProviderElement<DeviceFlags> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceFlags create(Ref ref) {
    return deviceFlags(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceFlags value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceFlags>(value),
    );
  }
}

String _$deviceFlagsHash() => r'64e0beda113f0df681e0a942b4c8a965270a9a86';

/// Persistencia de los tokens de sesion.

@ProviderFor(tokenStore)
final tokenStoreProvider = TokenStoreProvider._();

/// Persistencia de los tokens de sesion.

final class TokenStoreProvider
    extends $FunctionalProvider<TokenStore, TokenStore, TokenStore>
    with $Provider<TokenStore> {
  /// Persistencia de los tokens de sesion.
  TokenStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tokenStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tokenStoreHash();

  @$internal
  @override
  $ProviderElement<TokenStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TokenStore create(Ref ref) {
    return tokenStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TokenStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TokenStore>(value),
    );
  }
}

String _$tokenStoreHash() => r'aefaba7e454f6850fc79af9fc10a1fc866c7cc66';

/// Snapshot del origen de un switch. Ver [SessionOriginStore].

@ProviderFor(sessionOriginStore)
final sessionOriginStoreProvider = SessionOriginStoreProvider._();

/// Snapshot del origen de un switch. Ver [SessionOriginStore].

final class SessionOriginStoreProvider
    extends
        $FunctionalProvider<
          SessionOriginStore,
          SessionOriginStore,
          SessionOriginStore
        >
    with $Provider<SessionOriginStore> {
  /// Snapshot del origen de un switch. Ver [SessionOriginStore].
  SessionOriginStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionOriginStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionOriginStoreHash();

  @$internal
  @override
  $ProviderElement<SessionOriginStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionOriginStore create(Ref ref) {
    return sessionOriginStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionOriginStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionOriginStore>(value),
    );
  }
}

String _$sessionOriginStoreHash() =>
    r'27315b705969aa3ebb2c6cd67049761518c9094f';

/// Cierre de la sesion en el servidor (`POST /api/auth/logout`).
///
/// Aca no cierra nada: devuelve `false`, "no se sabe si quedo cerrada", que
/// deja intacta la huella. La implementacion real vive en la feature de auth
/// y `bootstrap()` sobreescribe este provider.

@ProviderFor(sessionRevoker)
final sessionRevokerProvider = SessionRevokerProvider._();

/// Cierre de la sesion en el servidor (`POST /api/auth/logout`).
///
/// Aca no cierra nada: devuelve `false`, "no se sabe si quedo cerrada", que
/// deja intacta la huella. La implementacion real vive en la feature de auth
/// y `bootstrap()` sobreescribe este provider.

final class SessionRevokerProvider
    extends $FunctionalProvider<SessionRevoker, SessionRevoker, SessionRevoker>
    with $Provider<SessionRevoker> {
  /// Cierre de la sesion en el servidor (`POST /api/auth/logout`).
  ///
  /// Aca no cierra nada: devuelve `false`, "no se sabe si quedo cerrada", que
  /// deja intacta la huella. La implementacion real vive en la feature de auth
  /// y `bootstrap()` sobreescribe este provider.
  SessionRevokerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionRevokerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionRevokerHash();

  @$internal
  @override
  $ProviderElement<SessionRevoker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionRevoker create(Ref ref) {
    return sessionRevoker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionRevoker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionRevoker>(value),
    );
  }
}

String _$sessionRevokerHash() => r'94582bee5a0a77539a8d477d5b4aa78bb8ea35a3';

/// Estado de sesion de la app. Lo escucha el router y lo dispara el
/// `AuthInterceptor` cuando una request recibe 401.

@ProviderFor(sessionController)
final sessionControllerProvider = SessionControllerProvider._();

/// Estado de sesion de la app. Lo escucha el router y lo dispara el
/// `AuthInterceptor` cuando una request recibe 401.

final class SessionControllerProvider
    extends
        $FunctionalProvider<
          SessionController,
          SessionController,
          SessionController
        >
    with $Provider<SessionController> {
  /// Estado de sesion de la app. Lo escucha el router y lo dispara el
  /// `AuthInterceptor` cuando una request recibe 401.
  SessionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionControllerHash();

  @$internal
  @override
  $ProviderElement<SessionController> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionController create(Ref ref) {
    return sessionController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionController>(value),
    );
  }
}

String _$sessionControllerHash() => r'013d743e965e20237bd6831ae5d349473b78b76a';

/// Cuanto le queda a la sesion, segun las cabeceras `X-Session-*` que el
/// `AuthInterceptor` le pasa. Ver [SessionExpiry].
///
/// Se vacia cuando la sesion se cierra o cambia de identidad: los
/// vencimientos son de una sesion, y la siguiente trae los suyos con su
/// primera respuesta.

@ProviderFor(sessionExpiry)
final sessionExpiryProvider = SessionExpiryProvider._();

/// Cuanto le queda a la sesion, segun las cabeceras `X-Session-*` que el
/// `AuthInterceptor` le pasa. Ver [SessionExpiry].
///
/// Se vacia cuando la sesion se cierra o cambia de identidad: los
/// vencimientos son de una sesion, y la siguiente trae los suyos con su
/// primera respuesta.

final class SessionExpiryProvider
    extends $FunctionalProvider<SessionExpiry, SessionExpiry, SessionExpiry>
    with $Provider<SessionExpiry> {
  /// Cuanto le queda a la sesion, segun las cabeceras `X-Session-*` que el
  /// `AuthInterceptor` le pasa. Ver [SessionExpiry].
  ///
  /// Se vacia cuando la sesion se cierra o cambia de identidad: los
  /// vencimientos son de una sesion, y la siguiente trae los suyos con su
  /// primera respuesta.
  SessionExpiryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionExpiryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionExpiryHash();

  @$internal
  @override
  $ProviderElement<SessionExpiry> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionExpiry create(Ref ref) {
    return sessionExpiry(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionExpiry value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionExpiry>(value),
    );
  }
}

String _$sessionExpiryHash() => r'654ffb5d8422f7d3e64fea25d9bd62eb5a7c945e';

/// «Seguir conectado»: `GET /api/auth/session/status` con el cliente de la
/// sesion. Lo responde el propio api-gateway, renueva la inactividad y no
/// rota el token; su respuesta trae las cabeceras con el tiempo nuevo. Un 401
/// cierra la sesion como cualquier otro.

@ProviderFor(sessionKeepAlive)
final sessionKeepAliveProvider = SessionKeepAliveProvider._();

/// «Seguir conectado»: `GET /api/auth/session/status` con el cliente de la
/// sesion. Lo responde el propio api-gateway, renueva la inactividad y no
/// rota el token; su respuesta trae las cabeceras con el tiempo nuevo. Un 401
/// cierra la sesion como cualquier otro.

final class SessionKeepAliveProvider
    extends
        $FunctionalProvider<
          SessionKeepAlive,
          SessionKeepAlive,
          SessionKeepAlive
        >
    with $Provider<SessionKeepAlive> {
  /// «Seguir conectado»: `GET /api/auth/session/status` con el cliente de la
  /// sesion. Lo responde el propio api-gateway, renueva la inactividad y no
  /// rota el token; su respuesta trae las cabeceras con el tiempo nuevo. Un 401
  /// cierra la sesion como cualquier otro.
  SessionKeepAliveProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionKeepAliveProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionKeepAliveHash();

  @$internal
  @override
  $ProviderElement<SessionKeepAlive> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionKeepAlive create(Ref ref) {
    return sessionKeepAlive(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionKeepAlive value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionKeepAlive>(value),
    );
  }
}

String _$sessionKeepAliveHash() => r'523864ee6f086e81b3cea682fcb42fedf83c8e00';

/// Firmador HMAC de `external-bridge-service`.
///
/// Sus credenciales salen de `AppConfig`, que las recibe del JSON del flavor.

@ProviderFor(hmacSigner)
final hmacSignerProvider = HmacSignerProvider._();

/// Firmador HMAC de `external-bridge-service`.
///
/// Sus credenciales salen de `AppConfig`, que las recibe del JSON del flavor.

final class HmacSignerProvider
    extends $FunctionalProvider<HmacSigner, HmacSigner, HmacSigner>
    with $Provider<HmacSigner> {
  /// Firmador HMAC de `external-bridge-service`.
  ///
  /// Sus credenciales salen de `AppConfig`, que las recibe del JSON del flavor.
  HmacSignerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hmacSignerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hmacSignerHash();

  @$internal
  @override
  $ProviderElement<HmacSigner> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HmacSigner create(Ref ref) {
    return hmacSigner(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HmacSigner value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HmacSigner>(value),
    );
  }
}

String _$hmacSignerHash() => r'd63d88e9f551173d222dfa9dd995259e06b0e8b8';

/// Interceptor que firma lo marcado con `HmacInterceptor.signFlag`.
///
/// Se expone como provider propio —y no se arma dentro de [dio]— porque guarda
/// el desfase de reloj observado, y la capa `data` lo consulta para distinguir
/// "la firma no coincide" de "el telefono tiene la hora mal".

@ProviderFor(hmacInterceptor)
final hmacInterceptorProvider = HmacInterceptorProvider._();

/// Interceptor que firma lo marcado con `HmacInterceptor.signFlag`.
///
/// Se expone como provider propio —y no se arma dentro de [dio]— porque guarda
/// el desfase de reloj observado, y la capa `data` lo consulta para distinguir
/// "la firma no coincide" de "el telefono tiene la hora mal".

final class HmacInterceptorProvider
    extends
        $FunctionalProvider<HmacInterceptor, HmacInterceptor, HmacInterceptor>
    with $Provider<HmacInterceptor> {
  /// Interceptor que firma lo marcado con `HmacInterceptor.signFlag`.
  ///
  /// Se expone como provider propio —y no se arma dentro de [dio]— porque guarda
  /// el desfase de reloj observado, y la capa `data` lo consulta para distinguir
  /// "la firma no coincide" de "el telefono tiene la hora mal".
  HmacInterceptorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hmacInterceptorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hmacInterceptorHash();

  @$internal
  @override
  $ProviderElement<HmacInterceptor> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HmacInterceptor create(Ref ref) {
    return hmacInterceptor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HmacInterceptor value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HmacInterceptor>(value),
    );
  }
}

String _$hmacInterceptorHash() => r'928f1d90967f1cde0fe33574bd70fa46719b2943';

/// Cliente HTTP de la app, con sus interceptors.

@ProviderFor(dio)
final dioProvider = DioProvider._();

/// Cliente HTTP de la app, con sus interceptors.

final class DioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  /// Cliente HTTP de la app, con sus interceptors.
  DioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return dio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$dioHash() => r'828e3f1e5c4268ff68ecebcd758120348c2bef23';

/// Tokens persistidos, o `null` si no hay sesion. Util para el arranque.

@ProviderFor(persistedTokens)
final persistedTokensProvider = PersistedTokensProvider._();

/// Tokens persistidos, o `null` si no hay sesion. Util para el arranque.

final class PersistedTokensProvider
    extends
        $FunctionalProvider<
          AsyncValue<AuthTokens?>,
          AuthTokens?,
          FutureOr<AuthTokens?>
        >
    with $FutureModifier<AuthTokens?>, $FutureProvider<AuthTokens?> {
  /// Tokens persistidos, o `null` si no hay sesion. Util para el arranque.
  PersistedTokensProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'persistedTokensProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$persistedTokensHash();

  @$internal
  @override
  $FutureProviderElement<AuthTokens?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AuthTokens?> create(Ref ref) {
    return persistedTokens(ref);
  }
}

String _$persistedTokensHash() => r'1f909b93f6cd881efc8e52ed1c132930d23429a3';
