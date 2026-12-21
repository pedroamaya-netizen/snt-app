// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_company_role.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Rol simulado con el que se ve la empresa activa, **solo con
/// `USE_FAKE_AUTH`**.
///
/// Con sesion real lo que la persona puede hacer sale de
/// `/companies/me/session` (`companySessionProvider`); este rol solo arma la
/// sesion de la demo (`CompanySession.fromDemoRole`) y filtra sus tareas de
/// ejemplo (`CompanyWorkspace.tasksForRole`). Los tests lo cambian con
/// [select].
///
/// Observa el perfil activo: cambiar de empresa, o volver al perfil
/// personal, lo devuelve a administrador.

@ProviderFor(ActiveCompanyRole)
final activeCompanyRoleProvider = ActiveCompanyRoleProvider._();

/// Rol simulado con el que se ve la empresa activa, **solo con
/// `USE_FAKE_AUTH`**.
///
/// Con sesion real lo que la persona puede hacer sale de
/// `/companies/me/session` (`companySessionProvider`); este rol solo arma la
/// sesion de la demo (`CompanySession.fromDemoRole`) y filtra sus tareas de
/// ejemplo (`CompanyWorkspace.tasksForRole`). Los tests lo cambian con
/// [select].
///
/// Observa el perfil activo: cambiar de empresa, o volver al perfil
/// personal, lo devuelve a administrador.
final class ActiveCompanyRoleProvider
    extends $NotifierProvider<ActiveCompanyRole, CompanyRole> {
  /// Rol simulado con el que se ve la empresa activa, **solo con
  /// `USE_FAKE_AUTH`**.
  ///
  /// Con sesion real lo que la persona puede hacer sale de
  /// `/companies/me/session` (`companySessionProvider`); este rol solo arma la
  /// sesion de la demo (`CompanySession.fromDemoRole`) y filtra sus tareas de
  /// ejemplo (`CompanyWorkspace.tasksForRole`). Los tests lo cambian con
  /// [select].
  ///
  /// Observa el perfil activo: cambiar de empresa, o volver al perfil
  /// personal, lo devuelve a administrador.
  ActiveCompanyRoleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeCompanyRoleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeCompanyRoleHash();

  @$internal
  @override
  ActiveCompanyRole create() => ActiveCompanyRole();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyRole value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyRole>(value),
    );
  }
}

String _$activeCompanyRoleHash() => r'8468e16bb3314ab489f7422e59be205f8f8cb0d7';

/// Rol simulado con el que se ve la empresa activa, **solo con
/// `USE_FAKE_AUTH`**.
///
/// Con sesion real lo que la persona puede hacer sale de
/// `/companies/me/session` (`companySessionProvider`); este rol solo arma la
/// sesion de la demo (`CompanySession.fromDemoRole`) y filtra sus tareas de
/// ejemplo (`CompanyWorkspace.tasksForRole`). Los tests lo cambian con
/// [select].
///
/// Observa el perfil activo: cambiar de empresa, o volver al perfil
/// personal, lo devuelve a administrador.

abstract class _$ActiveCompanyRole extends $Notifier<CompanyRole> {
  CompanyRole build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<CompanyRole, CompanyRole>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CompanyRole, CompanyRole>,
              CompanyRole,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
