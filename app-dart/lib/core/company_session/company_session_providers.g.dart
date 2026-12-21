// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_session_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fuente de la sesion de la empresa, sobre el cliente HTTP principal.

@ProviderFor(companySessionSource)
final companySessionSourceProvider = CompanySessionSourceProvider._();

/// Fuente de la sesion de la empresa, sobre el cliente HTTP principal.

final class CompanySessionSourceProvider
    extends
        $FunctionalProvider<
          CompanySessionSource,
          CompanySessionSource,
          CompanySessionSource
        >
    with $Provider<CompanySessionSource> {
  /// Fuente de la sesion de la empresa, sobre el cliente HTTP principal.
  CompanySessionSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companySessionSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companySessionSourceHash();

  @$internal
  @override
  $ProviderElement<CompanySessionSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanySessionSource create(Ref ref) {
    return companySessionSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanySessionSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanySessionSource>(value),
    );
  }
}

String _$companySessionSourceHash() =>
    r'1487dfdb55e952725673cd6a24e353d8728357cc';

/// La sesion de la persona en la empresa activa, o `null` en el perfil
/// personal (sin llamar a la red).
///
/// `keepAlive`: se pide una vez por empresa y no al entrar a cada pantalla,
/// que si no arrancaria siempre sin permisos y saltaria a la vista completa.
/// Un fallo se reintenta con `ref.invalidate` (ver
/// `CompanySessionUnavailable`).
///
/// Observa la identidad de la sesion y el perfil activo: un `signin-switch`
/// no pasa por `unauthenticated` (CLAUDE.md §7), y sin esto quedarian los
/// permisos de la empresa anterior. Con `USE_FAKE_AUTH`, la del rol simulado.

@ProviderFor(companySession)
final companySessionProvider = CompanySessionProvider._();

/// La sesion de la persona en la empresa activa, o `null` en el perfil
/// personal (sin llamar a la red).
///
/// `keepAlive`: se pide una vez por empresa y no al entrar a cada pantalla,
/// que si no arrancaria siempre sin permisos y saltaria a la vista completa.
/// Un fallo se reintenta con `ref.invalidate` (ver
/// `CompanySessionUnavailable`).
///
/// Observa la identidad de la sesion y el perfil activo: un `signin-switch`
/// no pasa por `unauthenticated` (CLAUDE.md §7), y sin esto quedarian los
/// permisos de la empresa anterior. Con `USE_FAKE_AUTH`, la del rol simulado.

final class CompanySessionProvider
    extends
        $FunctionalProvider<
          AsyncValue<CompanySession?>,
          CompanySession?,
          FutureOr<CompanySession?>
        >
    with $FutureModifier<CompanySession?>, $FutureProvider<CompanySession?> {
  /// La sesion de la persona en la empresa activa, o `null` en el perfil
  /// personal (sin llamar a la red).
  ///
  /// `keepAlive`: se pide una vez por empresa y no al entrar a cada pantalla,
  /// que si no arrancaria siempre sin permisos y saltaria a la vista completa.
  /// Un fallo se reintenta con `ref.invalidate` (ver
  /// `CompanySessionUnavailable`).
  ///
  /// Observa la identidad de la sesion y el perfil activo: un `signin-switch`
  /// no pasa por `unauthenticated` (CLAUDE.md §7), y sin esto quedarian los
  /// permisos de la empresa anterior. Con `USE_FAKE_AUTH`, la del rol simulado.
  CompanySessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companySessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companySessionHash();

  @$internal
  @override
  $FutureProviderElement<CompanySession?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CompanySession?> create(Ref ref) {
    return companySession(ref);
  }
}

String _$companySessionHash() => r'c5d63eb00b9019c205142aa2f376e824dc3f0695';

/// `true` si la persona puede hacer [action] en la empresa activa.
///
/// Falla cerrado: cargando, con error o fuera de una empresa, `false`. La
/// autoridad es el backend; un boton que termina en 403 es peor que no
/// mostrarlo.

@ProviderFor(companyCan)
final companyCanProvider = CompanyCanFamily._();

/// `true` si la persona puede hacer [action] en la empresa activa.
///
/// Falla cerrado: cargando, con error o fuera de una empresa, `false`. La
/// autoridad es el backend; un boton que termina en 403 es peor que no
/// mostrarlo.

final class CompanyCanProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// `true` si la persona puede hacer [action] en la empresa activa.
  ///
  /// Falla cerrado: cargando, con error o fuera de una empresa, `false`. La
  /// autoridad es el backend; un boton que termina en 403 es peor que no
  /// mostrarlo.
  CompanyCanProvider._({
    required CompanyCanFamily super.from,
    required CompanyAction super.argument,
  }) : super(
         retry: null,
         name: r'companyCanProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$companyCanHash();

  @override
  String toString() {
    return r'companyCanProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as CompanyAction;
    return companyCan(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CompanyCanProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$companyCanHash() => r'70a1dafbea03ed44588532b950147f5cb76e5412';

/// `true` si la persona puede hacer [action] en la empresa activa.
///
/// Falla cerrado: cargando, con error o fuera de una empresa, `false`. La
/// autoridad es el backend; un boton que termina en 403 es peor que no
/// mostrarlo.

final class CompanyCanFamily extends $Family
    with $FunctionalFamilyOverride<bool, CompanyAction> {
  CompanyCanFamily._()
    : super(
        retry: null,
        name: r'companyCanProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `true` si la persona puede hacer [action] en la empresa activa.
  ///
  /// Falla cerrado: cargando, con error o fuera de una empresa, `false`. La
  /// autoridad es el backend; un boton que termina en 403 es peor que no
  /// mostrarlo.

  CompanyCanProvider call(CompanyAction action) =>
      CompanyCanProvider._(argument: action, from: this);

  @override
  String toString() => r'companyCanProvider';
}
