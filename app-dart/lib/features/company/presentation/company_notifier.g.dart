// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Empresa a la que pertenecen los accesos simulados.
///
/// Esos almacenes van por empresa y no por sesion: un cambio de empresa no
/// pasa por `unauthenticated`, y todas reciben la misma plantilla con los
/// mismos ids.

@ProviderFor(companyScope)
final companyScopeProvider = CompanyScopeProvider._();

/// Empresa a la que pertenecen los accesos simulados.
///
/// Esos almacenes van por empresa y no por sesion: un cambio de empresa no
/// pasa por `unauthenticated`, y todas reciben la misma plantilla con los
/// mismos ids.

final class CompanyScopeProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// Empresa a la que pertenecen los accesos simulados.
  ///
  /// Esos almacenes van por empresa y no por sesion: un cambio de empresa no
  /// pasa por `unauthenticated`, y todas reciben la misma plantilla con los
  /// mismos ids.
  CompanyScopeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyScopeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyScopeHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return companyScope(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$companyScopeHash() => r'bea1e1c7b3e41aa01eed4a439bd8c58034443276';

/// Los accesos de la empresa [rif], leidos del repositorio de personas.
///
/// Cada operacion pasa por el repositorio (aprobar, rechazar, revocar,
/// invitar y, desde el MR 2 de T1, cambiar el cargo o la marca de
/// administrador) y recarga al terminar. Lo simulado del repositorio de
/// demo se borra al cerrar la sesion.

@ProviderFor(CompanyAccessNotifier)
final companyAccessProvider = CompanyAccessNotifierFamily._();

/// Los accesos de la empresa [rif], leidos del repositorio de personas.
///
/// Cada operacion pasa por el repositorio (aprobar, rechazar, revocar,
/// invitar y, desde el MR 2 de T1, cambiar el cargo o la marca de
/// administrador) y recarga al terminar. Lo simulado del repositorio de
/// demo se borra al cerrar la sesion.
final class CompanyAccessNotifierProvider
    extends $AsyncNotifierProvider<CompanyAccessNotifier, CompanyAccess> {
  /// Los accesos de la empresa [rif], leidos del repositorio de personas.
  ///
  /// Cada operacion pasa por el repositorio (aprobar, rechazar, revocar,
  /// invitar y, desde el MR 2 de T1, cambiar el cargo o la marca de
  /// administrador) y recarga al terminar. Lo simulado del repositorio de
  /// demo se borra al cerrar la sesion.
  CompanyAccessNotifierProvider._({
    required CompanyAccessNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'companyAccessProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$companyAccessNotifierHash();

  @override
  String toString() {
    return r'companyAccessProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CompanyAccessNotifier create() => CompanyAccessNotifier();

  @override
  bool operator ==(Object other) {
    return other is CompanyAccessNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$companyAccessNotifierHash() =>
    r'af94a15ed743f28e85e3f65ec9caf9d3d684af2d';

/// Los accesos de la empresa [rif], leidos del repositorio de personas.
///
/// Cada operacion pasa por el repositorio (aprobar, rechazar, revocar,
/// invitar y, desde el MR 2 de T1, cambiar el cargo o la marca de
/// administrador) y recarga al terminar. Lo simulado del repositorio de
/// demo se borra al cerrar la sesion.

final class CompanyAccessNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          CompanyAccessNotifier,
          AsyncValue<CompanyAccess>,
          CompanyAccess,
          FutureOr<CompanyAccess>,
          String
        > {
  CompanyAccessNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'companyAccessProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Los accesos de la empresa [rif], leidos del repositorio de personas.
  ///
  /// Cada operacion pasa por el repositorio (aprobar, rechazar, revocar,
  /// invitar y, desde el MR 2 de T1, cambiar el cargo o la marca de
  /// administrador) y recarga al terminar. Lo simulado del repositorio de
  /// demo se borra al cerrar la sesion.

  CompanyAccessNotifierProvider call(String rif) =>
      CompanyAccessNotifierProvider._(argument: rif, from: this);

  @override
  String toString() => r'companyAccessProvider';
}

/// Los accesos de la empresa [rif], leidos del repositorio de personas.
///
/// Cada operacion pasa por el repositorio (aprobar, rechazar, revocar,
/// invitar y, desde el MR 2 de T1, cambiar el cargo o la marca de
/// administrador) y recarga al terminar. Lo simulado del repositorio de
/// demo se borra al cerrar la sesion.

abstract class _$CompanyAccessNotifier extends $AsyncNotifier<CompanyAccess> {
  late final _$args = ref.$arg as String;
  String get rif => _$args;

  FutureOr<CompanyAccess> build(String rif);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<CompanyAccess>, CompanyAccess>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<CompanyAccess>, CompanyAccess>,
              AsyncValue<CompanyAccess>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// Personas y solicitudes de la empresa. Simulado con `USE_FAKE_AUTH`; en
/// cualquier otro caso lee la API de relaciones.

@ProviderFor(companyPeopleRepository)
final companyPeopleRepositoryProvider = CompanyPeopleRepositoryProvider._();

/// Personas y solicitudes de la empresa. Simulado con `USE_FAKE_AUTH`; en
/// cualquier otro caso lee la API de relaciones.

final class CompanyPeopleRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyPeopleRepository,
          CompanyPeopleRepository,
          CompanyPeopleRepository
        >
    with $Provider<CompanyPeopleRepository> {
  /// Personas y solicitudes de la empresa. Simulado con `USE_FAKE_AUTH`; en
  /// cualquier otro caso lee la API de relaciones.
  CompanyPeopleRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyPeopleRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyPeopleRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyPeopleRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyPeopleRepository create(Ref ref) {
    return companyPeopleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyPeopleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyPeopleRepository>(value),
    );
  }
}

String _$companyPeopleRepositoryHash() =>
    r'9a18ca0a4d5a564c98676655b3ed47536840c202';

/// «Vincular otra empresa»: real fuera de `USE_FAKE_AUTH`.

@ProviderFor(companyLinkRepository)
final companyLinkRepositoryProvider = CompanyLinkRepositoryProvider._();

/// «Vincular otra empresa»: real fuera de `USE_FAKE_AUTH`.

final class CompanyLinkRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyLinkRepository,
          CompanyLinkRepository,
          CompanyLinkRepository
        >
    with $Provider<CompanyLinkRepository> {
  /// «Vincular otra empresa»: real fuera de `USE_FAKE_AUTH`.
  CompanyLinkRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyLinkRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyLinkRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyLinkRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyLinkRepository create(Ref ref) {
    return companyLinkRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyLinkRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyLinkRepository>(value),
    );
  }
}

String _$companyLinkRepositoryHash() =>
    r'4b585eb318b86e20bd75ea737ec180d755a1d93a';

/// Cargos que se pueden pedir en «Vincular otra empresa». Un fallo muestra
/// Reintentar.

@ProviderFor(companyLinkRoles)
final companyLinkRolesProvider = CompanyLinkRolesProvider._();

/// Cargos que se pueden pedir en «Vincular otra empresa». Un fallo muestra
/// Reintentar.

final class CompanyLinkRolesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RoleOption>>,
          List<RoleOption>,
          FutureOr<List<RoleOption>>
        >
    with $FutureModifier<List<RoleOption>>, $FutureProvider<List<RoleOption>> {
  /// Cargos que se pueden pedir en «Vincular otra empresa». Un fallo muestra
  /// Reintentar.
  CompanyLinkRolesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyLinkRolesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyLinkRolesHash();

  @$internal
  @override
  $FutureProviderElement<List<RoleOption>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RoleOption>> create(Ref ref) {
    return companyLinkRoles(ref);
  }
}

String _$companyLinkRolesHash() => r'ab391bfe10d7e1d8e9cbb04858aa06047da7e6c7';

/// Cargos que la empresa puede ofrecer al invitar:
/// `relationships/roles?purpose=INVITE` (02 a 09 desde el 2026-11-26, con el
/// 06 propuesto y el resumen de cada uno). Se pide al abrir Invitar usuario;
/// un fallo muestra Reintentar.

@ProviderFor(companyInvitableRoles)
final companyInvitableRolesProvider = CompanyInvitableRolesProvider._();

/// Cargos que la empresa puede ofrecer al invitar:
/// `relationships/roles?purpose=INVITE` (02 a 09 desde el 2026-11-26, con el
/// 06 propuesto y el resumen de cada uno). Se pide al abrir Invitar usuario;
/// un fallo muestra Reintentar.

final class CompanyInvitableRolesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RoleOption>>,
          List<RoleOption>,
          FutureOr<List<RoleOption>>
        >
    with $FutureModifier<List<RoleOption>>, $FutureProvider<List<RoleOption>> {
  /// Cargos que la empresa puede ofrecer al invitar:
  /// `relationships/roles?purpose=INVITE` (02 a 09 desde el 2026-11-26, con el
  /// 06 propuesto y el resumen de cada uno). Se pide al abrir Invitar usuario;
  /// un fallo muestra Reintentar.
  CompanyInvitableRolesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyInvitableRolesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyInvitableRolesHash();

  @$internal
  @override
  $FutureProviderElement<List<RoleOption>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RoleOption>> create(Ref ref) {
    return companyInvitableRoles(ref);
  }
}

String _$companyInvitableRolesHash() =>
    r'84a0682660325329ef81a462db723b1ce2c38366';

/// Representante legal, socios, directivos y autorizados. Simulado con
/// `USE_FAKE_AUTH`; si no, sale de `profile/me` de la empresa.

@ProviderFor(companyRelationsRepository)
final companyRelationsRepositoryProvider =
    CompanyRelationsRepositoryProvider._();

/// Representante legal, socios, directivos y autorizados. Simulado con
/// `USE_FAKE_AUTH`; si no, sale de `profile/me` de la empresa.

final class CompanyRelationsRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyRelationsRepository,
          CompanyRelationsRepository,
          CompanyRelationsRepository
        >
    with $Provider<CompanyRelationsRepository> {
  /// Representante legal, socios, directivos y autorizados. Simulado con
  /// `USE_FAKE_AUTH`; si no, sale de `profile/me` de la empresa.
  CompanyRelationsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyRelationsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyRelationsRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyRelationsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyRelationsRepository create(Ref ref) {
    return companyRelationsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyRelationsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyRelationsRepository>(value),
    );
  }
}

String _$companyRelationsRepositoryHash() =>
    r'14a5b5fd60049eea7172d9fbbcc06c34c7486694';

/// El representante legal de la empresa activa, para la pestaña
/// Representantes de «Accionistas y beneficiarios».
///
/// Observa la identidad de la sesion y la empresa activa: tras un
/// `signin-switch` vuelve a leer, y la cache del perfil ya se limpio sola.

@ProviderFor(companyRelations)
final companyRelationsProvider = CompanyRelationsProvider._();

/// El representante legal de la empresa activa, para la pestaña
/// Representantes de «Accionistas y beneficiarios».
///
/// Observa la identidad de la sesion y la empresa activa: tras un
/// `signin-switch` vuelve a leer, y la cache del perfil ya se limpio sola.

final class CompanyRelationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<CompanyRelations>,
          CompanyRelations,
          FutureOr<CompanyRelations>
        >
    with $FutureModifier<CompanyRelations>, $FutureProvider<CompanyRelations> {
  /// El representante legal de la empresa activa, para la pestaña
  /// Representantes de «Accionistas y beneficiarios».
  ///
  /// Observa la identidad de la sesion y la empresa activa: tras un
  /// `signin-switch` vuelve a leer, y la cache del perfil ya se limpio sola.
  CompanyRelationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyRelationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyRelationsHash();

  @$internal
  @override
  $FutureProviderElement<CompanyRelations> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CompanyRelations> create(Ref ref) {
    return companyRelations(ref);
  }
}

String _$companyRelationsHash() => r'6518b6c8070e9c40152c1ca591239ac69e77123d';

/// Accionistas del SAREN: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.

@ProviderFor(companyShareholdersRepository)
final companyShareholdersRepositoryProvider =
    CompanyShareholdersRepositoryProvider._();

/// Accionistas del SAREN: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.

final class CompanyShareholdersRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyShareholdersRepository,
          CompanyShareholdersRepository,
          CompanyShareholdersRepository
        >
    with $Provider<CompanyShareholdersRepository> {
  /// Accionistas del SAREN: la API, o el ejemplo de la guia con
  /// `USE_FAKE_AUTH`.
  CompanyShareholdersRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyShareholdersRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyShareholdersRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyShareholdersRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyShareholdersRepository create(Ref ref) {
    return companyShareholdersRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyShareholdersRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyShareholdersRepository>(
        value,
      ),
    );
  }
}

String _$companyShareholdersRepositoryHash() =>
    r'5297cb12815d962ddb66d7419436510c0a420d4d';

/// Las personas vinculadas a la empresa activa en el SAREN, para la pestaña
/// Accionistas (T4, 2026-12-07).
///
/// Observa la identidad y la empresa activa: tras un `signin-switch` vuelve
/// a pedir. Sin `keepAlive` ni reintento automatico; la pantalla ofrece
/// «Reintentar».

@ProviderFor(companyShareholders)
final companyShareholdersProvider = CompanyShareholdersProvider._();

/// Las personas vinculadas a la empresa activa en el SAREN, para la pestaña
/// Accionistas (T4, 2026-12-07).
///
/// Observa la identidad y la empresa activa: tras un `signin-switch` vuelve
/// a pedir. Sin `keepAlive` ni reintento automatico; la pantalla ofrece
/// «Reintentar».

final class CompanyShareholdersProvider
    extends
        $FunctionalProvider<
          AsyncValue<CompanyShareholders>,
          CompanyShareholders,
          FutureOr<CompanyShareholders>
        >
    with
        $FutureModifier<CompanyShareholders>,
        $FutureProvider<CompanyShareholders> {
  /// Las personas vinculadas a la empresa activa en el SAREN, para la pestaña
  /// Accionistas (T4, 2026-12-07).
  ///
  /// Observa la identidad y la empresa activa: tras un `signin-switch` vuelve
  /// a pedir. Sin `keepAlive` ni reintento automatico; la pantalla ofrece
  /// «Reintentar».
  CompanyShareholdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyShareholdersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyShareholdersHash();

  @$internal
  @override
  $FutureProviderElement<CompanyShareholders> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CompanyShareholders> create(Ref ref) {
    return companyShareholders(ref);
  }
}

String _$companyShareholdersHash() =>
    r'5df1b512ef82dd7d3bac2adcba1f314ffbf1974b';

/// Repositorio de la empresa: la de la sesion, sin datos de demostracion; la
/// plantilla del prototipo solo con `USE_FAKE_AUTH`.

@ProviderFor(companyRepository)
final companyRepositoryProvider = CompanyRepositoryProvider._();

/// Repositorio de la empresa: la de la sesion, sin datos de demostracion; la
/// plantilla del prototipo solo con `USE_FAKE_AUTH`.

final class CompanyRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyRepository,
          CompanyRepository,
          CompanyRepository
        >
    with $Provider<CompanyRepository> {
  /// Repositorio de la empresa: la de la sesion, sin datos de demostracion; la
  /// plantilla del prototipo solo con `USE_FAKE_AUTH`.
  CompanyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyRepository create(Ref ref) {
    return companyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyRepository>(value),
    );
  }
}

String _$companyRepositoryHash() => r'3a71778a5d7c2770b5be414296ae138b495cfb70';

/// El espacio de trabajo de la empresa activa.
///
/// **Observa `activeProfileProvider`.** Si el perfil activo es personal, lanza:
/// llegar aca sin una empresa seleccionada es un error de navegacion, no un
/// estado que la pantalla deba saber pintar. El router solo lleva a estas
/// pantallas desde el espacio de empresa.

@ProviderFor(CompanyWorkspaceNotifier)
final companyWorkspaceProvider = CompanyWorkspaceNotifierProvider._();

/// El espacio de trabajo de la empresa activa.
///
/// **Observa `activeProfileProvider`.** Si el perfil activo es personal, lanza:
/// llegar aca sin una empresa seleccionada es un error de navegacion, no un
/// estado que la pantalla deba saber pintar. El router solo lleva a estas
/// pantallas desde el espacio de empresa.
final class CompanyWorkspaceNotifierProvider
    extends $AsyncNotifierProvider<CompanyWorkspaceNotifier, CompanyWorkspace> {
  /// El espacio de trabajo de la empresa activa.
  ///
  /// **Observa `activeProfileProvider`.** Si el perfil activo es personal, lanza:
  /// llegar aca sin una empresa seleccionada es un error de navegacion, no un
  /// estado que la pantalla deba saber pintar. El router solo lleva a estas
  /// pantallas desde el espacio de empresa.
  CompanyWorkspaceNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyWorkspaceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyWorkspaceNotifierHash();

  @$internal
  @override
  CompanyWorkspaceNotifier create() => CompanyWorkspaceNotifier();
}

String _$companyWorkspaceNotifierHash() =>
    r'f672dc9aac655368d3f73bc166e6e8a4822f4ee5';

/// El espacio de trabajo de la empresa activa.
///
/// **Observa `activeProfileProvider`.** Si el perfil activo es personal, lanza:
/// llegar aca sin una empresa seleccionada es un error de navegacion, no un
/// estado que la pantalla deba saber pintar. El router solo lleva a estas
/// pantallas desde el espacio de empresa.

abstract class _$CompanyWorkspaceNotifier
    extends $AsyncNotifier<CompanyWorkspace> {
  FutureOr<CompanyWorkspace> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<CompanyWorkspace>, CompanyWorkspace>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<CompanyWorkspace>, CompanyWorkspace>,
              AsyncValue<CompanyWorkspace>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Establecimientos de la empresa: los reales de `addresses/me`, o los del
/// prototipo con `USE_FAKE_AUTH`.

@ProviderFor(establishmentsRepository)
final establishmentsRepositoryProvider = EstablishmentsRepositoryProvider._();

/// Establecimientos de la empresa: los reales de `addresses/me`, o los del
/// prototipo con `USE_FAKE_AUTH`.

final class EstablishmentsRepositoryProvider
    extends
        $FunctionalProvider<
          EstablishmentsRepository,
          EstablishmentsRepository,
          EstablishmentsRepository
        >
    with $Provider<EstablishmentsRepository> {
  /// Establecimientos de la empresa: los reales de `addresses/me`, o los del
  /// prototipo con `USE_FAKE_AUTH`.
  EstablishmentsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'establishmentsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$establishmentsRepositoryHash();

  @$internal
  @override
  $ProviderElement<EstablishmentsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  EstablishmentsRepository create(Ref ref) {
    return establishmentsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EstablishmentsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EstablishmentsRepository>(value),
    );
  }
}

String _$establishmentsRepositoryHash() =>
    r'069e0cf726bab693b7b63728fcb989fe15f21232';

/// La sede y las sucursales de la empresa de la sesion.
///
/// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
/// vuelven a pedir. Sin `keepAlive`: se piden al abrir la pantalla, porque
/// una sucursal recien agregada tiene que aparecer. Sin reintento
/// automatico; la pantalla ofrece «Reintentar».

@ProviderFor(EstablishmentsNotifier)
final establishmentsProvider = EstablishmentsNotifierProvider._();

/// La sede y las sucursales de la empresa de la sesion.
///
/// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
/// vuelven a pedir. Sin `keepAlive`: se piden al abrir la pantalla, porque
/// una sucursal recien agregada tiene que aparecer. Sin reintento
/// automatico; la pantalla ofrece «Reintentar».
final class EstablishmentsNotifierProvider
    extends
        $AsyncNotifierProvider<EstablishmentsNotifier, List<Establishment>> {
  /// La sede y las sucursales de la empresa de la sesion.
  ///
  /// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
  /// vuelven a pedir. Sin `keepAlive`: se piden al abrir la pantalla, porque
  /// una sucursal recien agregada tiene que aparecer. Sin reintento
  /// automatico; la pantalla ofrece «Reintentar».
  EstablishmentsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'establishmentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$establishmentsNotifierHash();

  @$internal
  @override
  EstablishmentsNotifier create() => EstablishmentsNotifier();
}

String _$establishmentsNotifierHash() =>
    r'ee32074a78cf552ca8bc7d10842bac7be57cc68c';

/// La sede y las sucursales de la empresa de la sesion.
///
/// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
/// vuelven a pedir. Sin `keepAlive`: se piden al abrir la pantalla, porque
/// una sucursal recien agregada tiene que aparecer. Sin reintento
/// automatico; la pantalla ofrece «Reintentar».

abstract class _$EstablishmentsNotifier
    extends $AsyncNotifier<List<Establishment>> {
  FutureOr<List<Establishment>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<Establishment>>, List<Establishment>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Establishment>>, List<Establishment>>,
              AsyncValue<List<Establishment>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Lo que le falta hacer a la empresa: la API de tareas, o el ejemplo de la
/// guia con `USE_FAKE_AUTH`.

@ProviderFor(companyTasksRepository)
final companyTasksRepositoryProvider = CompanyTasksRepositoryProvider._();

/// Lo que le falta hacer a la empresa: la API de tareas, o el ejemplo de la
/// guia con `USE_FAKE_AUTH`.

final class CompanyTasksRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyTasksRepository,
          CompanyTasksRepository,
          CompanyTasksRepository
        >
    with $Provider<CompanyTasksRepository> {
  /// Lo que le falta hacer a la empresa: la API de tareas, o el ejemplo de la
  /// guia con `USE_FAKE_AUTH`.
  CompanyTasksRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyTasksRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyTasksRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyTasksRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyTasksRepository create(Ref ref) {
    return companyTasksRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyTasksRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyTasksRepository>(value),
    );
  }
}

String _$companyTasksRepositoryHash() =>
    r'a77717917ca8e225c382c0a9b7a5c6c396fba084';

/// Lo que le falta hacer a la empresa de la sesion, para arriba de «Mis
/// tareas en esta empresa».
///
/// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
/// vuelve a pedir. Sin `keepAlive`, porque la respuesta es `no-store`: se
/// pide al abrir la pantalla. Sin reintento automatico: si falla (por
/// ejemplo, el 403 de quien no es la empresa ni su representante legal), la
/// pantalla simplemente no muestra la seccion.

@ProviderFor(companyChecklist)
final companyChecklistProvider = CompanyChecklistProvider._();

/// Lo que le falta hacer a la empresa de la sesion, para arriba de «Mis
/// tareas en esta empresa».
///
/// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
/// vuelve a pedir. Sin `keepAlive`, porque la respuesta es `no-store`: se
/// pide al abrir la pantalla. Sin reintento automatico: si falla (por
/// ejemplo, el 403 de quien no es la empresa ni su representante legal), la
/// pantalla simplemente no muestra la seccion.

final class CompanyChecklistProvider
    extends
        $FunctionalProvider<
          AsyncValue<CompanyChecklist>,
          CompanyChecklist,
          FutureOr<CompanyChecklist>
        >
    with $FutureModifier<CompanyChecklist>, $FutureProvider<CompanyChecklist> {
  /// Lo que le falta hacer a la empresa de la sesion, para arriba de «Mis
  /// tareas en esta empresa».
  ///
  /// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
  /// vuelve a pedir. Sin `keepAlive`, porque la respuesta es `no-store`: se
  /// pide al abrir la pantalla. Sin reintento automatico: si falla (por
  /// ejemplo, el 403 de quien no es la empresa ni su representante legal), la
  /// pantalla simplemente no muestra la seccion.
  CompanyChecklistProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyChecklistProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyChecklistHash();

  @$internal
  @override
  $FutureProviderElement<CompanyChecklist> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CompanyChecklist> create(Ref ref) {
    return companyChecklist(ref);
  }
}

String _$companyChecklistHash() => r'610cf91bb071fa41ac2f2c3ecd23c5233191f595';

/// El historial de actividad: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.

@ProviderFor(companyActivityRepository)
final companyActivityRepositoryProvider = CompanyActivityRepositoryProvider._();

/// El historial de actividad: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.

final class CompanyActivityRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyActivityRepository,
          CompanyActivityRepository,
          CompanyActivityRepository
        >
    with $Provider<CompanyActivityRepository> {
  /// El historial de actividad: la API, o el ejemplo de la guia con
  /// `USE_FAKE_AUTH`.
  CompanyActivityRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyActivityRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyActivityRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyActivityRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyActivityRepository create(Ref ref) {
    return companyActivityRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyActivityRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyActivityRepository>(value),
    );
  }
}

String _$companyActivityRepositoryHash() =>
    r'8872a26636b53a9bea37348da85805a3a2904f1d';

/// El expediente societario: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.

@ProviderFor(corporateRecordRepository)
final corporateRecordRepositoryProvider = CorporateRecordRepositoryProvider._();

/// El expediente societario: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.

final class CorporateRecordRepositoryProvider
    extends
        $FunctionalProvider<
          CorporateRecordRepository,
          CorporateRecordRepository,
          CorporateRecordRepository
        >
    with $Provider<CorporateRecordRepository> {
  /// El expediente societario: la API, o el ejemplo de la guia con
  /// `USE_FAKE_AUTH`.
  CorporateRecordRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'corporateRecordRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$corporateRecordRepositoryHash();

  @$internal
  @override
  $ProviderElement<CorporateRecordRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CorporateRecordRepository create(Ref ref) {
    return corporateRecordRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CorporateRecordRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CorporateRecordRepository>(value),
    );
  }
}

String _$corporateRecordRepositoryHash() =>
    r'98da0efadbffb631926ad0245b69bad6689b30c8';

/// «Expediente societario»: el de la empresa de la sesion.
///
/// **Observa la identidad**: tras `signin-switch` se vuelve a pedir, porque
/// la empresa sale del token. Sin `keepAlive`: se pide al abrir la pantalla.
/// Sin reintento automatico; la pantalla ofrece «Reintentar».

@ProviderFor(corporateRecord)
final corporateRecordProvider = CorporateRecordProvider._();

/// «Expediente societario»: el de la empresa de la sesion.
///
/// **Observa la identidad**: tras `signin-switch` se vuelve a pedir, porque
/// la empresa sale del token. Sin `keepAlive`: se pide al abrir la pantalla.
/// Sin reintento automatico; la pantalla ofrece «Reintentar».

final class CorporateRecordProvider
    extends
        $FunctionalProvider<
          AsyncValue<CorporateRecord>,
          CorporateRecord,
          FutureOr<CorporateRecord>
        >
    with $FutureModifier<CorporateRecord>, $FutureProvider<CorporateRecord> {
  /// «Expediente societario»: el de la empresa de la sesion.
  ///
  /// **Observa la identidad**: tras `signin-switch` se vuelve a pedir, porque
  /// la empresa sale del token. Sin `keepAlive`: se pide al abrir la pantalla.
  /// Sin reintento automatico; la pantalla ofrece «Reintentar».
  CorporateRecordProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'corporateRecordProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$corporateRecordHash();

  @$internal
  @override
  $FutureProviderElement<CorporateRecord> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CorporateRecord> create(Ref ref) {
    return corporateRecord(ref);
  }
}

String _$corporateRecordHash() => r'e7f8d780d89341c6fe2bab91ec6f5a99be9f91fe';

/// «Actividad y auditoría»: el historial de la empresa de la sesion, por
/// paginas.
///
/// **Observa la identidad**: tras `signin-switch` se vuelve a pedir desde la
/// primera pagina. Sin `keepAlive`: se pide al abrir la pantalla. Sin
/// reintento automatico; la pantalla ofrece «Reintentar».

@ProviderFor(CompanyActivityNotifier)
final companyActivityProvider = CompanyActivityNotifierProvider._();

/// «Actividad y auditoría»: el historial de la empresa de la sesion, por
/// paginas.
///
/// **Observa la identidad**: tras `signin-switch` se vuelve a pedir desde la
/// primera pagina. Sin `keepAlive`: se pide al abrir la pantalla. Sin
/// reintento automatico; la pantalla ofrece «Reintentar».
final class CompanyActivityNotifierProvider
    extends
        $AsyncNotifierProvider<CompanyActivityNotifier, CompanyActivityState> {
  /// «Actividad y auditoría»: el historial de la empresa de la sesion, por
  /// paginas.
  ///
  /// **Observa la identidad**: tras `signin-switch` se vuelve a pedir desde la
  /// primera pagina. Sin `keepAlive`: se pide al abrir la pantalla. Sin
  /// reintento automatico; la pantalla ofrece «Reintentar».
  CompanyActivityNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companyActivityProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyActivityNotifierHash();

  @$internal
  @override
  CompanyActivityNotifier create() => CompanyActivityNotifier();
}

String _$companyActivityNotifierHash() =>
    r'6f1563355191f4b0d8905b229240455cadf63b5d';

/// «Actividad y auditoría»: el historial de la empresa de la sesion, por
/// paginas.
///
/// **Observa la identidad**: tras `signin-switch` se vuelve a pedir desde la
/// primera pagina. Sin `keepAlive`: se pide al abrir la pantalla. Sin
/// reintento automatico; la pantalla ofrece «Reintentar».

abstract class _$CompanyActivityNotifier
    extends $AsyncNotifier<CompanyActivityState> {
  FutureOr<CompanyActivityState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<CompanyActivityState>, CompanyActivityState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<CompanyActivityState>,
                CompanyActivityState
              >,
              AsyncValue<CompanyActivityState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
