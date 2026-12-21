import 'dart:async';
import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/providers.dart';

part 'current_password_lockout.g.dart';

/// Freno de la clave actual en auth-service (`CurrentPasswordConfirmation`).
///
/// Activar la biometria y «Cambiar clave» piden la clave actual y comparten
/// un contador por cuenta: 3 claves erradas en 10 minutos bloquean 10
/// minutos, y cada bloqueo siguiente dura el doble (20, 40, hasta 60). El
/// tercer fallo ya pone el bloqueo pero responde el 400 de siempre; el
/// intento siguiente recibe 429 `CURRENT_PASSWORD_TOO_MANY_ATTEMPTS` sin
/// mirar la clave, aun la correcta. Una clave correcta, o 24 horas sin
/// bloqueo, reinician el escalado (backend APLICACION-83, 2026-12-10).
///
/// Ese 429 trae `Retry-After` y `retryAvailableAt`, y la app bloquea lo que
/// dicen. Sin ellos (el bloqueo viene del padron, `VERIFICAPASSWD`, y el
/// backend no sabe cuando termina) bloquea una hora desde el 429.
abstract final class CurrentPasswordLockCodes {
  /// `code` del 429.
  static const tooManyAttempts = 'CURRENT_PASSWORD_TOO_MANY_ATTEMPTS';

  /// `code` del 400 con la clave errada.
  static const wrongPassword = 'USER_INCORRECT_PASSWORD';

  /// Claves erradas que admite la ventana del backend.
  static const maxAttempts = 3;

  /// Espera cuando el 429 no dice cuanto falta (bloqueo del padron): la que
  /// la app usaba antes de que el backend la informara.
  static const fallback = Duration(hours: 1);

  /// Texto de la clave errada, en lugar del del servidor: avisa del freno
  /// antes de llegar a el. El backend no dice cuantos intentos quedan (el
  /// contador es de la cuenta y lo comparten varias pantallas), asi que no
  /// se cuenta aqui. «Al menos 10 minutos»: el primer bloqueo es el mas
  /// corto y los siguientes crecen.
  static const wrongPasswordMessage =
      'Clave incorrecta. Si te equivocas $maxAttempts veces, tendrás que '
      'esperar al menos 10 minutos para intentarlo de nuevo.';

  /// `true` si [failure] es el 429 de este freno.
  static bool isLock(Failure failure) =>
      failure is RateLimitedFailure && failure.code == tooManyAttempts;

  /// Cuanto bloquear por [failure], o `null` si no es este freno.
  static Duration? lockFor(Failure failure) => switch (failure) {
    RateLimitedFailure(:final retryAfter, :final code)
        when code == tooManyAttempts =>
      retryAfter ?? fallback,
    _ => null,
  };
}

Duration? _noAutoRetry(int retryCount, Object error) => null;

/// La hora con la que se cuenta el bloqueo. Existe para que los tests la
/// fijen con `overrideWithValue`.
@Riverpod(keepAlive: true)
DateTime Function() currentPasswordClock(Ref ref) => DateTime.now;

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
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class CurrentPasswordLockout extends _$CurrentPasswordLockout {
  /// Clave del `SecureStorage`.
  ///
  /// `v2` desde que el backend informa el fin del bloqueo (2026-12-10): los
  /// bloqueos de una hora fija que guardo v0.29.0 se descartan, porque
  /// podian durar mas que el del backend. Si la cuenta sigue bloqueada, el
  /// proximo 429 trae la hora exacta.
  static const storageKey = 'security.current_password_locks.v2';

  /// Clave de antes de [storageKey]; se borra al arrancar.
  static const legacyStorageKey = 'security.current_password_locks';

  Timer? _expiry;

  @override
  Future<Map<String, DateTime>> build() async {
    ref.onDispose(() => _expiry?.cancel());
    unawaited(_forgetLegacy());
    final locks = _active(await _read());
    _schedule(locks);
    return locks;
  }

  /// Bloquea a [username] durante [duration], desde ahora.
  Future<void> lock(String username, Duration duration) async {
    final current = await future;
    final until = _now().add(duration);
    final locks = _active({...current, username: until});
    state = AsyncData(locks);
    _schedule(locks);
    await _write(locks);
  }

  /// Registra el bloqueo si [failure] es el 429 de la clave actual. Devuelve
  /// `true` si lo era. Sin [username] no hay a quien bloquear.
  Future<bool> record(String? username, Failure failure) async {
    final duration = CurrentPasswordLockCodes.lockFor(failure);
    if (duration == null) return false;
    if (username != null && username.isNotEmpty) {
      await lock(username, duration);
    }
    return true;
  }

  /// Quita los bloqueos vencidos aunque el timer no haya disparado.
  ///
  /// Los timers de Dart no avanzan con el telefono dormido. Lo llama la
  /// cuenta regresiva del aviso al llegar a cero.
  Future<void> expireIfDue() async {
    final current = state.value;
    if (current == null) return;
    final locks = _active(current);
    if (locks.length == current.length) return;
    state = AsyncData(locks);
    _schedule(locks);
    await _write(locks);
  }

  DateTime _now() => ref.read(currentPasswordClockProvider)();

  Map<String, DateTime> _active(Map<String, DateTime> locks) {
    final now = _now();
    return {
      for (final entry in locks.entries)
        if (entry.value.isAfter(now)) entry.key: entry.value,
    };
  }

  void _schedule(Map<String, DateTime> locks) {
    _expiry?.cancel();
    if (locks.isEmpty) return;
    final next = locks.values.reduce((a, b) => a.isBefore(b) ? a : b);
    _expiry = Timer(next.difference(_now()), () => unawaited(expireIfDue()));
  }

  Future<Map<String, DateTime>> _read() async {
    try {
      final raw = await ref.read(secureStorageProvider).read(storageKey);
      if (raw == null) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value case final String at)
            if (DateTime.tryParse(at) case final until?)
              entry.key: until.toLocal(),
      };
    } on Object catch (error) {
      // El almacen puede fallar (Keychain sin entitlement) o traer basura:
      // sin bloqueo guardado, el 429 del backend lo vuelve a poner.
      debugLog('password-lock', 'unreadable: $error');
      return const {};
    }
  }

  Future<void> _forgetLegacy() async {
    try {
      await ref.read(secureStorageProvider).delete(legacyStorageKey);
    } on Object catch (error) {
      // Queda una entrada que nadie lee: no cambia nada.
      debugLog('password-lock', 'legacy not removed: $error');
    }
  }

  Future<void> _write(Map<String, DateTime> locks) async {
    try {
      await ref
          .read(secureStorageProvider)
          .write(
            storageKey,
            locks.isEmpty
                ? null
                : jsonEncode({
                    for (final entry in locks.entries)
                      entry.key: entry.value.toUtc().toIso8601String(),
                  }),
          );
    } on Object catch (error) {
      // Si no se pudo guardar, el bloqueo sigue en memoria hasta cerrar.
      debugLog('password-lock', 'not saved: $error');
    }
  }
}

/// Hasta cuando esta bloqueada la clave actual de [username], o `null` si
/// no lo esta (o todavia no se leyo lo guardado).
@riverpod
DateTime? currentPasswordLock(Ref ref, String? username) {
  if (username == null) return null;
  return ref.watch(currentPasswordLockoutProvider).value?[username];
}
