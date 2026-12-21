// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_sessions_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// «Dispositivos y sesiones»: las sesiones abiertas y los avisos sin
/// responder, que se piden juntos.
///
/// Sin `keepAlive`: se pide al abrir la pantalla, y lo que muestra cambia
/// desde otros equipos. Responder o cerrar recarga las dos listas, como pide
/// el contrato.

@ProviderFor(ActiveSessions)
final activeSessionsProvider = ActiveSessionsProvider._();

/// «Dispositivos y sesiones»: las sesiones abiertas y los avisos sin
/// responder, que se piden juntos.
///
/// Sin `keepAlive`: se pide al abrir la pantalla, y lo que muestra cambia
/// desde otros equipos. Responder o cerrar recarga las dos listas, como pide
/// el contrato.
final class ActiveSessionsProvider
    extends $AsyncNotifierProvider<ActiveSessions, ActiveSessionsOverview> {
  /// «Dispositivos y sesiones»: las sesiones abiertas y los avisos sin
  /// responder, que se piden juntos.
  ///
  /// Sin `keepAlive`: se pide al abrir la pantalla, y lo que muestra cambia
  /// desde otros equipos. Responder o cerrar recarga las dos listas, como pide
  /// el contrato.
  ActiveSessionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'activeSessionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeSessionsHash();

  @$internal
  @override
  ActiveSessions create() => ActiveSessions();
}

String _$activeSessionsHash() => r'9e246daeba99eb49b24fca373db1f615ca082a29';

/// «Dispositivos y sesiones»: las sesiones abiertas y los avisos sin
/// responder, que se piden juntos.
///
/// Sin `keepAlive`: se pide al abrir la pantalla, y lo que muestra cambia
/// desde otros equipos. Responder o cerrar recarga las dos listas, como pide
/// el contrato.

abstract class _$ActiveSessions extends $AsyncNotifier<ActiveSessionsOverview> {
  FutureOr<ActiveSessionsOverview> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<ActiveSessionsOverview>, ActiveSessionsOverview>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<ActiveSessionsOverview>,
                ActiveSessionsOverview
              >,
              AsyncValue<ActiveSessionsOverview>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
