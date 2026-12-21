// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_in_lockout.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La hora con la que se cuenta el bloqueo. Existe para que los tests la
/// fijen con `overrideWithValue`.

@ProviderFor(signInClock)
final signInClockProvider = SignInClockProvider._();

/// La hora con la que se cuenta el bloqueo. Existe para que los tests la
/// fijen con `overrideWithValue`.

final class SignInClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// La hora con la que se cuenta el bloqueo. Existe para que los tests la
  /// fijen con `overrideWithValue`.
  SignInClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signInClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signInClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return signInClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$signInClockHash() => r'84b5ae67bc470b482ac7720781e4d4cc28c85eca';

/// El bloqueo de `signin` vigente, o `null` si no hay.
///
/// Es la unica fuente del bloqueo para los dos logins (el principal y el del
/// onboarding o la empresa): vive aparte del error de `AuthNotifier`, que se
/// descarta al editar un campo o al volver de «Olvidé mi contraseña», mientras
/// el bloqueo sigue. Lo pone y lo quita `AuthNotifier.login`.
///
/// Guarda uno solo: el del ultimo usuario rechazado, que es el que esta
/// escrito en el formulario.
///
/// `keepAlive`: tiene que sobrevivir al cambio de pantalla.

@ProviderFor(SignInLockout)
final signInLockoutProvider = SignInLockoutProvider._();

/// El bloqueo de `signin` vigente, o `null` si no hay.
///
/// Es la unica fuente del bloqueo para los dos logins (el principal y el del
/// onboarding o la empresa): vive aparte del error de `AuthNotifier`, que se
/// descarta al editar un campo o al volver de «Olvidé mi contraseña», mientras
/// el bloqueo sigue. Lo pone y lo quita `AuthNotifier.login`.
///
/// Guarda uno solo: el del ultimo usuario rechazado, que es el que esta
/// escrito en el formulario.
///
/// `keepAlive`: tiene que sobrevivir al cambio de pantalla.
final class SignInLockoutProvider
    extends $NotifierProvider<SignInLockout, SignInLock?> {
  /// El bloqueo de `signin` vigente, o `null` si no hay.
  ///
  /// Es la unica fuente del bloqueo para los dos logins (el principal y el del
  /// onboarding o la empresa): vive aparte del error de `AuthNotifier`, que se
  /// descarta al editar un campo o al volver de «Olvidé mi contraseña», mientras
  /// el bloqueo sigue. Lo pone y lo quita `AuthNotifier.login`.
  ///
  /// Guarda uno solo: el del ultimo usuario rechazado, que es el que esta
  /// escrito en el formulario.
  ///
  /// `keepAlive`: tiene que sobrevivir al cambio de pantalla.
  SignInLockoutProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signInLockoutProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signInLockoutHash();

  @$internal
  @override
  SignInLockout create() => SignInLockout();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SignInLock? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SignInLock?>(value),
    );
  }
}

String _$signInLockoutHash() => r'b9b31b7cecbeda6347162f3cb305be509e05fccf';

/// El bloqueo de `signin` vigente, o `null` si no hay.
///
/// Es la unica fuente del bloqueo para los dos logins (el principal y el del
/// onboarding o la empresa): vive aparte del error de `AuthNotifier`, que se
/// descarta al editar un campo o al volver de «Olvidé mi contraseña», mientras
/// el bloqueo sigue. Lo pone y lo quita `AuthNotifier.login`.
///
/// Guarda uno solo: el del ultimo usuario rechazado, que es el que esta
/// escrito en el formulario.
///
/// `keepAlive`: tiene que sobrevivir al cambio de pantalla.

abstract class _$SignInLockout extends $Notifier<SignInLock?> {
  SignInLock? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<SignInLock?, SignInLock?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SignInLock?, SignInLock?>,
              SignInLock?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
