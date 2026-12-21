// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'current_password_lockout.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La hora con la que se cuenta el bloqueo. Existe para que los tests la
/// fijen con `overrideWithValue`.

@ProviderFor(currentPasswordClock)
final currentPasswordClockProvider = CurrentPasswordClockProvider._();

/// La hora con la que se cuenta el bloqueo. Existe para que los tests la
/// fijen con `overrideWithValue`.

final class CurrentPasswordClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// La hora con la que se cuenta el bloqueo. Existe para que los tests la
  /// fijen con `overrideWithValue`.
  CurrentPasswordClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentPasswordClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentPasswordClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return currentPasswordClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$currentPasswordClockHash() =>
    r'8f9ffda2964028c0cc919a98b2147977a7056767';

/// Bloqueos vigentes de la clave actual, por usuario: hasta cuando.
///
/// Se guardan en `SecureStorage` (una sola entrada JSON, sin nada sensible:
/// usuario y hora) para que cerrar y abrir la app no vuelva a habilitar el
/// envio (decision de Ezequiel, 2026-12-08). Al leerlos se descartan los
/// vencidos.
///
/// El usuario es el de la sesion, con su caja: el backend cuenta por cuenta,
/// y la sesion siempre trae el mismo.
///
/// `keepAlive`: lo leen Perfil, la vinculacion y «Cambiar clave».

@ProviderFor(CurrentPasswordLockout)
final currentPasswordLockoutProvider = CurrentPasswordLockoutProvider._();

/// Bloqueos vigentes de la clave actual, por usuario: hasta cuando.
///
/// Se guardan en `SecureStorage` (una sola entrada JSON, sin nada sensible:
/// usuario y hora) para que cerrar y abrir la app no vuelva a habilitar el
/// envio (decision de Ezequiel, 2026-12-08). Al leerlos se descartan los
/// vencidos.
///
/// El usuario es el de la sesion, con su caja: el backend cuenta por cuenta,
/// y la sesion siempre trae el mismo.
///
/// `keepAlive`: lo leen Perfil, la vinculacion y «Cambiar clave».
final class CurrentPasswordLockoutProvider
    extends
        $AsyncNotifierProvider<CurrentPasswordLockout, Map<String, DateTime>> {
  /// Bloqueos vigentes de la clave actual, por usuario: hasta cuando.
  ///
  /// Se guardan en `SecureStorage` (una sola entrada JSON, sin nada sensible:
  /// usuario y hora) para que cerrar y abrir la app no vuelva a habilitar el
  /// envio (decision de Ezequiel, 2026-12-08). Al leerlos se descartan los
  /// vencidos.
  ///
  /// El usuario es el de la sesion, con su caja: el backend cuenta por cuenta,
  /// y la sesion siempre trae el mismo.
  ///
  /// `keepAlive`: lo leen Perfil, la vinculacion y «Cambiar clave».
  CurrentPasswordLockoutProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'currentPasswordLockoutProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentPasswordLockoutHash();

  @$internal
  @override
  CurrentPasswordLockout create() => CurrentPasswordLockout();
}

String _$currentPasswordLockoutHash() =>
    r'bf7e9a43067a40ed1f6c8ec266bd2f216c06993e';

/// Bloqueos vigentes de la clave actual, por usuario: hasta cuando.
///
/// Se guardan en `SecureStorage` (una sola entrada JSON, sin nada sensible:
/// usuario y hora) para que cerrar y abrir la app no vuelva a habilitar el
/// envio (decision de Ezequiel, 2026-12-08). Al leerlos se descartan los
/// vencidos.
///
/// El usuario es el de la sesion, con su caja: el backend cuenta por cuenta,
/// y la sesion siempre trae el mismo.
///
/// `keepAlive`: lo leen Perfil, la vinculacion y «Cambiar clave».

abstract class _$CurrentPasswordLockout
    extends $AsyncNotifier<Map<String, DateTime>> {
  FutureOr<Map<String, DateTime>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<Map<String, DateTime>>, Map<String, DateTime>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<Map<String, DateTime>>,
                Map<String, DateTime>
              >,
              AsyncValue<Map<String, DateTime>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Hasta cuando esta bloqueada la clave actual de [username], o `null` si
/// no lo esta (o todavia no se leyo lo guardado).

@ProviderFor(currentPasswordLock)
final currentPasswordLockProvider = CurrentPasswordLockFamily._();

/// Hasta cuando esta bloqueada la clave actual de [username], o `null` si
/// no lo esta (o todavia no se leyo lo guardado).

final class CurrentPasswordLockProvider
    extends $FunctionalProvider<DateTime?, DateTime?, DateTime?>
    with $Provider<DateTime?> {
  /// Hasta cuando esta bloqueada la clave actual de [username], o `null` si
  /// no lo esta (o todavia no se leyo lo guardado).
  CurrentPasswordLockProvider._({
    required CurrentPasswordLockFamily super.from,
    required String? super.argument,
  }) : super(
         retry: null,
         name: r'currentPasswordLockProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$currentPasswordLockHash();

  @override
  String toString() {
    return r'currentPasswordLockProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime? create(Ref ref) {
    final argument = this.argument as String?;
    return currentPasswordLock(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CurrentPasswordLockProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$currentPasswordLockHash() =>
    r'7f581f41d37d1b1f7604fe9061e4ac92eb27000c';

/// Hasta cuando esta bloqueada la clave actual de [username], o `null` si
/// no lo esta (o todavia no se leyo lo guardado).

final class CurrentPasswordLockFamily extends $Family
    with $FunctionalFamilyOverride<DateTime?, String?> {
  CurrentPasswordLockFamily._()
    : super(
        retry: null,
        name: r'currentPasswordLockProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Hasta cuando esta bloqueada la clave actual de [username], o `null` si
  /// no lo esta (o todavia no se leyo lo guardado).

  CurrentPasswordLockProvider call(String? username) =>
      CurrentPasswordLockProvider._(argument: username, from: this);

  @override
  String toString() => r'currentPasswordLockProvider';
}
