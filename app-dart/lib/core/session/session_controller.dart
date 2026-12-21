import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_origin_store.dart';
import 'package:seniat/core/session/session_revoker.dart';
import 'package:seniat/core/session/session_token_diagnostics.dart';
import 'package:seniat/core/session/token_store.dart';

/// Estado de la sesion desde el punto de vista de la navegacion.
enum SessionStatus {
  /// Todavia no se leyo el almacenamiento seguro. Es el estado del splash.
  unknown,

  /// Hay tokens persistidos.
  authenticated,

  /// No hay sesion, o se cerro.
  unauthenticated,
}

/// Si la identidad de la sesion todavia tiene que pasar por el onboarding.
///
/// Lo decide el backend con el campo `onboarding` de `/me` (verificacion
/// facial de SAIME hecha o no). Vive en `core` porque lo consulta el guard
/// del router, y la feature de auth es quien lo fija.
enum OnboardingRequirement {
  /// No se sabe todavia: no hay sesion, o `/me` no respondio. El guard no
  /// desvia a nadie con este valor, para que un `/me` caido no encierre al
  /// usuario en un flujo que quiza ya hizo.
  unknown,

  /// No hace falta: ya lo hizo, o el backend no informa el dato.
  none,

  /// Persona natural sin verificar: va al flujo "Ya tengo usuario SENIAT".
  personal,

  /// Empresa sin verificar: va al panel de la empresa.
  company,

  /// Sesion restaurada dentro de una empresa (`signin-switch`): no se muestra
  /// nada de ella hasta saber que esta activada (2026-11-25).
  companyActivation;

  /// `true` si el guard tiene que retener al usuario en el onboarding.
  bool get isPending =>
      this == personal || this == company || this == companyActivation;
}

/// Fuente de verdad de "hay sesion o no", y el evento de logout que el router
/// escucha.
///
/// Es un [ChangeNotifier] a proposito: `go_router` acepta cualquier
/// [Listenable] como `refreshListenable`, asi que el mismo objeto sirve para
/// (a) que el guard decida a donde ir y (b) que el router se re-evalue cuando
/// la sesion cambia. No hace falta un `StreamController` aparte ni
/// suscripciones que despues haya que cancelar.
///
/// Quien lo dispara:
/// - la feature de auth, al hacer login o logout explicito;
/// - el `AuthInterceptor`, con [forceLogout] cuando una request recibe 401:
///   el token opaco no se renueva, y un 401 es siempre una sesion terminada.
///
/// **Cerrar la sesion es tambien cerrarla en el servidor.** El backend admite
/// una sola sesion por usuario y canal: desde el 2026-11-16 un `signin` sobre
/// una viva la revoca (antes respondia 409), y `GET /api/auth/session/active`
/// la delata antes de entrar. Una sesion que la app abandona sin cerrar le
/// sigue sirviendo a quien tenga el token, y hace que el siguiente ingreso
/// avise de una sesion abierta que ya nadie usa. Por eso [logout] llama a
/// `POST /api/auth/logout` con el [SessionRevoker] antes de borrar el token,
/// y [replace] cierra la sesion que un login nuevo deja atras.
class SessionController extends ChangeNotifier {
  /// Crea el controlador sobre un [TokenStore].
  ///
  /// `originStore` se borra junto con el token en [logout]: un snapshot de
  /// origen sin sesion es residuo y podria rotular la sesion siguiente.
  ///
  /// `revoker` cierra la sesion en el servidor; sin el, [logout] solo borra lo
  /// local. La biometria no se toca: es un acceso del telefono, no de la
  /// sesion, y sobrevive al cierre.
  SessionController(
    this._tokenStore, {
    this._originStore,
    this._revoker,
  });

  /// Tope de espera del cierre en el servidor.
  ///
  /// El cierre es de mejor esfuerzo: sin red no se puede, y el usuario no
  /// tiene que quedarse mirando un spinner para salir de la app.
  static const revokeTimeout = Duration(seconds: 5);

  final TokenStore _tokenStore;
  final SessionOriginStore? _originStore;
  final SessionRevoker? _revoker;

  int _identityEpoch = 0;

  /// Cuantas veces cambio la identidad de la sesion en este proceso.
  ///
  /// Sube con cada login, logout y [switchIdentity]. Lo usan las caches que
  /// sobreviven a la sesion para saber que lo que guardan es de otra persona:
  /// un switch deja la sesion `authenticated`, asi que mirar solo [status] no
  /// alcanza.
  int get identityEpoch => _identityEpoch;

  SessionStatus _status = SessionStatus.unknown;

  /// Estado actual de la sesion.
  SessionStatus get status => _status;

  Completer<void>? _rotation;

  /// Termina cuando se resuelve la rotacion de token en curso, o `null` si no
  /// hay ninguna. Ver [rotatingToken].
  Future<void>? get pendingRotation => _rotation?.future;

  bool _closing = false;

  SessionEnd? _lastEnd;

  /// Por que se cerro la ultima sesion, si no la cerro la persona: lo fijan
  /// [expire] y [forceLogout]. Un ingreso nuevo y un [logout] voluntario lo
  /// borran. Lo consume quien avisa del cierre, con [takeLastEnd].
  SessionEnd? get lastEnd => _lastEnd;

  /// Devuelve [lastEnd] y lo borra, para que el aviso salga una sola vez.
  SessionEnd? takeLastEnd() {
    final end = _lastEnd;
    _lastEnd = null;
    return end;
  }

  /// `true` mientras se cierra una sesion iniciada: desde que empieza
  /// [logout] (que primero avisa al servidor) hasta que la sesion queda
  /// `unauthenticated`.
  ///
  /// Lo mira `SessionClosingOverlay` para tapar la app con «Cerrando
  /// sesión»: sin eso, el boton no responde mientras el servidor contesta, y
  /// despues las pantallas abiertas se quedan sin identidad y muestran su
  /// error durante la transicion al login.
  bool get isClosing => _closing;

  OnboardingRequirement _onboarding = OnboardingRequirement.unknown;

  /// Si la identidad actual todavia tiene que hacer el onboarding.
  ///
  /// Se fija junto con el token en [onAuthenticated] y [switchIdentity], antes
  /// de notificar: si se fijara despues, el router ya habria mandado al
  /// usuario al Inicio y lo sacaria de ahi un instante mas tarde.
  OnboardingRequirement get onboarding => _onboarding;

  /// Lee el almacenamiento seguro y fija el estado inicial.
  ///
  /// Se llama una vez desde `bootstrap()`. Mientras no termine, el estado es
  /// [SessionStatus.unknown] y el router muestra el splash: asi evitamos el
  /// parpadeo de mandar al login a alguien que si tenia sesion guardada.
  ///
  /// **Nunca propaga.** Se llama antes del primer frame, asi que una excepcion
  /// aca deja la app en negro sin ninguna pista para el usuario. Y el Keychain
  /// falla de verdad: entitlement faltante, dispositivo bloqueado, item
  /// corrupto tras una restauracion de backup. Ante cualquiera de esos casos la
  /// respuesta correcta es la misma que "no hay sesion": mandar al login, que
  /// es una pantalla desde la cual el usuario puede seguir.
  Future<void> restore() async {
    try {
      final tokens = await _tokenStore.read();
      if (tokens != null) {
        debugLogSessionToken(
          event: 'sesión restaurada',
          accessToken: tokens.accessToken,
        );
      }
      _setStatus(
        tokens == null
            ? SessionStatus.unauthenticated
            : SessionStatus.authenticated,
      );
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'core/session',
          context: ErrorDescription(
            'leyendo la sesion persistida al arrancar',
          ),
        ),
      );
      _setStatus(SessionStatus.unauthenticated);
    }
  }

  /// Persiste [tokens] y marca la sesion como activa.
  ///
  /// [onboarding] queda fijado antes de notificar. Sin el se conserva el que
  /// habia: es el caso de las sesiones de demo de los flujos de activacion,
  /// que arrancan desde `unknown` y no desvian a nadie.
  Future<void> onAuthenticated(
    AuthTokens tokens, {
    OnboardingRequirement? onboarding,
  }) async {
    await _tokenStore.save(tokens);
    debugLogSessionToken(
      event: 'sesión iniciada',
      accessToken: tokens.accessToken,
    );
    _identityEpoch++;
    _lastEnd = null;
    final changed =
        _status != SessionStatus.authenticated ||
        (onboarding != null && onboarding != _onboarding);
    _onboarding = onboarding ?? _onboarding;
    _status = SessionStatus.authenticated;
    if (changed) notifyListeners();
  }

  /// Abre la sesion de [tokens] en lugar de la que hubiera guardada, y cierra
  /// en el servidor la anterior.
  ///
  /// Es el camino de un login con clave y de las sesiones que entrega el
  /// backend al terminar un onboarding o una recuperacion. No el de un
  /// refresh: el token renovado es de la **misma** sesion, y cerrarla con el
  /// viejo la tumbaria.
  ///
  /// La anterior queda huerfana si no se cierra: es el caso del onboarding de
  /// empresa, donde la persona inicia sesion encima de la de la empresa, y la
  /// empresa no podria volver a entrar en `MOBILE` hasta que venciera. Cerrarla
  /// es inocuo cuando el backend ya la reemplazo (mismo usuario): `logout`
  /// compara el `sid` y un token de una sesion anterior no cierra la vigente.
  ///
  /// El cierre sale sin esperar: la sesion nueva ya esta abierta y el usuario
  /// no tiene por que esperar a la red para ver su Inicio.
  Future<void> replace(
    AuthTokens tokens, {
    OnboardingRequirement? onboarding,
  }) async {
    final previous = await _storedAccessToken();
    await onAuthenticated(tokens, onboarding: onboarding);
    if (previous != null && previous != tokens.accessToken) {
      unawaited(revoke(previous));
    }
  }

  /// Cierra en el servidor la sesion de [accessToken], sin tocar la local.
  ///
  /// Lo usa auth cuando `signin` ya abrio una sesion que la app no va a
  /// guardar —`/me` fallo, o el camino de ingreso rechazo la cuenta—: sin
  /// cerrarla, seguiria viva en el servidor y el siguiente intento del mismo
  /// usuario veria el aviso de sesion abierta (hasta el 2026-11-16, un 409).
  ///
  /// Devuelve `true` si el servidor confirmo que la sesion ya no existe.
  /// **Nunca lanza** y no espera mas de [revokeTimeout].
  Future<bool> revoke(String accessToken) async {
    final revoker = _revoker;
    if (revoker == null) return false;
    try {
      return await revoker(accessToken).timeout(revokeTimeout);
    } on Object {
      return false;
    }
  }

  /// Actualiza el requisito de onboarding de la sesion actual.
  ///
  /// Lo usan la restauracion de sesion —el perfil llega despues que el token—
  /// y el final del flujo de activacion, que lo da por cumplido sin esperar a
  /// un token nuevo. Sin sesion no hace nada: el valor se perderia en el
  /// proximo [logout] de todos modos y solo provocaria un redirect de mas.
  void updateOnboarding(OnboardingRequirement onboarding) {
    if (_status != SessionStatus.authenticated) return;
    if (_onboarding == onboarding) return;
    _onboarding = onboarding;
    notifyListeners();
  }

  /// Corre [rotate], que cambia el token de la sesion con `signin-switch` o
  /// `signin-back`, y avisa al `AuthInterceptor` mientras dura.
  ///
  /// El servidor invalida el token anterior en cuanto responde la rotacion,
  /// pero la app guarda el nuevo recien en [switchIdentity], despues de pedir
  /// el `/me` de la identidad nueva. En ese intervalo cualquier request con el
  /// token guardado recibiria 401 y cerraria la sesion: con
  /// [pendingRotation] el interceptor la hace esperar y la manda con el
  /// token nuevo. [rotate] tiene que incluir el [switchIdentity].
  ///
  /// Una rotacion a la vez: una segunda espera a la primera.
  Future<T> rotatingToken<T>(Future<T> Function() rotate) async {
    while (_rotation != null) {
      await _rotation!.future;
    }
    final rotation = Completer<void>();
    _rotation = rotation;
    try {
      return await rotate();
    } finally {
      _rotation = null;
      rotation.complete();
    }
  }

  /// Reemplaza el token por el de otra identidad sin cerrar la sesion.
  ///
  /// Es el camino de `signin-switch` y `signin-back`. **No pasa por
  /// `unauthenticated`**: si pasara, el router mandaria al login por un
  /// frame y el perfil activo se reiniciaria.
  ///
  /// [onPersisted] corre con el token ya guardado y antes de notificar. Ahi es
  /// donde auth publica el usuario nuevo, para que quien se reconstruya con la
  /// notificacion ya vea token e identidad del mismo lado.
  Future<void> switchIdentity(
    AuthTokens tokens, {
    void Function()? onPersisted,
    OnboardingRequirement onboarding = OnboardingRequirement.unknown,
  }) async {
    await _tokenStore.save(tokens);
    debugLogSessionToken(
      event: 'identidad cambiada',
      accessToken: tokens.accessToken,
    );
    _onboarding = onboarding;
    onPersisted?.call();
    _identityEpoch++;
    notifyListeners();
  }

  /// Cierra la sesion por accion del usuario.
  ///
  /// Primero la cierra en el servidor (`POST /api/auth/logout`) y despues
  /// borra lo local. La biometria no se toca: la llave del telefono abre una
  /// sesion nueva con un reto, no depende de esta.
  ///
  /// Si el servidor no responde —sin red, 5xx—, igual sale: no se puede
  /// retener a alguien que quiere irse. La sesion queda viva en el servidor
  /// hasta que venza; el proximo `signin` del canal la reemplaza.
  Future<void> logout() {
    _lastEnd = null;
    return _close();
  }

  /// Cierra la sesion porque vencio en el reloj del telefono, sin esperar a
  /// que una request reciba 401 ([reason] queda en [lastEnd]).
  ///
  /// Lo llama `SessionExpiryWatcher` al llegar al vencimiento por
  /// inactividad o al tope de 8 horas: asi la persona no se queda mirando
  /// datos de una sesion que ya no sirve. Sin sesion no hace nada.
  Future<void> expire(SessionEnd reason) async {
    if (_status != SessionStatus.authenticated) return;
    _lastEnd = reason;
    await _close();
  }

  /// Comun a todos los cierres: el servidor primero, despues lo local.
  Future<void> _close() async {
    final closing = _status == SessionStatus.authenticated && !_closing;
    if (closing) {
      _closing = true;
      notifyListeners();
    }
    try {
      final token = await _storedAccessToken();
      if (token != null) await revoke(token);
      await _tokenStore.clear();
      await _originStore?.clear();
    } on Object {
      // Sin poder borrar el token la sesion sigue abierta, como antes de
      // existir [isClosing]; solo se levanta el «Cerrando sesión».
      if (closing) {
        _closing = false;
        notifyListeners();
      }
      rethrow;
    }
    _identityEpoch++;
    _onboarding = OnboardingRequirement.unknown;
    if (closing) _closing = false;
    // Una sola notificacion para los dos cambios: quien escucha ve la sesion
    // cerrada y el cierre terminado a la vez.
    if (_status != SessionStatus.unauthenticated) {
      _setStatus(SessionStatus.unauthenticated);
    } else if (closing) {
      notifyListeners();
    }
  }

  /// Cierra la sesion porque el servidor ya no la reconoce (un 401).
  ///
  /// Identico a [logout] en efecto, salvo que deja [reason] en [lastEnd] para
  /// explicar el cierre: [SessionEnd.ended], o [SessionEnd.accessRestricted]
  /// si el 401 dice que la situacion del contribuyente ya no le permite
  /// operar. Si ya habia un motivo (el reloj vencio y una request en vuelo
  /// recibio el 401 a la vez), se conserva, salvo ante la situacion
  /// bloqueada (ver [markAccessRestricted]). Durante un cierre voluntario no
  /// agrega nada: el 401 de una request que salio antes de un [logout] no es
  /// motivo para avisar.
  Future<void> forceLogout([SessionEnd reason = SessionEnd.ended]) {
    if (_status == SessionStatus.authenticated && !_closing) {
      _lastEnd ??= reason;
    }
    if (reason == SessionEnd.accessRestricted) markAccessRestricted();
    return _close();
  }

  /// Cambia a [SessionEnd.accessRestricted] el motivo de un cierre que la
  /// persona no pidio, aunque ya este en curso o haya terminado.
  ///
  /// api-gateway solo marca la peticion que corta la sesion; las que
  /// salieron a la vez reciben el 401 generico y pueden llegar antes. Sin
  /// esto, el aviso diria «Tu sesión terminó» y el siguiente ingreso
  /// fallaria sin explicacion. Gana tambien sobre el vencimiento del reloj:
  /// volver a entrar no va a servir. Sin motivo (cierre voluntario, o el
  /// aviso ya se mostro) no hace nada.
  void markAccessRestricted() {
    if (_lastEnd != null) _lastEnd = SessionEnd.accessRestricted;
  }

  /// Token guardado, o `null` si no hay o si el Keychain falla: no poder
  /// leerlo no puede impedir cerrar ni abrir una sesion.
  Future<String?> _storedAccessToken() async {
    try {
      return await _tokenStore.readAccessToken();
    } on Object {
      return null;
    }
  }

  void _setStatus(SessionStatus next) {
    if (_status == next) return;
    _status = next;
    notifyListeners();
  }
}
