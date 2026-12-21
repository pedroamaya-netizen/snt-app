// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de Perfil.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo. Sin datos de demostracion salvo con `USE_FAKE_AUTH`.

@ProviderFor(profileRepository)
final profileRepositoryProvider = ProfileRepositoryProvider._();

/// Repositorio de Perfil.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo. Sin datos de demostracion salvo con `USE_FAKE_AUTH`.

final class ProfileRepositoryProvider
    extends
        $FunctionalProvider<
          ProfileRepository,
          ProfileRepository,
          ProfileRepository
        >
    with $Provider<ProfileRepository> {
  /// Repositorio de Perfil.
  ///
  /// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
  /// nuevo. Sin datos de demostracion salvo con `USE_FAKE_AUTH`.
  ProfileRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProfileRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProfileRepository create(Ref ref) {
    return profileRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileRepository>(value),
    );
  }
}

String _$profileRepositoryHash() => r'e63e96f9f6086754a8889f70089ca7c4d1db42e3';

/// Lectura y escritura del domicilio fiscal desde Perfil.
///
/// Es el de la ficha (`addresses/me`), que con `USE_FAKE_AUTH` ya es la demo.
/// Nunca cae en la demo con un backend real: mostraria un domicilio ajeno
/// como si fuera el del contribuyente.

@ProviderFor(profileAddressRepository)
final profileAddressRepositoryProvider = ProfileAddressRepositoryProvider._();

/// Lectura y escritura del domicilio fiscal desde Perfil.
///
/// Es el de la ficha (`addresses/me`), que con `USE_FAKE_AUTH` ya es la demo.
/// Nunca cae en la demo con un backend real: mostraria un domicilio ajeno
/// como si fuera el del contribuyente.

final class ProfileAddressRepositoryProvider
    extends
        $FunctionalProvider<
          TaxpayerUpdateRepository,
          TaxpayerUpdateRepository,
          TaxpayerUpdateRepository
        >
    with $Provider<TaxpayerUpdateRepository> {
  /// Lectura y escritura del domicilio fiscal desde Perfil.
  ///
  /// Es el de la ficha (`addresses/me`), que con `USE_FAKE_AUTH` ya es la demo.
  /// Nunca cae en la demo con un backend real: mostraria un domicilio ajeno
  /// como si fuera el del contribuyente.
  ProfileAddressRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileAddressRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileAddressRepositoryHash();

  @$internal
  @override
  $ProviderElement<TaxpayerUpdateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TaxpayerUpdateRepository create(Ref ref) {
    return profileAddressRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaxpayerUpdateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaxpayerUpdateRepository>(value),
    );
  }
}

String _$profileAddressRepositoryHash() =>
    r'0469198415ea87f1496222f78dc4664ba3aec6fd';

/// Otras direcciones del contribuyente de la sesion (B-30): las que no son
/// el domicilio fiscal.
///
/// Con `USE_FAKE_AUTH` responde la demo en memoria: el token falso no existe
/// en dev. La constante va primero para que el binario de release no la
/// retenga.

@ProviderFor(otherAddressesRepository)
final otherAddressesRepositoryProvider = OtherAddressesRepositoryProvider._();

/// Otras direcciones del contribuyente de la sesion (B-30): las que no son
/// el domicilio fiscal.
///
/// Con `USE_FAKE_AUTH` responde la demo en memoria: el token falso no existe
/// en dev. La constante va primero para que el binario de release no la
/// retenga.

final class OtherAddressesRepositoryProvider
    extends
        $FunctionalProvider<
          OtherAddressesRepository,
          OtherAddressesRepository,
          OtherAddressesRepository
        >
    with $Provider<OtherAddressesRepository> {
  /// Otras direcciones del contribuyente de la sesion (B-30): las que no son
  /// el domicilio fiscal.
  ///
  /// Con `USE_FAKE_AUTH` responde la demo en memoria: el token falso no existe
  /// en dev. La constante va primero para que el binario de release no la
  /// retenga.
  OtherAddressesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'otherAddressesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$otherAddressesRepositoryHash();

  @$internal
  @override
  $ProviderElement<OtherAddressesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OtherAddressesRepository create(Ref ref) {
    return otherAddressesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OtherAddressesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OtherAddressesRepository>(value),
    );
  }
}

String _$otherAddressesRepositoryHash() =>
    r'd96eea7456fc93a2096d0e275afb98e1e45bef53';

/// Cambio de clave con la clave actual (`PUT /api/user/password`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.

@ProviderFor(passwordChangeRepository)
final passwordChangeRepositoryProvider = PasswordChangeRepositoryProvider._();

/// Cambio de clave con la clave actual (`PUT /api/user/password`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.

final class PasswordChangeRepositoryProvider
    extends
        $FunctionalProvider<
          PasswordChangeRepository,
          PasswordChangeRepository,
          PasswordChangeRepository
        >
    with $Provider<PasswordChangeRepository> {
  /// Cambio de clave con la clave actual (`PUT /api/user/password`).
  ///
  /// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
  PasswordChangeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'passwordChangeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordChangeRepositoryHash();

  @$internal
  @override
  $ProviderElement<PasswordChangeRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PasswordChangeRepository create(Ref ref) {
    return passwordChangeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PasswordChangeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PasswordChangeRepository>(value),
    );
  }
}

String _$passwordChangeRepositoryHash() =>
    r'574b80b4396f0876a653136ac79dc09610cd6629';

/// Cambio de correo y telefono principal con codigo al dato nuevo
/// (`/api/user/contact-change/*`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.

@ProviderFor(contactChangeRepository)
final contactChangeRepositoryProvider = ContactChangeRepositoryProvider._();

/// Cambio de correo y telefono principal con codigo al dato nuevo
/// (`/api/user/contact-change/*`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.

final class ContactChangeRepositoryProvider
    extends
        $FunctionalProvider<
          ContactChangeRepository,
          ContactChangeRepository,
          ContactChangeRepository
        >
    with $Provider<ContactChangeRepository> {
  /// Cambio de correo y telefono principal con codigo al dato nuevo
  /// (`/api/user/contact-change/*`).
  ///
  /// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
  ContactChangeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contactChangeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contactChangeRepositoryHash();

  @$internal
  @override
  $ProviderElement<ContactChangeRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ContactChangeRepository create(Ref ref) {
    return contactChangeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContactChangeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContactChangeRepository>(value),
    );
  }
}

String _$contactChangeRepositoryHash() =>
    r'3c38044a608326a61933260a6e814e45d683878e';

/// Sesiones activas y avisos de dispositivo nuevo (`/api/auth/sessions*`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.

@ProviderFor(activeSessionsRepository)
final activeSessionsRepositoryProvider = ActiveSessionsRepositoryProvider._();

/// Sesiones activas y avisos de dispositivo nuevo (`/api/auth/sessions*`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.

final class ActiveSessionsRepositoryProvider
    extends
        $FunctionalProvider<
          ActiveSessionsRepository,
          ActiveSessionsRepository,
          ActiveSessionsRepository
        >
    with $Provider<ActiveSessionsRepository> {
  /// Sesiones activas y avisos de dispositivo nuevo (`/api/auth/sessions*`).
  ///
  /// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
  ActiveSessionsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeSessionsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeSessionsRepositoryHash();

  @$internal
  @override
  $ProviderElement<ActiveSessionsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActiveSessionsRepository create(Ref ref) {
    return activeSessionsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActiveSessionsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActiveSessionsRepository>(value),
    );
  }
}

String _$activeSessionsRepositoryHash() =>
    r'61586086fe5a9a18e2394e311eb0151b847f9fc0';
