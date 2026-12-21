import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/lifecycle/app_foreground.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_origin_store.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';

part 'situation_gate.g.dart';

/// Cierra la sesion si la situacion del contribuyente en el padron ya no le
/// permite entrar, como «restricción de portal» (QA, 2026-12-14).
///
/// **Es una defensa adicional, no el control.** Quien decide es el backend:
/// cada ingreso pasa por `LoginEligibility` y, desde core-backend f1302e60
/// (2026-12-15), api-gateway vuelve a preguntar por la situacion cada 5
/// minutos en la sesion abierta y la corta con un 401. Lo que hace la app se
/// puede saltar.
///
/// Desde a5449b25 (APLICACION-85, 2026-12-16) ese 401 y el rechazo del
/// ingreso traen una marca propia (`SituationBlocked`), y la app cierra o
/// avisa con [SessionEnd.accessRestricted] sin pasar por aqui (ver
/// `AuthInterceptor` y `LoginScreen`). Como el propio `profile/me` de esta
/// revision pasa por la pasarela, casi siempre llega antes la marca. Este
/// gate queda para cuando la pasarela no pudo revisar: si auth-service no le
/// responde en 1 s, deja pasar la peticion.
///
/// Mira `situation` de `GET /api/taxpayers/profile/me`:
/// - **al abrirse una sesion** (ingreso, o la restaurada al arrancar);
/// - **al volver a primer plano**, si pasaron [recheckAfter] desde la ultima
///   revision, pidiendo el perfil de nuevo: la situacion la cambia el portal
///   heredado y no llega ningun aviso.
///
/// Solo revisa la cuenta propia. Con la sesion cambiada a una empresa
/// (`signin-switch`, que deja un [SessionOriginStore]) no hace nada: el
/// perfil seria el de la empresa, y a la empresa ya la revisa la pasarela.
///
/// Un error del perfil, o una situacion que falta o no es numerica, no
/// cierra nada: sin dato no se echa a nadie. El ingreso ya lo filtro el
/// backend.
class SituationGate {
  /// Crea el vigilante. Empieza a mirar con [start].
  SituationGate({
    required this._session,
    required this._profile,
    required this._origin,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Situaciones que no pueden iniciar sesion: las de `LoginEligibility` del
  /// backend, que copia el filtro de `PKG_LOGIN_SENIAT.VERIFICAPASSWD`. 30 y
  /// 31 son «restringido al portal fiscal».
  static const blockedSituations = {
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    20,
    30,
    31,
    40,
    55,
  };

  /// Minimo entre dos revisiones al volver a primer plano.
  static const recheckAfter = Duration(minutes: 5);

  final SessionController _session;
  final TaxpayerProfileSource _profile;
  final SessionOriginStore _origin;
  final DateTime Function() _now;

  bool _wasAuthenticated = false;
  DateTime? _lastCheck;

  /// `true` si [code] es una situacion bloqueada.
  static bool blocks(String? code) {
    final value = int.tryParse(code?.trim() ?? '');
    return value != null && blockedSituations.contains(value);
  }

  /// Empieza a mirar la sesion y revisa la que ya este abierta.
  void start() {
    _session.addListener(_onSession);
    _onSession();
  }

  /// Deja de mirar la sesion.
  void dispose() => _session.removeListener(_onSession);

  /// La app volvio a primer plano.
  void onForeground() {
    final last = _lastCheck;
    if (last != null && _now().difference(last) < recheckAfter) return;
    unawaited(check(refresh: true));
  }

  /// Revisa la situacion y cierra la sesion si esta bloqueada.
  ///
  /// Con [refresh] descarta el perfil guardado y lo pide de nuevo. Devuelve
  /// `true` si cerro.
  Future<bool> check({bool refresh = false}) async {
    if (_session.status != SessionStatus.authenticated) return false;
    final epoch = _session.identityEpoch;
    try {
      if (await _origin.read() != null) return false;
    } on Object {
      // Sin poder leer el origen no se sabe de quien es el perfil: no se
      // cierra nada.
      return false;
    }
    if (refresh) _profile.invalidate();
    final result = await _profile.me();
    _lastCheck = _now();

    // Si mientras tanto se cerro la sesion o cambio la identidad, el perfil
    // ya no es el de la sesion que hay.
    if (_session.status != SessionStatus.authenticated ||
        _session.identityEpoch != epoch) {
      return false;
    }
    if (result case Success(:final value) when blocks(value.situation?.code)) {
      await _session.expire(SessionEnd.accessRestricted);
      return true;
    }
    return false;
  }

  void _onSession() {
    final authenticated = _session.status == SessionStatus.authenticated;
    if (authenticated && !_wasAuthenticated) unawaited(check());
    if (!authenticated) _lastCheck = null;
    _wasAuthenticated = authenticated;
  }
}

/// El [SituationGate] de la app, ya mirando la sesion y el primer plano.
///
/// `bootstrap()` lo lee una vez despues de restaurar la sesion para que
/// arranque.
@Riverpod(keepAlive: true)
SituationGate situationGate(Ref ref) {
  final gate = SituationGate(
    session: ref.watch(sessionControllerProvider),
    profile: ref.watch(taxpayerProfileSourceProvider),
    origin: ref.watch(sessionOriginStoreProvider),
  )..start();
  ref
    ..onDispose(gate.dispose)
    ..listen(appForegroundProvider, (previous, foreground) {
      if (foreground && previous == false) gate.onForeground();
    });
  return gate;
}
