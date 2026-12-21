import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sign_in_lockout.g.dart';

/// Bloqueo temporal de `POST /api/auth/signin` (auth-service, 2026-11-25).
///
/// La 4.a clave errada seguida del mismo usuario, cada una dentro de los 15
/// minutos de la anterior, lo bloquea 5 minutos: `signin` responde 423
/// `USER_ACCOUNT_LOCKED`, aun con la clave correcta. No hay desbloqueo
/// anticipado. Ver `docs/2026-11-25-bloqueo-temporal-signin.md` en la raiz del
/// proyecto SENIAT.
abstract final class SignInLockoutCodes {
  /// `code` del 423 de `signin`.
  static const locked = 'USER_ACCOUNT_LOCKED';

  /// Espera cuando el 423 no trae una legible: lo que dura el bloqueo.
  static const fallback = Duration(minutes: 5);

  /// Texto del failure, con el tuteo de la app. La cuenta regresiva la pone
  /// la pantalla: el texto del servidor dice minutos fijos.
  static const message =
      'Tu cuenta está bloqueada temporalmente. Espera unos minutos e intenta '
      'de nuevo.';
}

/// La hora con la que se cuenta el bloqueo. Existe para que los tests la
/// fijen con `overrideWithValue`.
@Riverpod(keepAlive: true)
DateTime Function() signInClock(Ref ref) => DateTime.now;

/// Un usuario bloqueado hasta [until].
@immutable
class SignInLock {
  /// Crea el bloqueo.
  const SignInLock({required this.username, required this.until});

  /// El usuario tal como viajo a `signin`: recortado y con su caja, que es
  /// como lo cuenta el backend (`exicol` y `EXICOL` son contadores distintos).
  final String username;

  /// Cuando termina el bloqueo.
  final DateTime until;

  /// `true` si el bloqueo es de [username], comparado exacto.
  bool isFor(String username) => username == this.username;

  /// Lo que falta a la hora [now], nunca negativo.
  ///
  /// Se calcula contra [until] y no restando segundos: en iOS los timers se
  /// suspenden con la app en segundo plano.
  Duration remaining(DateTime now) {
    final left = until.difference(now);
    return left.isNegative ? Duration.zero : left;
  }
}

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
@Riverpod(keepAlive: true)
class SignInLockout extends _$SignInLockout {
  Timer? _expiry;

  @override
  SignInLock? build() {
    ref.onDispose(() => _expiry?.cancel());
    return null;
  }

  /// Bloquea a [username] durante [retryAfter], reemplazando el anterior.
  void lock(String username, Duration retryAfter) {
    _expiry?.cancel();
    _expiry = Timer(retryAfter, () => state = null);
    state = SignInLock(
      username: username,
      until: ref.read(signInClockProvider)().add(retryAfter),
    );
  }

  /// Quita el bloqueo: un `signin` exitoso reinicia el conteo del backend.
  void clear() {
    _expiry?.cancel();
    state = null;
  }

  /// Quita el bloqueo si ya paso su fin, aunque el timer no haya disparado.
  ///
  /// Los timers de Dart usan un reloj monotonico que no avanza con el
  /// telefono dormido: tras un rato con la pantalla apagada, el de [lock]
  /// llega tarde. Lo llama la cuenta regresiva del aviso al llegar a cero,
  /// para que las pantallas vuelvan a habilitar el envio en ese momento.
  void expireIfDue() {
    final current = state;
    if (current == null ||
        current.remaining(ref.read(signInClockProvider)()) > Duration.zero) {
      return;
    }
    _expiry?.cancel();
    state = null;
  }

  /// `true` si [username] sigue bloqueado a esta hora. Mira el reloj y no
  /// solo el estado, porque el timer pudo atrasarse con la app suspendida.
  bool isLocked(String username) {
    final current = state;
    return current != null &&
        current.isFor(username) &&
        current.remaining(ref.read(signInClockProvider)()) > Duration.zero;
  }
}
