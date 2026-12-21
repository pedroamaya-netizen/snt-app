// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_foreground.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Si la app esta en primer plano.
///
/// Lo escribe un widget con `AppLifecycleListener` (Riverpod no ve el ciclo de
/// vida de Flutter) y lo leen las conexiones que no deben quedar abiertas en
/// segundo plano, como el stream de notificaciones. Arranca en `true`: la app
/// se abre en primer plano.

@ProviderFor(AppForeground)
final appForegroundProvider = AppForegroundProvider._();

/// Si la app esta en primer plano.
///
/// Lo escribe un widget con `AppLifecycleListener` (Riverpod no ve el ciclo de
/// vida de Flutter) y lo leen las conexiones que no deben quedar abiertas en
/// segundo plano, como el stream de notificaciones. Arranca en `true`: la app
/// se abre en primer plano.
final class AppForegroundProvider
    extends $NotifierProvider<AppForeground, bool> {
  /// Si la app esta en primer plano.
  ///
  /// Lo escribe un widget con `AppLifecycleListener` (Riverpod no ve el ciclo de
  /// vida de Flutter) y lo leen las conexiones que no deben quedar abiertas en
  /// segundo plano, como el stream de notificaciones. Arranca en `true`: la app
  /// se abre en primer plano.
  AppForegroundProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appForegroundProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appForegroundHash();

  @$internal
  @override
  AppForeground create() => AppForeground();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$appForegroundHash() => r'1179b993869519fff661c5a4a1d1e5cad3594c13';

/// Si la app esta en primer plano.
///
/// Lo escribe un widget con `AppLifecycleListener` (Riverpod no ve el ciclo de
/// vida de Flutter) y lo leen las conexiones que no deben quedar abiertas en
/// segundo plano, como el stream de notificaciones. Arranca en `true`: la app
/// se abre en primer plano.

abstract class _$AppForeground extends $Notifier<bool> {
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
