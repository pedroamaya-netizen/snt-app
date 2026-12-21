// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_setup_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Maneja el permiso del sistema y la respuesta al alta.
///
/// **No navega.** Al terminar escribe el flag de `AppPreferences`, y el guard
/// del router es el que saca al usuario de esta pantalla. Es el mismo mecanismo
/// con el que el login sale hacia el Inicio.

@ProviderFor(NotificationSetupNotifier)
final notificationSetupProvider = NotificationSetupNotifierProvider._();

/// Maneja el permiso del sistema y la respuesta al alta.
///
/// **No navega.** Al terminar escribe el flag de `AppPreferences`, y el guard
/// del router es el que saca al usuario de esta pantalla. Es el mismo mecanismo
/// con el que el login sale hacia el Inicio.
final class NotificationSetupNotifierProvider
    extends
        $NotifierProvider<NotificationSetupNotifier, NotificationSetupState> {
  /// Maneja el permiso del sistema y la respuesta al alta.
  ///
  /// **No navega.** Al terminar escribe el flag de `AppPreferences`, y el guard
  /// del router es el que saca al usuario de esta pantalla. Es el mismo mecanismo
  /// con el que el login sale hacia el Inicio.
  NotificationSetupNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSetupProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSetupNotifierHash();

  @$internal
  @override
  NotificationSetupNotifier create() => NotificationSetupNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationSetupState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationSetupState>(value),
    );
  }
}

String _$notificationSetupNotifierHash() =>
    r'98f26c2d1a62356f52d3d5210664514f486f6c27';

/// Maneja el permiso del sistema y la respuesta al alta.
///
/// **No navega.** Al terminar escribe el flag de `AppPreferences`, y el guard
/// del router es el que saca al usuario de esta pantalla. Es el mismo mecanismo
/// con el que el login sale hacia el Inicio.

abstract class _$NotificationSetupNotifier
    extends $Notifier<NotificationSetupState> {
  NotificationSetupState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<NotificationSetupState, NotificationSetupState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<NotificationSetupState, NotificationSetupState>,
              NotificationSetupState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
