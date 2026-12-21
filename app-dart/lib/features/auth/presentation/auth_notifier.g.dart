// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Orquesta el login, el logout y la restauracion de sesion.
///
/// Llama al repositorio **directamente**, sin clases `UseCase` intermedias: no
/// hay logica que combinar, solo delegacion. Ver la regla en CLAUDE.md.
///
/// Division de responsabilidades con `SessionController` (core):
/// - `SessionController` es el duenio del token y de "hay sesion o no". Es lo
///   que mira el router.
/// - `AuthNotifier` es el duenio del **usuario** y de los estados que la UI
///   necesita pintar (cargando, error con mensaje).
///
/// Ninguno de los dos navega. Al cambiar la sesion, el router reacciona solo.
///
/// **Ojo con el nombre del provider generado:** `riverpod_generator` le saca el
/// sufijo `Notifier` al nombre de la clase, asi que el provider se llama
/// `authProvider`, no `authNotifierProvider`.
// keepAlive: es estado de sesion a nivel app. Con autoDispose, el momento en
// que login se desmonta y home todavia no se monta dejaria al notifier sin
// oyentes: se destruiria y al reconstruirse volveria a pedir GET /api/auth/me,
// mostrando un spinner justo despues de un login exitoso.

@ProviderFor(AuthNotifier)
final authProvider = AuthNotifierProvider._();

/// Orquesta el login, el logout y la restauracion de sesion.
///
/// Llama al repositorio **directamente**, sin clases `UseCase` intermedias: no
/// hay logica que combinar, solo delegacion. Ver la regla en CLAUDE.md.
///
/// Division de responsabilidades con `SessionController` (core):
/// - `SessionController` es el duenio del token y de "hay sesion o no". Es lo
///   que mira el router.
/// - `AuthNotifier` es el duenio del **usuario** y de los estados que la UI
///   necesita pintar (cargando, error con mensaje).
///
/// Ninguno de los dos navega. Al cambiar la sesion, el router reacciona solo.
///
/// **Ojo con el nombre del provider generado:** `riverpod_generator` le saca el
/// sufijo `Notifier` al nombre de la clase, asi que el provider se llama
/// `authProvider`, no `authNotifierProvider`.
// keepAlive: es estado de sesion a nivel app. Con autoDispose, el momento en
// que login se desmonta y home todavia no se monta dejaria al notifier sin
// oyentes: se destruiria y al reconstruirse volveria a pedir GET /api/auth/me,
// mostrando un spinner justo despues de un login exitoso.
final class AuthNotifierProvider
    extends $AsyncNotifierProvider<AuthNotifier, AuthState> {
  /// Orquesta el login, el logout y la restauracion de sesion.
  ///
  /// Llama al repositorio **directamente**, sin clases `UseCase` intermedias: no
  /// hay logica que combinar, solo delegacion. Ver la regla en CLAUDE.md.
  ///
  /// Division de responsabilidades con `SessionController` (core):
  /// - `SessionController` es el duenio del token y de "hay sesion o no". Es lo
  ///   que mira el router.
  /// - `AuthNotifier` es el duenio del **usuario** y de los estados que la UI
  ///   necesita pintar (cargando, error con mensaje).
  ///
  /// Ninguno de los dos navega. Al cambiar la sesion, el router reacciona solo.
  ///
  /// **Ojo con el nombre del provider generado:** `riverpod_generator` le saca el
  /// sufijo `Notifier` al nombre de la clase, asi que el provider se llama
  /// `authProvider`, no `authNotifierProvider`.
  // keepAlive: es estado de sesion a nivel app. Con autoDispose, el momento en
  // que login se desmonta y home todavia no se monta dejaria al notifier sin
  // oyentes: se destruiria y al reconstruirse volveria a pedir GET /api/auth/me,
  // mostrando un spinner justo despues de un login exitoso.
  AuthNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'authProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authNotifierHash();

  @$internal
  @override
  AuthNotifier create() => AuthNotifier();
}

String _$authNotifierHash() => r'0fde83361f76a041b4c489713f3d7202a5881596';

/// Orquesta el login, el logout y la restauracion de sesion.
///
/// Llama al repositorio **directamente**, sin clases `UseCase` intermedias: no
/// hay logica que combinar, solo delegacion. Ver la regla en CLAUDE.md.
///
/// Division de responsabilidades con `SessionController` (core):
/// - `SessionController` es el duenio del token y de "hay sesion o no". Es lo
///   que mira el router.
/// - `AuthNotifier` es el duenio del **usuario** y de los estados que la UI
///   necesita pintar (cargando, error con mensaje).
///
/// Ninguno de los dos navega. Al cambiar la sesion, el router reacciona solo.
///
/// **Ojo con el nombre del provider generado:** `riverpod_generator` le saca el
/// sufijo `Notifier` al nombre de la clase, asi que el provider se llama
/// `authProvider`, no `authNotifierProvider`.
// keepAlive: es estado de sesion a nivel app. Con autoDispose, el momento en
// que login se desmonta y home todavia no se monta dejaria al notifier sin
// oyentes: se destruiria y al reconstruirse volveria a pedir GET /api/auth/me,
// mostrando un spinner justo despues de un login exitoso.

abstract class _$AuthNotifier extends $AsyncNotifier<AuthState> {
  FutureOr<AuthState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AuthState>, AuthState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AuthState>, AuthState>,
              AsyncValue<AuthState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
