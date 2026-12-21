import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_errors.dart';
import 'package:seniat/core/biometric/biometric_repository.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_revoker.dart';

/// Como termino un intento de activar la biometria.
sealed class BiometricEnrollOutcome {
  const BiometricEnrollOutcome();
}

/// Quedo activa en este telefono.
final class BiometricEnrolled extends BiometricEnrollOutcome {
  /// Crea el desenlace.
  const BiometricEnrolled(this.credential);

  /// El equipo que registro el backend.
  final BiometricCredential credential;
}

/// La persona cancelo el aviso del sistema. No hay nada que explicar.
final class BiometricEnrollCancelled extends BiometricEnrollOutcome {
  /// Crea el desenlace.
  const BiometricEnrollCancelled();
}

/// El telefono no tiene biometria registrada o no tiene sensor.
final class BiometricEnrollUnavailable extends BiometricEnrollOutcome {
  /// Crea el desenlace.
  const BiometricEnrollUnavailable();
}

/// El backend o la llave lo rechazaron. [failure] trae el `code` (por
/// ejemplo `USER_INCORRECT_PASSWORD`) y el mensaje para la persona.
final class BiometricEnrollRejected extends BiometricEnrollOutcome {
  /// Crea el desenlace.
  const BiometricEnrollRejected(this.failure);

  /// Por que no quedo activa.
  final Failure failure;
}

/// Como termino un intento de entrar con biometria.
sealed class BiometricUnlockOutcome {
  const BiometricUnlockOutcome();
}

/// El backend abrio una sesion `MOBILE` nueva.
final class BiometricUnlocked extends BiometricUnlockOutcome {
  /// Crea el desenlace.
  const BiometricUnlocked({required this.tokens, required this.username});

  /// La sesion nueva.
  final AuthTokens tokens;

  /// El usuario duenio de la llave.
  final String username;
}

/// La persona cancelo el aviso del sistema.
final class BiometricUnlockCancelled extends BiometricUnlockOutcome {
  /// Crea el desenlace.
  const BiometricUnlockCancelled();
}

/// La llave ya no sirve (cambio la biometria del telefono, o el backend la
/// revoco o la bloqueo). La llave y el registro locales **ya se borraron**:
/// la persona entra con su clave y la vuelve a activar.
final class BiometricUnlockRevoked extends BiometricUnlockOutcome {
  /// Crea el desenlace.
  const BiometricUnlockRevoked(this.message);

  /// Que paso, para la persona.
  final String message;
}

/// Cualquier otro fallo (sin red, 503, la cuenta no puede entrar). La llave
/// se conserva: puede volver a servir.
final class BiometricUnlockFailed extends BiometricUnlockOutcome {
  /// Crea el desenlace.
  const BiometricUnlockFailed(this.failure);

  /// El fallo.
  final Failure failure;
}

/// Como termino un desvincular hecho desde el login, sin sesion.
sealed class BiometricUnlinkOutcome {
  const BiometricUnlinkOutcome();
}

/// El telefono quedo desvinculado aqui y en el backend.
final class BiometricUnlinked extends BiometricUnlinkOutcome {
  /// Crea el desenlace.
  const BiometricUnlinked();
}

/// La persona cancelo la biometria.
final class BiometricUnlinkCancelled extends BiometricUnlinkOutcome {
  /// Crea el desenlace.
  const BiometricUnlinkCancelled();
}

/// No se pudo desvincular (sin red, 503). Lo local se conserva.
final class BiometricUnlinkFailed extends BiometricUnlinkOutcome {
  /// Crea el desenlace.
  const BiometricUnlinkFailed(this.failure);

  /// El fallo.
  final Failure failure;
}

/// Estado de la biometria de la cuenta, visto desde este telefono.
final class BiometricDeviceStatus {
  /// Crea el estado.
  const BiometricDeviceStatus({
    required this.active,
    this.device,
    this.otherDevice,
  });

  /// `true` si este telefono puede entrar con biometria.
  final bool active;

  /// El equipo de este telefono segun el backend, si se pudo consultar.
  final BiometricCredential? device;

  /// Un equipo activo de la cuenta en **otro** telefono: activarla aqui lo
  /// apagaria alla.
  final BiometricCredential? otherDevice;
}

/// Ingreso biometrico con la llave del dispositivo: activar, entrar,
/// desactivar y olvidar.
///
/// Existe como clase propia —y no como llamadas sueltas al repositorio—
/// porque cada operacion combina tres fuentes (la llave del chip, el backend
/// y el registro local) y el orden entre ellas es la regla de negocio: por
/// ejemplo, una llave cuyo registro fallo se borra, y un rechazo del backend
/// borra la llave para que el login no ofrezca un boton que no abre nada.
/// Lo usan el login, Perfil, el onboarding y la recuperacion.
class BiometricSignin {
  /// Crea el servicio. [deviceName] y [_revokeSession] se inyectan en tests.
  BiometricSignin({
    required this._keys,
    required this._repository,
    required this._store,
    required this._biometrics,
    String Function()? deviceName,
    this._revokeSession,
    this._recordRejection,
  }) : _deviceName = deviceName ?? _platformDeviceName;

  /// Texto del aviso del sistema al activar.
  static const enrollReason =
      'Confirma tu identidad para activar el acceso biométrico';

  /// Texto del aviso del sistema al entrar.
  static const unlockReason = 'Confirma tu identidad para entrar a SeniatApp';

  /// Texto del aviso del sistema al desvincular desde el login (Vercel).
  static const unlinkReason = 'Confirma para desvincular este teléfono';

  /// Mensaje cuando cambio la biometria del telefono (D2 del diseno).
  static const changedMessage =
      'La biometría de tu teléfono cambió. Ingresa con tu usuario y tu clave '
      'y vuelve a activarla en Perfil.';

  /// Prefijo del mensaje que firma el telefono (contrato de auth-service).
  static const signatureDomain = 'seniat-biometric-v1';

  final DeviceKeyService _keys;
  final BiometricRepository _repository;
  final BiometricCredentialStore _store;
  final BiometricService _biometrics;
  final String Function() _deviceName;
  final SessionRevoker? _revokeSession;

  /// Recibe cada rechazo del registro con el usuario. Lo usa el bloqueo de
  /// la clave actual (`CurrentPasswordLockout`); `null` en tests.
  final Future<void> Function(String username, Failure failure)?
  _recordRejection;

  /// Nombre generico del equipo: sin dependencia nueva no hay modelo.
  static String _platformDeviceName() =>
      kIsWeb ? 'Navegador (demo)' : (Platform.isIOS ? 'iPhone' : 'Android');

  /// El registro local, o `null` si la biometria no esta activa aqui.
  Future<BiometricDeviceRecord?> record() => _store.read();

  /// Cruza el registro local con el equipo que el backend tiene para la
  /// cuenta de la sesion.
  ///
  /// Si el backend ya no lista el equipo de este telefono (se activo en otro,
  /// se cambio la clave), lo local se olvida. Sin red, o con
  /// [queryServer] en `false` (sesion de empresa: el backend responde 403),
  /// manda el registro local.
  ///
  /// Con [username] (el de la sesion), un registro de **otra** cuenta no
  /// cuenta como activo y no se toca: la lista del servidor es la de la
  /// sesion, y borrarlo dejaria sin biometria a su duenio (quien entro por
  /// el login de operador no la reclama).
  Future<BiometricDeviceStatus> status({
    bool queryServer = true,
    String? username,
  }) async {
    final stored = await _store.read();
    final record = stored != null && _sameUser(stored.username, username)
        ? stored
        : null;
    if (!queryServer) return BiometricDeviceStatus(active: record != null);
    switch (await _repository.credentials()) {
      case Error():
        return BiometricDeviceStatus(active: record != null);
      case Success(value: final devices):
        final mine = devices
            .where((device) => device.id == record?.credentialId)
            .firstOrNull;
        final other = devices
            .where(
              (device) => device.id != record?.credentialId && !device.blocked,
            )
            .firstOrNull;
        if (record != null && mine == null) await forgetLocal();
        return BiometricDeviceStatus(
          active: mine != null,
          device: mine,
          otherDevice: other,
        );
    }
  }

  /// `true` si conviene invitar a [username] a entrar con la biometria
  /// (aviso «Recomendado» del carrusel, diseno del 30/11): este telefono no
  /// tiene su registro y si puede pedir la huella o el rostro. Solo mira lo
  /// local: no gasta una llamada en cada Inicio.
  Future<bool> shouldInvite({String? username}) async {
    final stored = await _store.read();
    if (stored != null && _sameUser(stored.username, username)) return false;
    return await _biometrics.availability() == BiometricAvailability.available;
  }

  /// `true` si hay registro y el telefono puede pedir la biometria.
  Future<bool> canUnlock() async {
    if (await _store.read() == null) return false;
    return await _biometrics.availability() == BiometricAvailability.available;
  }

  /// Comprueba al abrir el login que la llave siga sirviendo sin abrir el
  /// aviso del sistema (Vercel `login?bio=cambio`). Si cambio la biometria
  /// del telefono, olvida lo local y devuelve `false`. Sin registro devuelve
  /// `true`.
  Future<bool> keyStillValid() async {
    if (await _store.read() == null) return true;
    if (await _keys.isKeyValid()) return true;
    await forgetLocal();
    return false;
  }

  /// Crea la llave y la registra para [username] con su [password].
  ///
  /// Crear la llave reemplaza la anterior en el chip, asi que el registro
  /// anterior se descarta antes, salga bien o mal.
  Future<BiometricEnrollOutcome> enroll({
    required String username,
    required String password,
  }) async {
    if (await _biometrics.availability() != BiometricAvailability.available) {
      return const BiometricEnrollUnavailable();
    }
    await _store.clear();
    switch (await _keys.createKey(reason: enrollReason)) {
      case DeviceKeyDone(value: final publicKey):
        final result = await _repository.register(
          publicKey: publicKey,
          deviceName: _deviceName(),
          password: password,
        );
        switch (result) {
          case Success(value: final credential):
            await _store.save(
              BiometricDeviceRecord(
                credentialId: credential.id,
                username: username,
              ),
            );
            return BiometricEnrolled(credential);
          case Error(:final failure):
            await _keys.deleteKey();
            // El 429 de la clave actual bloquea tambien «Cambiar clave»: se
            // registra aqui para que lo vean todas las pantallas.
            await _recordRejection?.call(username, failure);
            return BiometricEnrollRejected(failure);
        }
      case DeviceKeyCancelled():
        return const BiometricEnrollCancelled();
      case DeviceKeyUnavailable():
        return const BiometricEnrollUnavailable();
      case DeviceKeyInvalidated():
        return const BiometricEnrollRejected(
          UnknownFailure(message: PluginDeviceKeyService.failedMessage),
        );
      case DeviceKeyFailed(:final message):
        return BiometricEnrollRejected(UnknownFailure(message: message));
    }
  }

  /// Pide un reto, lo firma con la biometria y abre la sesion.
  Future<BiometricUnlockOutcome> unlock({String reason = unlockReason}) async {
    final record = await _store.read();
    if (record == null) {
      return const BiometricUnlockFailed(
        UnknownFailure(message: changedMessage),
      );
    }
    final BiometricChallenge challenge;
    switch (await _repository.challenge(record.credentialId)) {
      case Success(:final value):
        challenge = value;
      case Error(:final failure):
        return BiometricUnlockFailed(failure);
    }
    final message = [
      signatureDomain,
      challenge.id,
      record.credentialId,
      challenge.nonce,
    ].join('\n');
    switch (await _keys.sign(message, reason: reason)) {
      case DeviceKeyDone(value: final signature):
        final result = await _repository.signIn(
          credentialId: record.credentialId,
          challengeId: challenge.id,
          signature: signature,
        );
        switch (result) {
          case Success(value: final tokens):
            return BiometricUnlocked(tokens: tokens, username: record.username);
          case Error(:final failure)
              when failure.code == BiometricErrors.signinDenied:
            await forgetLocal();
            return BiometricUnlockRevoked(failure.message);
          case Error(:final failure):
            return BiometricUnlockFailed(failure);
        }
      case DeviceKeyCancelled():
        return const BiometricUnlockCancelled();
      case DeviceKeyInvalidated():
        await forgetLocal();
        return const BiometricUnlockRevoked(changedMessage);
      case DeviceKeyUnavailable():
        return const BiometricUnlockFailed(
          UnknownFailure(message: PluginDeviceKeyService.failedMessage),
        );
      case DeviceKeyFailed(:final message):
        return BiometricUnlockFailed(UnknownFailure(message: message));
    }
  }

  /// Desvincula desde el login, sin sesion: entra con la biometria para
  /// obtener un token temporal, revoca el equipo con ese token, cierra esa
  /// sesion temporal (best-effort) y borra lo local. El token nunca se guarda.
  Future<BiometricUnlinkOutcome> unlinkWithBiometrics() async {
    final record = await _store.read();
    if (record == null) return const BiometricUnlinked();
    switch (await unlock(reason: unlinkReason)) {
      case BiometricUnlocked(:final tokens):
        final Result<void> result;
        try {
          result = await _repository.revoke(
            record.credentialId,
            bearer: tokens.accessToken,
          );
        } finally {
          if (_revokeSession case final revoker?) {
            try {
              await revoker(tokens.accessToken);
            } on Object {
              // Best-effort: el fallo del logout no cambia el resultado del
              // DELETE del equipo.
            }
          }
        }
        switch (result) {
          case Success():
            await forgetLocal();
            return const BiometricUnlinked();
          case Error(:final failure)
              when failure.code == BiometricErrors.credentialNotFound:
            await forgetLocal();
            return const BiometricUnlinked();
          case Error(:final failure):
            return BiometricUnlinkFailed(failure);
        }
      case BiometricUnlockCancelled():
        return const BiometricUnlinkCancelled();
      case BiometricUnlockRevoked():
        return const BiometricUnlinked();
      case BiometricUnlockFailed(:final failure):
        return BiometricUnlinkFailed(failure);
    }
  }

  /// Desactiva el equipo en el backend y luego lo olvida aqui.
  ///
  /// Un 404 (ya no existia) cuenta como desactivado. Sin red no se borra
  /// nada: no puede quedar activo en el servidor creyendo que se apago.
  Future<Result<void>> deactivate() async {
    final record = await _store.read();
    if (record == null) return const Success(null);
    final result = await _repository.revoke(record.credentialId);
    switch (result) {
      case Success():
        await forgetLocal();
        return result;
      case Error(:final failure)
          when failure.code == BiometricErrors.credentialNotFound:
        await forgetLocal();
        return const Success(null);
      case Error():
        return result;
    }
  }

  /// Borra la llave y el registro de este telefono, sin llamar al backend.
  /// Nunca lanza.
  Future<void> forgetLocal() async {
    await _keys.deleteKey();
    try {
      await _store.clear();
    } on Object {
      // Un registro sin llave no firma nada: el proximo ingreso lo borra.
    }
  }

  /// `true` si [username] es `null` (sin dato para comparar) o es el duenio
  /// del registro, sin mayusculas.
  static bool _sameUser(String owner, String? username) =>
      username == null || owner.toLowerCase() == username.toLowerCase();

  /// Olvida la llave de este telefono solo si es de [username]: lo usan el
  /// cambio y la recuperacion de clave, que desactivan en el backend el
  /// equipo de **esa** cuenta. La de otra cuenta sigue sirviendo. Sin saber
  /// la cuenta (`null`), olvida: mejor pedir activarla de nuevo que ofrecer
  /// un enlace que el backend va a rechazar.
  Future<void> forgetFor(String? username) async {
    final record = await _store.read();
    if (record == null) return;
    if (username != null && !_sameUser(record.username, username)) return;
    await forgetLocal();
  }

  /// D3 del diseno: si la biometria de este telefono es de otra cuenta que
  /// [username], se olvida. Los usuarios se comparan sin mayusculas.
  Future<void> keepOnlyFor(String username) async {
    final record = await _store.read();
    if (record == null) return;
    if (record.username.toLowerCase() == username.toLowerCase()) return;
    await forgetLocal();
  }
}
