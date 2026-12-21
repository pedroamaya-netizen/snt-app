import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/phone_link_store.dart';
import 'package:seniat/core/biometric/saved_rif_fetcher.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';

/// Resultado de desactivar la biometria desde Perfil.
sealed class BiometricDeactivateOutcome {
  const BiometricDeactivateOutcome();
}

/// Desactivada: el telefono sigue vinculado con la contraseña.
final class BiometricDeactivated extends BiometricDeactivateOutcome {
  /// Crea el resultado.
  const BiometricDeactivated();
}

/// La persona cancelo el aviso del sistema. No cambio nada.
final class BiometricDeactivateCancelled extends BiometricDeactivateOutcome {
  /// Crea el resultado.
  const BiometricDeactivateCancelled();
}

/// El sistema no confirmo la biometria por una razon que hay que explicar:
/// bloqueo por intentos, no reconocida, no disponible. No cambio nada.
///
/// Antes caia en [BiometricDeactivateCancelled] y la pantalla no decia nada
/// (QA, 2026-12-07).
final class BiometricDeactivateDenied extends BiometricDeactivateOutcome {
  /// Crea el resultado.
  const BiometricDeactivateDenied(this.message);

  /// Texto para la persona.
  final String message;
}

/// El backend no la pudo revocar (sin red, error). Sigue activa.
final class BiometricDeactivateFailed extends BiometricDeactivateOutcome {
  /// Crea el resultado.
  const BiometricDeactivateFailed(this.failure);

  /// Por que fallo.
  final Failure failure;
}

/// Resultado de evaluar si corresponde vincular el telefono tras iniciar
/// sesion con clave.
final class PhoneLinkRequirement {
  /// Crea la evaluacion.
  const PhoneLinkRequirement({
    required this.required,
    this.otherDevice = false,
  });

  /// `true` si el telefono tiene biometria disponible y no esta vinculado a
  /// esta cuenta.
  final bool required;

  /// `true` si la cuenta ya tiene biometria activa en otro telefono.
  final bool otherDevice;
}

/// Vincular el telefono: la llave de acceso ([BiometricSignin]) mas lo que el
/// prototipo de Vercel guarda con ella (la credencial del RIF y las banderas
/// de [PhoneLinkStore]).
///
/// **No** toca la llave de firma de facturas (`seniat_invoicing_<RIF>`):
/// desvincular el ingreso no debe obligar a pedir otra vez el certificado.
class PhoneLinkService {
  /// Crea el servicio. [now] se inyecta en los tests.
  PhoneLinkService({
    required this._signin,
    required this._store,
    required this._biometrics,
    required this._fetchRif,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final BiometricSignin _signin;
  final PhoneLinkStore _store;
  final BiometricService _biometrics;
  final SavedRifFetcher _fetchRif;
  final DateTime Function() _now;

  /// El almacenamiento local, para las pantallas que solo leen banderas.
  PhoneLinkStore get store => _store;

  /// Activa los accesos rapidos: registra el equipo y guarda el RIF
  /// (best-effort).
  Future<BiometricEnrollOutcome> activate({
    required String username,
    required String password,
    required ActiveProfile profile,
  }) async {
    final outcome = await _signin.enroll(
      username: username,
      password: password,
    );
    if (outcome is! BiometricEnrolled) return outcome;
    await refreshReceipt(username: username, profile: profile);
    await _store.setDisabledByBiometricChange(null);
    await _store.setPasswordLinkedUser(null);
    return outcome;
  }

  /// «Ahora no, entro con mi clave» (30/11): el telefono queda vinculado a
  /// [username] sin biometria. Solo local: el backend no registra nada.
  Future<void> linkWithPassword(String username) async {
    await _store.setPasswordLinkedUser(username);
    await _store.setDisabledByBiometricChange(null);
  }

  /// Usuario vinculado sin biometria, o `null`. Si este telefono tiene la
  /// biometria de alguien, manda ella y no hay vinculo con contraseña.
  Future<String?> passwordLinkedUser() async {
    if (await _signin.record() != null) return null;
    return _store.passwordLinkedUser();
  }

  /// «Desactivar el acceso con huella o rostro» desde Perfil (30/11).
  ///
  /// Lo confirma la biometria del sistema: el backend no valida la
  /// contraseña al revocar, y pedirla sin poder comprobarla seria un control
  /// falso. Revoca el equipo, borra el RIF guardado (sin biometria no se abre
  /// sin señal) y el telefono queda vinculado con la contraseña.
  Future<BiometricDeactivateOutcome> deactivateBiometrics({
    required String username,
    required String reason,
  }) async {
    final check = await _biometrics.authenticate(reason: reason);
    if (!check.confirmed) {
      return switch (check.message) {
        final message? => BiometricDeactivateDenied(message),
        null => const BiometricDeactivateCancelled(),
      };
    }
    switch (await _signin.deactivate()) {
      case Success():
        await _store.clearReceipt(username);
        await _store.setPasswordLinkedUser(username);
        return const BiometricDeactivated();
      case Error(:final failure):
        return BiometricDeactivateFailed(failure);
    }
  }

  /// «Actualizar» de «Datos guardados para usar sin señal».
  Future<Result<void>> refreshReceipt({
    required String username,
    required ActiveProfile profile,
  }) async {
    switch (await _fetchRif(profile)) {
      case Success(:final value):
        await _store.saveReceipt(username, value, now: _now());
        return const Success(null);
      case Error(:final failure):
        return Error(failure);
    }
  }

  /// Desvincular desde el login (sin sesion). Vinculado sin biometria, solo
  /// se olvida aqui: no hay nada que revocar ni biometria que pedir.
  Future<BiometricUnlinkOutcome> unlinkFromLogin() async {
    final username = (await _signin.record())?.username;
    if (username == null) {
      final linked = await _store.passwordLinkedUser();
      if (linked != null) await _store.clearFor(linked);
      return const BiometricUnlinked();
    }
    final outcome = await _signin.unlinkWithBiometrics();
    if (outcome is BiometricUnlinked) {
      await _store.clearFor(username);
    }
    return outcome;
  }

  /// Desvincular desde Perfil (con sesion).
  Future<Result<void>> unlinkFromSession(String username) async {
    final result = await _signin.deactivate();
    if (result is Success) await _store.clearFor(username);
    return result;
  }

  /// Al abrir el login: si la biometria del telefono cambio, desactiva los
  /// accesos rapidos, borra los datos guardados y devuelve el usuario para el
  /// aviso. Si ya habia bandera de antes, la devuelve igual.
  Future<String?> checkOnLoginOpen() async {
    final record = await _signin.record();
    if (record != null && !await _signin.keyStillValid()) {
      await _store.clearReceipt(record.username);
      await _store.setDisabledByBiometricChange(record.username);
    }
    return _store.disabledByBiometricChange();
  }

  /// Despues de un login con clave de [username].
  Future<void> afterPasswordLogin(String username) async {
    final changed = await _store.disabledByBiometricChange();
    if (changed != null &&
        changed.trim().toLowerCase() == username.trim().toLowerCase()) {
      await _store.setDisabledByBiometricChange(null);
    }
  }

  /// Sincroniza `BiometricSignin.forgetFor` con [PhoneLinkStore]: al cambiar o
  /// recuperar la clave, borra tambien el RIF guardado y las banderas locales
  /// de ese usuario incluso si el registro ya se habia limpiado.
  Future<void> forgetFor(String? username) async {
    final record = await _signin.record();
    await _signin.forgetFor(username);
    if (record != null &&
        (username == null ||
            record.username.toLowerCase() == username.toLowerCase())) {
      await _store.clearFor(record.username);
    }
    if (username != null) {
      await _store.clearFor(username);
    } else {
      final changed = await _store.disabledByBiometricChange();
      if (changed != null) await _store.clearFor(changed);
    }
  }

  /// Sincroniza `BiometricSignin.keepOnlyFor` con [PhoneLinkStore]: al entrar
  /// otra cuenta con clave, borra tambien el RIF guardado y la bandera de
  /// biometria cambiada del duenio anterior.
  Future<void> keepOnlyFor(String username) async {
    final record = await _signin.record();
    await _signin.keepOnlyFor(username);
    if (record != null &&
        record.username.toLowerCase() != username.toLowerCase()) {
      await _store.clearFor(record.username);
    }
    final changed = await _store.disabledByBiometricChange();
    if (changed != null &&
        changed.trim().toLowerCase() != username.trim().toLowerCase()) {
      await _store.clearFor(changed);
    }
    // El telefono vinculado sin biometria a otra cuenta deja de mostrarla.
    final linked = await _store.passwordLinkedUser();
    if (linked != null &&
        linked.trim().toLowerCase() != username.trim().toLowerCase()) {
      await _store.clearFor(linked);
    }
  }

  /// Evalua si [username] debe pasar por la pantalla de vincular telefono
  /// tras iniciar sesion con clave (27/11).
  ///
  /// Si el dispositivo no tiene sensor ni biometria registrada, devuelve
  /// `required: false` para no bloquear el acceso al Inicio.
  Future<PhoneLinkRequirement> linkRequirement(String username) async {
    if (await _biometrics.availability() != BiometricAvailability.available) {
      return const PhoneLinkRequirement(required: false);
    }
    final record = await _signin.record();
    if (record != null &&
        record.username.toLowerCase() == username.toLowerCase()) {
      return const PhoneLinkRequirement(required: false);
    }
    // Ya eligio entrar con la contraseña en este telefono: no se le vuelve a
    // preguntar en cada ingreso. Lo invita el carrusel del Inicio.
    final linked = await _store.passwordLinkedUser();
    if (record == null &&
        linked != null &&
        linked.toLowerCase() == username.trim().toLowerCase()) {
      return const PhoneLinkRequirement(required: false);
    }
    final status = await _signin.status(username: username);
    return PhoneLinkRequirement(
      required: true,
      otherDevice: status.otherDevice != null,
    );
  }
}
