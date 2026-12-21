import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

part 'profile_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod. Mismo motivo que en el resto
/// de los notifiers que hacen I/O.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Identidad digital de quien inicio sesion.
///
/// **No observa `activeProfileProvider`**, a diferencia de la Cartelera y el
/// Wallet: Perfil habla de la persona, y cambiar a una empresa no cambia quien
/// sos. Recargarlo al conmutar de perfil seria una consulta inutil y un
/// parpadeo sin motivo.
@Riverpod(retry: _noAutoRetry)
class ProfileNotifier extends _$ProfileNotifier {
  /// Carga el perfil.
  @override
  Future<UserProfile> build() async {
    return switch (await ref.watch(profileRepositoryProvider).profile()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}

/// Correo y telefono principal tal como los ve el servicio de cambio
/// (`GET /api/user/contact/me`).
///
/// Editar perfil los muestra de aca y no de `profile/me`: el telefono de
/// `profile/me` es el del domicilio fiscal, que puede ser un fijo o no ser el
/// destino de los SMS. `null` si la lectura falla; la pantalla cae entonces a
/// [profileProvider].
@Riverpod(retry: _noAutoRetry)
Future<AccountContact?> accountContact(Ref ref) async =>
    switch (await ref.watch(contactChangeRepositoryProvider).contact()) {
      Success(:final value) => value,
      Error() => null,
    };

/// Que datos de contacto estan en su ventana de 48 h
/// (`GET /api/user/contact-change/availability`).
///
/// No es `keepAlive`: se vuelve a pedir cada vez que se abre Editar perfil,
/// porque la ventana vence sola. Si falla se supone todo abierto
/// ([ContactChangeAvailability.open]): es orientativa, y el guardado responde
/// el 409 con la fecha si la ventana estaba abierta.
@Riverpod(retry: _noAutoRetry)
Future<ContactChangeAvailability> contactChangeAvailability(Ref ref) async =>
    switch (await ref.watch(contactChangeRepositoryProvider).availability()) {
      Success(:final value) => value,
      Error() => ContactChangeAvailability.open,
    };

/// Cuando se cambio la clave por ultima vez (`GET /api/user/security`), para
/// «Última vez» en Perfil. `null` si nunca se cambio o si la lectura falla:
/// la fila sale sin el dato. Se invalida al cambiar la clave.
@Riverpod(retry: _noAutoRetry)
Future<DateTime?> passwordChangedAt(Ref ref) async =>
    switch (await ref.watch(passwordChangeRepositoryProvider).lastChangedAt()) {
      Success(:final value) => value,
      Error() => null,
    };

/// Biometria de la cuenta en este telefono. Es **real**: sale de
/// [BiometricSignin.status], que cruza la llave y el registro locales con el
/// equipo que el backend tiene registrado.
///
/// Con sesion de empresa no se consulta al backend (responde 403
/// `BIOMETRIC_SWITCHED_SESSION`): manda lo local.
@Riverpod(retry: _noAutoRetry)
class BiometricAccessNotifier extends _$BiometricAccessNotifier {
  /// Se esta operando como empresa: se activa desde el perfil personal.
  static const companyMessage =
      'El acceso biométrico se activa desde tu perfil personal. Cambia de '
      'perfil e intenta de nuevo.';

  /// El telefono no tiene huella ni rostro registrados.
  static const unavailableMessage =
      'Este dispositivo no tiene biometría registrada. Regístrala en los '
      'ajustes del teléfono.';

  /// No se sabe de que cuenta es la sesion.
  static const noSessionMessage =
      'No pudimos identificar tu cuenta. Cierra sesión, vuelve a entrar e '
      'intenta de nuevo.';

  /// Lee el estado.
  @override
  Future<BiometricDeviceStatus> build() {
    final company = ref.watch(sessionLinksProvider).origin != null;
    return ref
        .watch(biometricSigninProvider)
        .status(
          queryServer: !company,
          username: ref.watch(sessionUsernameProvider),
        );
  }

  /// Por que no se puede activar ahora, o `null` si se puede. Se consulta
  /// antes de pedir la clave: no tiene sentido pedirla para nada.
  Future<String?> activationBlocker() async {
    if (ref.read(sessionLinksProvider).origin != null) return companyMessage;
    if (ref.read(sessionUsernameProvider) == null) return noSessionMessage;
    final availability = await ref
        .read(biometricServiceProvider)
        .availability();
    return availability == BiometricAvailability.available
        ? null
        : unavailableMessage;
  }

  /// Crea la llave y registra este telefono con [password].
  Future<BiometricEnrollOutcome> enable(String password) async {
    if (await activationBlocker() case final message?) {
      return BiometricEnrollRejected(UnknownFailure(message: message));
    }
    final allowed = await ref
        .read(environmentCheckProvider.notifier)
        .checkBeforeSensitive();
    if (!allowed) return const BiometricEnrollCancelled();
    final outcome = await ref
        .read(biometricSigninProvider)
        .enroll(
          username: ref.read(sessionUsernameProvider)!,
          password: password,
        );
    if (outcome case BiometricEnrolled(:final credential)) {
      state = AsyncData(
        BiometricDeviceStatus(active: true, device: credential),
      );
    }
    return outcome;
  }

  /// Desactiva el equipo en el backend y lo olvida aqui. Si falla, sigue
  /// activa y el fallo se devuelve para mostrarlo.
  Future<Result<void>> disable() async {
    final result = await ref.read(biometricSigninProvider).deactivate();
    if (result is Success<void>) {
      state = const AsyncData(BiometricDeviceStatus(active: false));
    }
    return result;
  }
}

/// Empresas vinculadas al perfil personal.
@Riverpod(retry: _noAutoRetry)
class LinkedCompaniesNotifier extends _$LinkedCompaniesNotifier {
  /// Carga las empresas.
  @override
  Future<List<LinkedCompanyDetail>> build() async {
    return switch (await ref.watch(profileRepositoryProvider).companies()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// «Salir de esta empresa» (B-06): termina las relaciones de la persona
  /// con [company] y relee los vinculos de la sesion (`auth/me`), de donde
  /// sale esta lista, para que la empresa deje Mis empresas y el selector.
  /// Si ya no estaba, tambien se relee. Si la lectura falla, la empresa
  /// sale en la proxima.
  Future<Result<LeaveCompanyOutcome>> leave(
    LinkedCompanyDetail company,
  ) async {
    final reload = ref.read(sessionLinksReloadProvider);
    final result = await ref
        .read(profileRepositoryProvider)
        .leaveCompany(company.rif);
    if (!ref.mounted) return result;
    if (result case Success(
      value: LeaveCompanyOutcome.left || LeaveCompanyOutcome.notLinked,
    )) {
      ref.invalidate(companiesSinceProvider);
      await reload();
    }
    return result;
  }
}

/// Desde cuando la persona esta en cada empresa (`relationships/me`), para
/// el «Desde» de la ficha. Por RIF sin guiones.
@Riverpod(retry: _noAutoRetry)
Future<Map<String, DateTime>> companiesSince(Ref ref) async =>
    switch (await ref.watch(profileRepositoryProvider).companiesSince()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };

/// Domicilio fiscal completo de quien inicio sesion, para la ficha y para
/// precargar el formulario de edicion.
///
/// Sale de `GET /api/taxpayers/addresses/me` y no de [ProfileNotifier]:
/// `profile/me` no trae el punto de referencia ni los codigos de tipo que el
/// formulario necesita para dejar elegido lo que ya estaba. `null` es "el
/// padron no tiene domicilio fiscal", no un error.
@Riverpod(retry: _noAutoRetry)
class FiscalAddressNotifier extends _$FiscalAddressNotifier {
  /// Carga el domicilio.
  @override
  Future<FiscalAddress?> build() async {
    final repository = ref.watch(profileAddressRepositoryProvider);
    return switch (await repository.fiscalAddress()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}
