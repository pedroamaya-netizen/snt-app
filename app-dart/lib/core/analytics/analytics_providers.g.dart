// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Servicio de medicion de uso.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— devuelve [DisabledAnalyticsService], igual que el push. Con
/// Firebase arriba devuelve siempre el de Firebase, tambien en `dev`: ahi
/// sirve para dejar la recoleccion apagada de forma explicita (ver
/// [FirebaseAnalyticsService]).

@ProviderFor(analyticsService)
final analyticsServiceProvider = AnalyticsServiceProvider._();

/// Servicio de medicion de uso.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— devuelve [DisabledAnalyticsService], igual que el push. Con
/// Firebase arriba devuelve siempre el de Firebase, tambien en `dev`: ahi
/// sirve para dejar la recoleccion apagada de forma explicita (ver
/// [FirebaseAnalyticsService]).

final class AnalyticsServiceProvider
    extends
        $FunctionalProvider<
          AnalyticsService,
          AnalyticsService,
          AnalyticsService
        >
    with $Provider<AnalyticsService> {
  /// Servicio de medicion de uso.
  ///
  /// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
  /// lo arranca— devuelve [DisabledAnalyticsService], igual que el push. Con
  /// Firebase arriba devuelve siempre el de Firebase, tambien en `dev`: ahi
  /// sirve para dejar la recoleccion apagada de forma explicita (ver
  /// [FirebaseAnalyticsService]).
  AnalyticsServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsServiceHash();

  @$internal
  @override
  $ProviderElement<AnalyticsService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AnalyticsService create(Ref ref) {
    return analyticsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsService>(value),
    );
  }
}

String _$analyticsServiceHash() => r'41c11cecffeeb1bb80d3acc2364111c58d0d863c';

/// Registro de pantallas vistas, ya escuchando al router.
///
/// `keepAlive` porque tiene que vivir lo que vive la app; `SeniatApp` lo
/// crea en el primer frame.

@ProviderFor(screenTracker)
final screenTrackerProvider = ScreenTrackerProvider._();

/// Registro de pantallas vistas, ya escuchando al router.
///
/// `keepAlive` porque tiene que vivir lo que vive la app; `SeniatApp` lo
/// crea en el primer frame.

final class ScreenTrackerProvider
    extends $FunctionalProvider<ScreenTracker, ScreenTracker, ScreenTracker>
    with $Provider<ScreenTracker> {
  /// Registro de pantallas vistas, ya escuchando al router.
  ///
  /// `keepAlive` porque tiene que vivir lo que vive la app; `SeniatApp` lo
  /// crea en el primer frame.
  ScreenTrackerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenTrackerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenTrackerHash();

  @$internal
  @override
  $ProviderElement<ScreenTracker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ScreenTracker create(Ref ref) {
    return screenTracker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScreenTracker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ScreenTracker>(value),
    );
  }
}

String _$screenTrackerHash() => r'e45061d0a506aa46971c41e66caab007a36692e6';
