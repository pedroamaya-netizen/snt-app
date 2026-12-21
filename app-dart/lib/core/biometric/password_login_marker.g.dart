// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'password_login_marker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Usuario que acaba de entrar **con clave** en este proceso: el inicio le
/// ofrece los accesos rapidos una sola vez (Vercel: «primer ingreso con
/// usuario y clave»). Solo en memoria; nunca la clave.
///
/// Vive en `core/biometric` y no en `features/auth` porque `features/home`
/// lo lee al abrir el inicio (CLAUDE.md §3, regla 6).

@ProviderFor(PasswordLoginMarker)
final passwordLoginMarkerProvider = PasswordLoginMarkerProvider._();

/// Usuario que acaba de entrar **con clave** en este proceso: el inicio le
/// ofrece los accesos rapidos una sola vez (Vercel: «primer ingreso con
/// usuario y clave»). Solo en memoria; nunca la clave.
///
/// Vive en `core/biometric` y no en `features/auth` porque `features/home`
/// lo lee al abrir el inicio (CLAUDE.md §3, regla 6).
final class PasswordLoginMarkerProvider
    extends $NotifierProvider<PasswordLoginMarker, String?> {
  /// Usuario que acaba de entrar **con clave** en este proceso: el inicio le
  /// ofrece los accesos rapidos una sola vez (Vercel: «primer ingreso con
  /// usuario y clave»). Solo en memoria; nunca la clave.
  ///
  /// Vive en `core/biometric` y no en `features/auth` porque `features/home`
  /// lo lee al abrir el inicio (CLAUDE.md §3, regla 6).
  PasswordLoginMarkerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'passwordLoginMarkerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordLoginMarkerHash();

  @$internal
  @override
  PasswordLoginMarker create() => PasswordLoginMarker();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$passwordLoginMarkerHash() =>
    r'75aaa3be90d49f89e7e528572ed9f576e7788863';

/// Usuario que acaba de entrar **con clave** en este proceso: el inicio le
/// ofrece los accesos rapidos una sola vez (Vercel: «primer ingreso con
/// usuario y clave»). Solo en memoria; nunca la clave.
///
/// Vive en `core/biometric` y no en `features/auth` porque `features/home`
/// lo lee al abrir el inicio (CLAUDE.md §3, regla 6).

abstract class _$PasswordLoginMarker extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
