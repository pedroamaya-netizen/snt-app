// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Identidad digital de quien inicio sesion.
///
/// **No observa `activeProfileProvider`**, a diferencia de la Cartelera y el
/// Wallet: Perfil habla de la persona, y cambiar a una empresa no cambia quien
/// sos. Recargarlo al conmutar de perfil seria una consulta inutil y un
/// parpadeo sin motivo.

@ProviderFor(ProfileNotifier)
final profileProvider = ProfileNotifierProvider._();

/// Identidad digital de quien inicio sesion.
///
/// **No observa `activeProfileProvider`**, a diferencia de la Cartelera y el
/// Wallet: Perfil habla de la persona, y cambiar a una empresa no cambia quien
/// sos. Recargarlo al conmutar de perfil seria una consulta inutil y un
/// parpadeo sin motivo.
final class ProfileNotifierProvider
    extends $AsyncNotifierProvider<ProfileNotifier, UserProfile> {
  /// Identidad digital de quien inicio sesion.
  ///
  /// **No observa `activeProfileProvider`**, a diferencia de la Cartelera y el
  /// Wallet: Perfil habla de la persona, y cambiar a una empresa no cambia quien
  /// sos. Recargarlo al conmutar de perfil seria una consulta inutil y un
  /// parpadeo sin motivo.
  ProfileNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'profileProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileNotifierHash();

  @$internal
  @override
  ProfileNotifier create() => ProfileNotifier();
}

String _$profileNotifierHash() => r'01327b1dc44dc8b01dfed4c2d1cf077d1edf5447';

/// Identidad digital de quien inicio sesion.
///
/// **No observa `activeProfileProvider`**, a diferencia de la Cartelera y el
/// Wallet: Perfil habla de la persona, y cambiar a una empresa no cambia quien
/// sos. Recargarlo al conmutar de perfil seria una consulta inutil y un
/// parpadeo sin motivo.

abstract class _$ProfileNotifier extends $AsyncNotifier<UserProfile> {
  FutureOr<UserProfile> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<UserProfile>, UserProfile>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<UserProfile>, UserProfile>,
              AsyncValue<UserProfile>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Correo y telefono principal tal como los ve el servicio de cambio
/// (`GET /api/user/contact/me`).
///
/// Editar perfil los muestra de aca y no de `profile/me`: el telefono de
/// `profile/me` es el del domicilio fiscal, que puede ser un fijo o no ser el
/// destino de los SMS. `null` si la lectura falla; la pantalla cae entonces a
/// [profileProvider].

@ProviderFor(accountContact)
final accountContactProvider = AccountContactProvider._();

/// Correo y telefono principal tal como los ve el servicio de cambio
/// (`GET /api/user/contact/me`).
///
/// Editar perfil los muestra de aca y no de `profile/me`: el telefono de
/// `profile/me` es el del domicilio fiscal, que puede ser un fijo o no ser el
/// destino de los SMS. `null` si la lectura falla; la pantalla cae entonces a
/// [profileProvider].

final class AccountContactProvider
    extends
        $FunctionalProvider<
          AsyncValue<AccountContact?>,
          AccountContact?,
          FutureOr<AccountContact?>
        >
    with $FutureModifier<AccountContact?>, $FutureProvider<AccountContact?> {
  /// Correo y telefono principal tal como los ve el servicio de cambio
  /// (`GET /api/user/contact/me`).
  ///
  /// Editar perfil los muestra de aca y no de `profile/me`: el telefono de
  /// `profile/me` es el del domicilio fiscal, que puede ser un fijo o no ser el
  /// destino de los SMS. `null` si la lectura falla; la pantalla cae entonces a
  /// [profileProvider].
  AccountContactProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'accountContactProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountContactHash();

  @$internal
  @override
  $FutureProviderElement<AccountContact?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AccountContact?> create(Ref ref) {
    return accountContact(ref);
  }
}

String _$accountContactHash() => r'367d532434bcd5d956179d91604523299402246e';

/// Que datos de contacto estan en su ventana de 48 h
/// (`GET /api/user/contact-change/availability`).
///
/// No es `keepAlive`: se vuelve a pedir cada vez que se abre Editar perfil,
/// porque la ventana vence sola. Si falla se supone todo abierto
/// ([ContactChangeAvailability.open]): es orientativa, y el guardado responde
/// el 409 con la fecha si la ventana estaba abierta.

@ProviderFor(contactChangeAvailability)
final contactChangeAvailabilityProvider = ContactChangeAvailabilityProvider._();

/// Que datos de contacto estan en su ventana de 48 h
/// (`GET /api/user/contact-change/availability`).
///
/// No es `keepAlive`: se vuelve a pedir cada vez que se abre Editar perfil,
/// porque la ventana vence sola. Si falla se supone todo abierto
/// ([ContactChangeAvailability.open]): es orientativa, y el guardado responde
/// el 409 con la fecha si la ventana estaba abierta.

final class ContactChangeAvailabilityProvider
    extends
        $FunctionalProvider<
          AsyncValue<ContactChangeAvailability>,
          ContactChangeAvailability,
          FutureOr<ContactChangeAvailability>
        >
    with
        $FutureModifier<ContactChangeAvailability>,
        $FutureProvider<ContactChangeAvailability> {
  /// Que datos de contacto estan en su ventana de 48 h
  /// (`GET /api/user/contact-change/availability`).
  ///
  /// No es `keepAlive`: se vuelve a pedir cada vez que se abre Editar perfil,
  /// porque la ventana vence sola. Si falla se supone todo abierto
  /// ([ContactChangeAvailability.open]): es orientativa, y el guardado responde
  /// el 409 con la fecha si la ventana estaba abierta.
  ContactChangeAvailabilityProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'contactChangeAvailabilityProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contactChangeAvailabilityHash();

  @$internal
  @override
  $FutureProviderElement<ContactChangeAvailability> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ContactChangeAvailability> create(Ref ref) {
    return contactChangeAvailability(ref);
  }
}

String _$contactChangeAvailabilityHash() =>
    r'1fa4511cf0e314dbeb1ad32eb7615a5081782631';

/// Cuando se cambio la clave por ultima vez (`GET /api/user/security`), para
/// «Última vez» en Perfil. `null` si nunca se cambio o si la lectura falla:
/// la fila sale sin el dato. Se invalida al cambiar la clave.

@ProviderFor(passwordChangedAt)
final passwordChangedAtProvider = PasswordChangedAtProvider._();

/// Cuando se cambio la clave por ultima vez (`GET /api/user/security`), para
/// «Última vez» en Perfil. `null` si nunca se cambio o si la lectura falla:
/// la fila sale sin el dato. Se invalida al cambiar la clave.

final class PasswordChangedAtProvider
    extends
        $FunctionalProvider<
          AsyncValue<DateTime?>,
          DateTime?,
          FutureOr<DateTime?>
        >
    with $FutureModifier<DateTime?>, $FutureProvider<DateTime?> {
  /// Cuando se cambio la clave por ultima vez (`GET /api/user/security`), para
  /// «Última vez» en Perfil. `null` si nunca se cambio o si la lectura falla:
  /// la fila sale sin el dato. Se invalida al cambiar la clave.
  PasswordChangedAtProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'passwordChangedAtProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordChangedAtHash();

  @$internal
  @override
  $FutureProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DateTime?> create(Ref ref) {
    return passwordChangedAt(ref);
  }
}

String _$passwordChangedAtHash() => r'c50e96c0d409eda62c7b2b0e8eb635f1f1f06be4';

/// Biometria de la cuenta en este telefono. Es **real**: sale de
/// [BiometricSignin.status], que cruza la llave y el registro locales con el
/// equipo que el backend tiene registrado.
///
/// Con sesion de empresa no se consulta al backend (responde 403
/// `BIOMETRIC_SWITCHED_SESSION`): manda lo local.

@ProviderFor(BiometricAccessNotifier)
final biometricAccessProvider = BiometricAccessNotifierProvider._();

/// Biometria de la cuenta en este telefono. Es **real**: sale de
/// [BiometricSignin.status], que cruza la llave y el registro locales con el
/// equipo que el backend tiene registrado.
///
/// Con sesion de empresa no se consulta al backend (responde 403
/// `BIOMETRIC_SWITCHED_SESSION`): manda lo local.
final class BiometricAccessNotifierProvider
    extends
        $AsyncNotifierProvider<BiometricAccessNotifier, BiometricDeviceStatus> {
  /// Biometria de la cuenta en este telefono. Es **real**: sale de
  /// [BiometricSignin.status], que cruza la llave y el registro locales con el
  /// equipo que el backend tiene registrado.
  ///
  /// Con sesion de empresa no se consulta al backend (responde 403
  /// `BIOMETRIC_SWITCHED_SESSION`): manda lo local.
  BiometricAccessNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'biometricAccessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricAccessNotifierHash();

  @$internal
  @override
  BiometricAccessNotifier create() => BiometricAccessNotifier();
}

String _$biometricAccessNotifierHash() =>
    r'1290761ac1205992093a053ae2818e5b9742e7a1';

/// Biometria de la cuenta en este telefono. Es **real**: sale de
/// [BiometricSignin.status], que cruza la llave y el registro locales con el
/// equipo que el backend tiene registrado.
///
/// Con sesion de empresa no se consulta al backend (responde 403
/// `BIOMETRIC_SWITCHED_SESSION`): manda lo local.

abstract class _$BiometricAccessNotifier
    extends $AsyncNotifier<BiometricDeviceStatus> {
  FutureOr<BiometricDeviceStatus> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<BiometricDeviceStatus>, BiometricDeviceStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<BiometricDeviceStatus>,
                BiometricDeviceStatus
              >,
              AsyncValue<BiometricDeviceStatus>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Empresas vinculadas al perfil personal.

@ProviderFor(LinkedCompaniesNotifier)
final linkedCompaniesProvider = LinkedCompaniesNotifierProvider._();

/// Empresas vinculadas al perfil personal.
final class LinkedCompaniesNotifierProvider
    extends
        $AsyncNotifierProvider<
          LinkedCompaniesNotifier,
          List<LinkedCompanyDetail>
        > {
  /// Empresas vinculadas al perfil personal.
  LinkedCompaniesNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'linkedCompaniesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$linkedCompaniesNotifierHash();

  @$internal
  @override
  LinkedCompaniesNotifier create() => LinkedCompaniesNotifier();
}

String _$linkedCompaniesNotifierHash() =>
    r'7b4af626ab6734493c537f8e4b001e1da68d4b69';

/// Empresas vinculadas al perfil personal.

abstract class _$LinkedCompaniesNotifier
    extends $AsyncNotifier<List<LinkedCompanyDetail>> {
  FutureOr<List<LinkedCompanyDetail>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<LinkedCompanyDetail>>,
              List<LinkedCompanyDetail>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<LinkedCompanyDetail>>,
                List<LinkedCompanyDetail>
              >,
              AsyncValue<List<LinkedCompanyDetail>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Desde cuando la persona esta en cada empresa (`relationships/me`), para
/// el «Desde» de la ficha. Por RIF sin guiones.

@ProviderFor(companiesSince)
final companiesSinceProvider = CompaniesSinceProvider._();

/// Desde cuando la persona esta en cada empresa (`relationships/me`), para
/// el «Desde» de la ficha. Por RIF sin guiones.

final class CompaniesSinceProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, DateTime>>,
          Map<String, DateTime>,
          FutureOr<Map<String, DateTime>>
        >
    with
        $FutureModifier<Map<String, DateTime>>,
        $FutureProvider<Map<String, DateTime>> {
  /// Desde cuando la persona esta en cada empresa (`relationships/me`), para
  /// el «Desde» de la ficha. Por RIF sin guiones.
  CompaniesSinceProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'companiesSinceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companiesSinceHash();

  @$internal
  @override
  $FutureProviderElement<Map<String, DateTime>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, DateTime>> create(Ref ref) {
    return companiesSince(ref);
  }
}

String _$companiesSinceHash() => r'6e33cb0069b549985ed84cde1922b71c190dd0af';

/// Domicilio fiscal completo de quien inicio sesion, para la ficha y para
/// precargar el formulario de edicion.
///
/// Sale de `GET /api/taxpayers/addresses/me` y no de [ProfileNotifier]:
/// `profile/me` no trae el punto de referencia ni los codigos de tipo que el
/// formulario necesita para dejar elegido lo que ya estaba. `null` es "el
/// padron no tiene domicilio fiscal", no un error.

@ProviderFor(FiscalAddressNotifier)
final fiscalAddressProvider = FiscalAddressNotifierProvider._();

/// Domicilio fiscal completo de quien inicio sesion, para la ficha y para
/// precargar el formulario de edicion.
///
/// Sale de `GET /api/taxpayers/addresses/me` y no de [ProfileNotifier]:
/// `profile/me` no trae el punto de referencia ni los codigos de tipo que el
/// formulario necesita para dejar elegido lo que ya estaba. `null` es "el
/// padron no tiene domicilio fiscal", no un error.
final class FiscalAddressNotifierProvider
    extends $AsyncNotifierProvider<FiscalAddressNotifier, FiscalAddress?> {
  /// Domicilio fiscal completo de quien inicio sesion, para la ficha y para
  /// precargar el formulario de edicion.
  ///
  /// Sale de `GET /api/taxpayers/addresses/me` y no de [ProfileNotifier]:
  /// `profile/me` no trae el punto de referencia ni los codigos de tipo que el
  /// formulario necesita para dejar elegido lo que ya estaba. `null` es "el
  /// padron no tiene domicilio fiscal", no un error.
  FiscalAddressNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'fiscalAddressProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fiscalAddressNotifierHash();

  @$internal
  @override
  FiscalAddressNotifier create() => FiscalAddressNotifier();
}

String _$fiscalAddressNotifierHash() =>
    r'69d527fa401f7acf1d78050829994145624f0b68';

/// Domicilio fiscal completo de quien inicio sesion, para la ficha y para
/// precargar el formulario de edicion.
///
/// Sale de `GET /api/taxpayers/addresses/me` y no de [ProfileNotifier]:
/// `profile/me` no trae el punto de referencia ni los codigos de tipo que el
/// formulario necesita para dejar elegido lo que ya estaba. `null` es "el
/// padron no tiene domicilio fiscal", no un error.

abstract class _$FiscalAddressNotifier extends $AsyncNotifier<FiscalAddress?> {
  FutureOr<FiscalAddress?> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FiscalAddress?>, FiscalAddress?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FiscalAddress?>, FiscalAddress?>,
              AsyncValue<FiscalAddress?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
