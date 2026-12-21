// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST de auth sobre el cliente HTTP principal.

@ProviderFor(authApi)
final authApiProvider = AuthApiProvider._();

/// Cliente REST de auth sobre el cliente HTTP principal.

final class AuthApiProvider
    extends $FunctionalProvider<AuthApi, AuthApi, AuthApi>
    with $Provider<AuthApi> {
  /// Cliente REST de auth sobre el cliente HTTP principal.
  AuthApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authApiHash();

  @$internal
  @override
  $ProviderElement<AuthApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthApi create(Ref ref) {
    return authApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthApi>(value),
    );
  }
}

String _$authApiHash() => r'7f8f3295d155d64a23d89a39198a1a3354c334e6';

/// Datasource en memoria, compartido por todo el que lo necesite.
///
/// Tiene que ser **una sola instancia**: guarda el usuario del login en
/// memoria, y dos instancias distintas verian sesiones distintas.

@ProviderFor(fakeAuthRemoteDataSource)
final fakeAuthRemoteDataSourceProvider = FakeAuthRemoteDataSourceProvider._();

/// Datasource en memoria, compartido por todo el que lo necesite.
///
/// Tiene que ser **una sola instancia**: guarda el usuario del login en
/// memoria, y dos instancias distintas verian sesiones distintas.

final class FakeAuthRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          FakeAuthRemoteDataSource,
          FakeAuthRemoteDataSource,
          FakeAuthRemoteDataSource
        >
    with $Provider<FakeAuthRemoteDataSource> {
  /// Datasource en memoria, compartido por todo el que lo necesite.
  ///
  /// Tiene que ser **una sola instancia**: guarda el usuario del login en
  /// memoria, y dos instancias distintas verian sesiones distintas.
  FakeAuthRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fakeAuthRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fakeAuthRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<FakeAuthRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FakeAuthRemoteDataSource create(Ref ref) {
    return fakeAuthRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FakeAuthRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FakeAuthRemoteDataSource>(value),
    );
  }
}

String _$fakeAuthRemoteDataSourceHash() =>
    r'ed8e31c2dc7254d69ca5e8a7a1bdf91fba589107';

/// Datasource activo, real o falso segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
/// el fake no puede colarse fuera de `dev`.

@ProviderFor(authRemoteDataSource)
final authRemoteDataSourceProvider = AuthRemoteDataSourceProvider._();

/// Datasource activo, real o falso segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
/// el fake no puede colarse fuera de `dev`.

final class AuthRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          AuthRemoteDataSource,
          AuthRemoteDataSource,
          AuthRemoteDataSource
        >
    with $Provider<AuthRemoteDataSource> {
  /// Datasource activo, real o falso segun el flavor.
  ///
  /// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
  /// el fake no puede colarse fuera de `dev`.
  AuthRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<AuthRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AuthRemoteDataSource create(Ref ref) {
    return authRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRemoteDataSource>(value),
    );
  }
}

String _$authRemoteDataSourceHash() =>
    r'69c64901f38e6eb228785cc7f4a259b3beb58b69';

/// Repositorio de autenticacion.

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

/// Repositorio de autenticacion.

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  /// Repositorio de autenticacion.
  AuthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'360ac8b7d19c65768e5bb5d875d7db55d010c8e5';

/// Implementacion de [SessionRevoker] para inyectar en el core.
///
/// `bootstrap()` sobreescribe `sessionRevokerProvider` con este: `core` no
/// puede importar la feature de auth, que es donde vive el endpoint.
///
/// Cierra la sesion con `POST /api/auth/logout`, por un cliente sin
/// `AuthInterceptor`. Con `USE_FAKE_AUTH` no hay sesion en el servidor: se da
/// por cerrada, para que la huella se comporte como contra el backend real.

@ProviderFor(authSessionRevoker)
final authSessionRevokerProvider = AuthSessionRevokerProvider._();

/// Implementacion de [SessionRevoker] para inyectar en el core.
///
/// `bootstrap()` sobreescribe `sessionRevokerProvider` con este: `core` no
/// puede importar la feature de auth, que es donde vive el endpoint.
///
/// Cierra la sesion con `POST /api/auth/logout`, por un cliente sin
/// `AuthInterceptor`. Con `USE_FAKE_AUTH` no hay sesion en el servidor: se da
/// por cerrada, para que la huella se comporte como contra el backend real.

final class AuthSessionRevokerProvider
    extends $FunctionalProvider<SessionRevoker, SessionRevoker, SessionRevoker>
    with $Provider<SessionRevoker> {
  /// Implementacion de [SessionRevoker] para inyectar en el core.
  ///
  /// `bootstrap()` sobreescribe `sessionRevokerProvider` con este: `core` no
  /// puede importar la feature de auth, que es donde vive el endpoint.
  ///
  /// Cierra la sesion con `POST /api/auth/logout`, por un cliente sin
  /// `AuthInterceptor`. Con `USE_FAKE_AUTH` no hay sesion en el servidor: se da
  /// por cerrada, para que la huella se comporte como contra el backend real.
  AuthSessionRevokerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authSessionRevokerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authSessionRevokerHash();

  @$internal
  @override
  $ProviderElement<SessionRevoker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionRevoker create(Ref ref) {
    return authSessionRevoker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionRevoker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionRevoker>(value),
    );
  }
}

String _$authSessionRevokerHash() =>
    r'75a7bd282a8df28aa188741987e03322b20483f8';

/// Si el aviso de biometria ya no debe lanzarse solo en este proceso.
///
/// El aviso sale una vez por arranque en frio, al montar el login que sigue
/// al splash. Despues de «Cerrar sesion», de una sesion vencida o de un
/// rechazo solo queda el enlace: quien cierra sesion puede querer entrar con
/// otra cuenta.
///
/// `AuthNotifier.build` lo lee al arrancar: si la app abrio con la sesion
/// restaurada, nace en `true`, porque el primer login del proceso sera el de
/// «Cerrar sesion».

@ProviderFor(BiometricAutoPrompt)
final biometricAutoPromptProvider = BiometricAutoPromptProvider._();

/// Si el aviso de biometria ya no debe lanzarse solo en este proceso.
///
/// El aviso sale una vez por arranque en frio, al montar el login que sigue
/// al splash. Despues de «Cerrar sesion», de una sesion vencida o de un
/// rechazo solo queda el enlace: quien cierra sesion puede querer entrar con
/// otra cuenta.
///
/// `AuthNotifier.build` lo lee al arrancar: si la app abrio con la sesion
/// restaurada, nace en `true`, porque el primer login del proceso sera el de
/// «Cerrar sesion».
final class BiometricAutoPromptProvider
    extends $NotifierProvider<BiometricAutoPrompt, bool> {
  /// Si el aviso de biometria ya no debe lanzarse solo en este proceso.
  ///
  /// El aviso sale una vez por arranque en frio, al montar el login que sigue
  /// al splash. Despues de «Cerrar sesion», de una sesion vencida o de un
  /// rechazo solo queda el enlace: quien cierra sesion puede querer entrar con
  /// otra cuenta.
  ///
  /// `AuthNotifier.build` lo lee al arrancar: si la app abrio con la sesion
  /// restaurada, nace en `true`, porque el primer login del proceso sera el de
  /// «Cerrar sesion».
  BiometricAutoPromptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricAutoPromptProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricAutoPromptHash();

  @$internal
  @override
  BiometricAutoPrompt create() => BiometricAutoPrompt();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$biometricAutoPromptHash() =>
    r'15cd40a438f0b5a3fa714e3c9436ee3867a45614';

/// Si el aviso de biometria ya no debe lanzarse solo en este proceso.
///
/// El aviso sale una vez por arranque en frio, al montar el login que sigue
/// al splash. Despues de «Cerrar sesion», de una sesion vencida o de un
/// rechazo solo queda el enlace: quien cierra sesion puede querer entrar con
/// otra cuenta.
///
/// `AuthNotifier.build` lo lee al arrancar: si la app abrio con la sesion
/// restaurada, nace en `true`, porque el primer login del proceso sera el de
/// «Cerrar sesion».

abstract class _$BiometricAutoPrompt extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
