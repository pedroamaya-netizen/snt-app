// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Router de la app, con el guard de autenticacion.
///
/// El guard vive en un unico `redirect` global en vez de repartirse por ruta:
/// una sola funcion decide siempre, y agregar una pantalla nueva no obliga a
/// acordarse de protegerla. Lo que define el acceso es
/// [Routes.publicRoutes]: todo lo que no este ahi requiere sesion.
///
/// `refreshListenable` toma el [SessionController], que es un `ChangeNotifier`.
/// Cuando la sesion cambia — login, logout, o el `AuthInterceptor` expulsando
/// al usuario porque el refresh fallo — el router re-evalua el redirect y la
/// navegacion se corrige sola. Ninguna pantalla tiene que navegar a `/login` a
/// mano al recibir un 401.

@ProviderFor(goRouter)
final goRouterProvider = GoRouterProvider._();

/// Router de la app, con el guard de autenticacion.
///
/// El guard vive en un unico `redirect` global en vez de repartirse por ruta:
/// una sola funcion decide siempre, y agregar una pantalla nueva no obliga a
/// acordarse de protegerla. Lo que define el acceso es
/// [Routes.publicRoutes]: todo lo que no este ahi requiere sesion.
///
/// `refreshListenable` toma el [SessionController], que es un `ChangeNotifier`.
/// Cuando la sesion cambia — login, logout, o el `AuthInterceptor` expulsando
/// al usuario porque el refresh fallo — el router re-evalua el redirect y la
/// navegacion se corrige sola. Ninguna pantalla tiene que navegar a `/login` a
/// mano al recibir un 401.

final class GoRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// Router de la app, con el guard de autenticacion.
  ///
  /// El guard vive en un unico `redirect` global en vez de repartirse por ruta:
  /// una sola funcion decide siempre, y agregar una pantalla nueva no obliga a
  /// acordarse de protegerla. Lo que define el acceso es
  /// [Routes.publicRoutes]: todo lo que no este ahi requiere sesion.
  ///
  /// `refreshListenable` toma el [SessionController], que es un `ChangeNotifier`.
  /// Cuando la sesion cambia — login, logout, o el `AuthInterceptor` expulsando
  /// al usuario porque el refresh fallo — el router re-evalua el redirect y la
  /// navegacion se corrige sola. Ninguna pantalla tiene que navegar a `/login` a
  /// mano al recibir un 401.
  GoRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'goRouterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$goRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return goRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$goRouterHash() => r'6f6c4f9eb5a11c62768a4e5922cf3f4fb7de3537';

/// Navegador de notificaciones push, ya escuchando los toques.
///
/// `keepAlive` porque la suscripcion tiene que vivir lo que vive la app: una
/// notificacion tocada mientras el provider no existe se perderia.

@ProviderFor(pushNavigator)
final pushNavigatorProvider = PushNavigatorProvider._();

/// Navegador de notificaciones push, ya escuchando los toques.
///
/// `keepAlive` porque la suscripcion tiene que vivir lo que vive la app: una
/// notificacion tocada mientras el provider no existe se perderia.

final class PushNavigatorProvider
    extends $FunctionalProvider<PushNavigator, PushNavigator, PushNavigator>
    with $Provider<PushNavigator> {
  /// Navegador de notificaciones push, ya escuchando los toques.
  ///
  /// `keepAlive` porque la suscripcion tiene que vivir lo que vive la app: una
  /// notificacion tocada mientras el provider no existe se perderia.
  PushNavigatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushNavigatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushNavigatorHash();

  @$internal
  @override
  $ProviderElement<PushNavigator> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushNavigator create(Ref ref) {
    return pushNavigator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushNavigator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushNavigator>(value),
    );
  }
}

String _$pushNavigatorHash() => r'b3aece067d057b038a8848734407892aaec1ea01';
