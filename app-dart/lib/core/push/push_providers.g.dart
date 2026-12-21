// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Servicio de push.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— devuelve [DisabledPushService] en vez de lanzar: sin push la
/// app sigue funcionando, y los tests que montan la app no necesitan Firebase.

@ProviderFor(pushService)
final pushServiceProvider = PushServiceProvider._();

/// Servicio de push.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— devuelve [DisabledPushService] en vez de lanzar: sin push la
/// app sigue funcionando, y los tests que montan la app no necesitan Firebase.

final class PushServiceProvider
    extends $FunctionalProvider<PushService, PushService, PushService>
    with $Provider<PushService> {
  /// Servicio de push.
  ///
  /// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
  /// lo arranca— devuelve [DisabledPushService] en vez de lanzar: sin push la
  /// app sigue funcionando, y los tests que montan la app no necesitan Firebase.
  PushServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushServiceHash();

  @$internal
  @override
  $ProviderElement<PushService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushService create(Ref ref) {
    return pushService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushService>(value),
    );
  }
}

String _$pushServiceHash() => r'4da37c60520f60c0d0624440276cd2eed20fddf5';

/// La notificacion que abrio la app desde cerrada, hasta que el router la use.
///
/// `bootstrap()` la carga antes del primer frame, pero el router recien puede
/// abrirla cuando el splash termina de decidir a donde va el usuario: antes no
/// se sabe si hay sesion. Por eso se guarda aca y no se navega al leerla.

@ProviderFor(PushLaunch)
final pushLaunchProvider = PushLaunchProvider._();

/// La notificacion que abrio la app desde cerrada, hasta que el router la use.
///
/// `bootstrap()` la carga antes del primer frame, pero el router recien puede
/// abrirla cuando el splash termina de decidir a donde va el usuario: antes no
/// se sabe si hay sesion. Por eso se guarda aca y no se navega al leerla.
final class PushLaunchProvider
    extends $NotifierProvider<PushLaunch, PushMessage?> {
  /// La notificacion que abrio la app desde cerrada, hasta que el router la use.
  ///
  /// `bootstrap()` la carga antes del primer frame, pero el router recien puede
  /// abrirla cuando el splash termina de decidir a donde va el usuario: antes no
  /// se sabe si hay sesion. Por eso se guarda aca y no se navega al leerla.
  PushLaunchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushLaunchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushLaunchHash();

  @$internal
  @override
  PushLaunch create() => PushLaunch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushMessage? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushMessage?>(value),
    );
  }
}

String _$pushLaunchHash() => r'3d9df2dd7205225b4a5f4b21ba1efc5b6ee26a1f';

/// La notificacion que abrio la app desde cerrada, hasta que el router la use.
///
/// `bootstrap()` la carga antes del primer frame, pero el router recien puede
/// abrirla cuando el splash termina de decidir a donde va el usuario: antes no
/// se sabe si hay sesion. Por eso se guarda aca y no se navega al leerla.

abstract class _$PushLaunch extends $Notifier<PushMessage?> {
  PushMessage? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<PushMessage?, PushMessage?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PushMessage?, PushMessage?>,
              PushMessage?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
