import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/password_login_marker.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';

part 'auth_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod para este provider.
///
/// El default de Riverpod 3 es **reintentos ilimitados** ante cualquier fallo,
/// con backoff de 200ms a 6,4s. Sobre un `build()` que pega a la red eso es
/// demasiado: cada reintento del provider dispara ademas los 3 intentos del
/// `RetryInterceptor`, y sin conexion la app quedaria golpeando la red para
/// siempre en segundo plano. Aca la recuperacion es explicita: el boton
/// "Reintentar" de la pantalla invalida el provider.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Decide si la cuenta que acaba de entrar puede seguir por el camino desde
/// el que se inicio sesion.
///
/// Recibe la cuenta, tal como la devolvio `/me`, y su requisito de
/// onboarding. Devuelve el fallo a mostrar si la rechaza, o `null` si la
/// acepta. Ver [AuthNotifier.login].
typedef LoginGate = Failure? Function(
  User user,
  OnboardingRequirement onboarding,
);

/// Pregunta a la persona si sigue con un ingreso que cerrara la sesion que su
/// usuario ya tiene abierta en la app. Devuelve `true` para seguir.
///
/// La provee la pantalla, que es la que puede mostrar algo. Ver
/// [AuthNotifier.login].
typedef ConfirmSessionReplace = Future<bool> Function();

/// Orquesta el login, el logout y la restauracion de sesion.
///
/// Llama al repositorio **directamente**, sin clases `UseCase` intermedias: no
/// hay logica que combinar, solo delegacion. Ver la regla en CLAUDE.md.
///
/// Division de responsabilidades con `SessionController` (core):
/// - `SessionController` es el duenio del token y de "hay sesion o no". Es lo
///   que mira el router.
/// - `AuthNotifier` es el duenio del **usuario** y de los estados que la UI
///   necesita pintar (cargando, error con mensaje).
///
/// Ninguno de los dos navega. Al cambiar la sesion, el router reacciona solo.
///
/// **Ojo con el nombre del provider generado:** `riverpod_generator` le saca el
/// sufijo `Notifier` al nombre de la clase, asi que el provider se llama
/// `authProvider`, no `authNotifierProvider`.
// keepAlive: es estado de sesion a nivel app. Con autoDispose, el momento en
// que login se desmonta y home todavia no se monta dejaria al notifier sin
// oyentes: se destruiria y al reconstruirse volveria a pedir GET /api/auth/me,
// mostrando un spinner justo despues de un login exitoso.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class AuthNotifier extends _$AuthNotifier {
  /// Mensaje cuando el codigo del captcha no coincide con la imagen.
  static const wrongCaptchaMessage =
      'El código de verificación no coincide. Intenta de nuevo.';

  /// Mensaje cuando se intenta entrar sin un desafio de captcha cargado.
  static const missingCaptchaMessage =
      'No pudimos cargar el código de verificación. Refréscalo e intenta '
      'de nuevo.';

  AuthRepository get _repository => ref.read(authRepositoryProvider);
  SessionController get _session => ref.read(sessionControllerProvider);

  /// Sesion que seguia abierta cuando empezo el login en curso, si la habia.
  ///
  /// El onboarding de empresa inicia sesion con la persona **encima** de la
  /// sesion de la empresa. Si ese login falla, la de la empresa sigue intacta
  /// y su error tiene que poder descartarse volviendo a ella: ver
  /// [dismissError].
  AuthState? _sessionBeforeLogin;

  @override
  Future<AuthState> build() async {
    ref.listen<SignInLock?>(signInLockoutProvider, _onLockoutChanged);
    _sessionBeforeLogin = null;
    // Fija el aviso automatico de biometria con la sesion del arranque: ver
    // [BiometricAutoPrompt]. Leer (no modificar) es lo que Riverpod permite
    // durante el build.
    ref.read(biometricAutoPromptProvider);

    // Al arrancar, `bootstrap()` ya restauro el estado de sesion desde el
    // almacenamiento seguro. Si no hay token, no hace falta preguntar al
    // backend quien es el usuario.
    if (_session.status != SessionStatus.authenticated) {
      return const AuthState.unauthenticated();
    }

    return switch (await _loadUser()) {
      Success(:final value) => _publishRestored(value, companyVerified: false),

      // Solo un 401/403 cierra la sesion: ahi el token efectivamente no sirve.
      // Con la sesion pasada de su tope, este es el camino normal, no una
      // anomalia.
      Error(failure: UnauthorizedFailure()) => await _clearSession(),

      // Cualquier otro fallo (sin red, 5xx) deja la sesion intacta y propaga el
      // Failure como AsyncError. Borrar el token aca seria hostil: abrir la app
      // sin conexion expulsaria al usuario a un login que tampoco puede
      // completar. La sesion sigue valida; lo que falta es el perfil, y la
      // pantalla ofrece reintentar.
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Relee `GET /api/auth/me` sin pasar por la carga y devuelve si se pudo.
  ///
  /// Lo usa quien acaba de renovar el token para traer las empresas nuevas
  /// (una invitacion aceptada): con `invalidate` la sesion pasaria por
  /// "cargando" y las pantallas que dependen de la identidad parpadearian.
  /// Solo publica si la sesion sigue siendo de la misma persona; un fallo
  /// deja todo como estaba.
  Future<bool> reloadUser() async {
    final before = state.value;
    if (before is! AuthAuthenticated) return false;
    final result = await _loadUser();
    if (!ref.mounted) return false;
    final current = state.value;
    if (result case Success(:final value)
        when current is AuthAuthenticated && current.user.id == value.id) {
      state = AsyncData(
        _publishRestored(
          value,
          companyVerified:
              _session.onboarding != OnboardingRequirement.companyActivation,
        ),
      );
      return true;
    }
    return false;
  }

  /// Publica el usuario de una sesion restaurada y su requisito de onboarding.
  ///
  /// Al reabrir la app el token llega antes que el perfil, asi que el router
  /// ya pudo haber mandado al usuario al Inicio: el requisito se fija aca y el
  /// guard lo saca de ahi si el onboarding esta pendiente.
  ///
  /// [companyVerified] dice si ya se sabe que la empresa de una sesion de
  /// `signin-switch` esta activada: ver [_onboardingOf].
  AuthState _publishRestored(User user, {required bool companyVerified}) {
    _session.updateOnboarding(
      _onboardingOf(user, companyVerified: companyVerified),
    );
    return AuthState.authenticated(user);
  }

  /// Requisito de onboarding de [user], segun el backend y la marca local.
  ///
  /// **Una empresa no lee ni el claim ni la marca** (2026-10-29). Para una
  /// J/G el claim es "la cedula paso SAIME", y una empresa nunca pasa: con el
  /// claim, la empresa recien activada volveria al onboarding en cada login.
  /// Quien entra directo con el usuario de la empresa no dice quien opera, asi
  /// que siempre va al panel a escribir su cedula. La sesion a la que se
  /// cambio una persona (`signin-switch`, con cuenta de origen) entra directo:
  /// esa persona ya se identifico. Entra si la empresa esta activada, que el
  /// cambio de perfil comprueba antes de pedirla; al reabrir la app no se sabe
  /// ([companyVerified] en `false`) y el guard lo comprueba primero.
  ///
  /// En una persona, la marca existe porque el claim se calcula al emitir el
  /// JWT: quien acaba de terminar el flujo sigue con un token que dice que no
  /// lo hizo. Cuando el backend ya lo confirma, la marca sobra y se borra.
  OnboardingRequirement _onboardingOf(
    User user, {
    bool companyVerified = true,
  }) {
    if (user.taxpayer?.isLegalEntity ?? false) {
      if (!user.links.isSwitched) return OnboardingRequirement.company;
      return companyVerified
          ? OnboardingRequirement.none
          : OnboardingRequirement.companyActivation;
    }

    final preferences = ref.read(appPreferencesProvider);
    final rif = user.taxpayer?.rif;
    if (user.hasCompletedOnboarding) {
      if (rif != null) {
        unawaited(
          preferences.saveOnboardingCompleted(rif, completed: false),
        );
      }
      return OnboardingRequirement.none;
    }
    if (rif != null && preferences.hasCompletedOnboarding(rif)) {
      return OnboardingRequirement.none;
    }
    return OnboardingRequirement.personal;
  }

  /// Intenta iniciar sesion con [username], [password] y, si hace falta, el
  /// codigo de captcha.
  ///
  /// El `423 USER_ACCOUNT_LOCKED` bloquea a [username] en [SignInLockout]
  /// durante lo que dijo el servidor; un ingreso exitoso lo limpia. Las
  /// pantallas leen el bloqueo de ahi, no del error.
  ///
  /// **El captcha va solo si [CaptchaGate] esta encendido** (captcha por
  /// riesgo, 2026-11-23): el backend lo pide despues de dos intentos fallidos
  /// con `captchaRequired` en el error, o con `400 CAPTCHA_REQUIRED`. Todo
  /// error de `signin` pasa por [CaptchaGate.observe], que es lo que hace
  /// aparecer el campo en la pantalla. Sin captcha, [captchaCode] se ignora y
  /// el paso 1 no existe.
  ///
  /// Son **hasta tres llamadas al backend en orden**, y el orden importa:
  ///
  /// 1. `POST /api/captcha` verifica [captchaCode] contra la imagen. Un codigo
  ///    incorrecto se resuelve aca, **sin gastar el desafio ni el intento de
  ///    login**: el token sigue vivo y el usuario puede corregir lo que
  ///    escribio sin que la imagen cambie.
  /// 2. `GET /api/auth/session/active`, solo con [confirmReplace]: un `signin`
  ///    sobre una sesion viva del mismo usuario en la app la cierra (desde el
  ///    2026-11-16; antes respondia 409). Si la hay, [confirmReplace] le
  ///    pregunta a la persona. Si dice que no, no se manda nada mas, el estado
  ///    vuelve a como estaba antes del intento, sin error, y se pide un
  ///    desafio nuevo. Si la consulta falla se sigue sin preguntar: solo sirve
  ///    para avisar, y `signin` funciona igual sin ella.
  /// 3. `POST /api/auth/signin` recien entonces manda las credenciales, con
  ///    el mismo captcha: sigue verificado y sin consumir mientras la hoja
  ///    esta abierta, y `signin` no le revisa los 300 s de vigencia.
  ///
  /// Sin [confirmReplace] se salta el paso 2. Las dos pantallas de ingreso lo
  /// pasan; el default existe para los tests que no miran este paso.
  ///
  /// El desafio se renueva despues de cualquier desenlace del paso 3, incluido
  /// el exitoso: `signin` consume el token y lo borra del servidor, asi que
  /// reintentar con el mismo produciria un error que no dice nada sobre las
  /// credenciales. La excepcion son los `503` de [RiskCaptcha.keepsToken],
  /// que no lo consumen.
  ///
  /// Con [rememberUser] en `true` se guarda el nombre de usuario, para
  /// precargar el campo; con `false` se olvida. **Nunca la clave.** La
  /// biometria no depende de esta casilla: se apaga en Perfil o por D3.
  ///
  /// Con [claimsDevice] (solo el login general) la biometria del telefono
  /// queda solo para quien acaba de entrar: si era de otra cuenta, se olvida
  /// (D3 del diseno). El login de empresa no la pasa: quien opera una empresa
  /// no pierde su biometria por entrar con el usuario de la empresa.
  ///
  /// [gate] filtra la cuenta segun el camino desde el que se entra: el acceso
  /// de "la empresa ya tiene usuario" no acepta a una persona natural que
  /// tiene su propio onboarding pendiente. Si la rechaza, la sesion **no
  /// llega a abrirse**: no se guarda el token ni el usuario recordado.
  ///
  /// Devuelve `true` solo si este intento abrio la sesion. Quien llama tiene
  /// que decidir con eso y no con el estado: al cancelar el aviso encima de
  /// otra sesion —la de la empresa, cuando entra quien la opera— el estado
  /// vuelve a esa sesion, autenticado y sin error, y no hubo ingreso.
  Future<bool> login({
    required String username,
    required String password,
    String captchaCode = '',
    bool rememberUser = false,
    LoginGate? gate,
    ConfirmSessionReplace? confirmReplace,
    bool claimsDevice = false,
  }) async {
    // Antes del captcha y del aviso de sesion abierta: en un entorno que
    // bloquea no se gasta el desafio ni se consulta al backend. La hoja ya
    // explico el bloqueo y la pantalla lo muestra.
    if (!await _environmentAllows()) return false;

    _sessionBeforeLogin = _session.status == SessionStatus.authenticated
        ? state.value
        : null;

    // Sin el aviso no se lee el captcha: nadie lo esta mostrando, y leer el
    // provider lo crearia solo para pedir un desafio que nadie va a ver.
    final withCaptcha = ref.read(captchaGateProvider);
    final challenge = withCaptcha ? ref.read(captchaProvider).value : null;
    if (withCaptcha && challenge == null) {
      state = AsyncValue.error(
        const ValidationFailure(message: missingCaptchaMessage),
        StackTrace.current,
      );
      return false;
    }

    state = const AsyncValue.loading();

    if (challenge != null &&
        !await _verifyCaptcha(challenge.token, captchaCode)) {
      return false;
    }

    if (confirmReplace != null &&
        !await _confirmsReplace(username, confirmReplace)) {
      // El captcha quedo verificado y sin usar. Se cambia igual: la pantalla
      // borra el codigo escrito, y uno nuevo deja el proximo intento igual
      // que cualquier otro.
      if (challenge != null) await _refreshCaptcha();
      _restoreBeforeLogin();
      return false;
    }

    final result = await _repository.login(
      username: username,
      password: password,
      captchaToken: challenge?.token,
    );

    // El captcha se consumio con el signin, salga bien o mal, salvo en los
    // `503` que lo dejan sin usar.
    final keepsToken = switch (result) {
      Error(:final failure) => RiskCaptcha.keepsToken(failure),
      Success() => false,
    };
    if (challenge != null && !keepsToken) await _refreshCaptcha();

    final lockout = ref.read(signInLockoutProvider.notifier);
    switch (result) {
      case Success(:final value):
        // Un `signin` exitoso reinicia el conteo del backend. No es un
        // vencimiento: el captcha ya se renovo arriba.
        _clearingLockout = true;
        lockout.clear();
        _clearingLockout = false;
        await _completeLogin(
          value,
          rememberUser ? username : null,
          gate: gate,
          claimsDevice: claimsDevice,
          markPasswordOffer: claimsDevice,
          passwordForLink: claimsDevice ? password : null,
        );
        // El gate o `/me` pueden haberla rechazado: ahi queda en error.
        return !state.hasError;
      case Error(:final failure):
        ref.read(captchaGateProvider.notifier).observe(failure);
        if (failure case RateLimitedFailure(
          code: SignInLockoutCodes.locked,
          :final retryAfter,
        )) {
          lockout.lock(username, retryAfter ?? SignInLockoutCodes.fallback);
        }
        state = AsyncValue.error(failure, StackTrace.current);
        return false;
    }
  }

  /// Consulta el entorno antes de un ingreso (SEG-APP-003-01). `false` si lo
  /// bloquea o si la persona no acepto el aviso de root.
  Future<bool> _environmentAllows() =>
      ref.read(environmentCheckProvider.notifier).checkBeforeSensitive();

  /// Verifica [code] contra el desafio [token] con `POST /api/captcha`.
  ///
  /// Si no coincide o el desafio ya no sirve, deja el error en el estado y
  /// devuelve `false`.
  Future<bool> _verifyCaptcha(String token, String code) async {
    switch (await ref
        .read(captchaRepositoryProvider)
        .verifyCaptcha(
          token: token,
          code: code,
        )) {
      case Success(value: false):
        // El token sigue vivo: no se refresca el desafio, porque cambiarle la
        // imagen a quien solo se equivoco al transcribirla es hostil.
        state = AsyncValue.error(
          const ValidationFailure(message: wrongCaptchaMessage),
          StackTrace.current,
        );
        return false;
      case Error(:final failure):
        // Token inexistente o vencido: el desafio ya no sirve para nada.
        await _refreshCaptcha();
        state = AsyncValue.error(failure, StackTrace.current);
        return false;
      case Success():
        return true;
    }
  }

  /// `true` si el ingreso de [username] puede seguir: no tiene sesion abierta,
  /// la consulta fallo, o [confirm] dijo que si.
  Future<bool> _confirmsReplace(
    String username,
    ConfirmSessionReplace confirm,
  ) async {
    switch (await _repository.hasActiveSession(username)) {
      case Success(value: true):
        return confirm();
      case Success():
        return true;
      case Error(:final failure):
        debugLog(
          'auth.login',
          'session/active fallo ($failure, '
              '${failure.code ?? 'sin code'}): se sigue sin aviso',
        );
        return true;
    }
  }

  /// Deja el estado como estaba antes del intento, sin error: es lo que pasa
  /// cuando la persona decide no cerrar su otra sesion.
  ///
  /// Con una sesion abierta debajo —la de la empresa, cuando entra quien la
  /// opera— se vuelve a ella. Si no se supiera cual era, se recarga.
  void _restoreBeforeLogin() {
    if (_session.status != SessionStatus.authenticated) {
      state = const AsyncValue.data(AuthState.unauthenticated());
      return;
    }
    final before = _sessionBeforeLogin;
    if (before == null) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncValue.data(before);
  }

  /// Averigua quien entro, resuelve el "recordarme" y persiste la sesion.
  ///
  /// El perfil se pide **antes** de guardar el token, con el header explicito
  /// (`userFor`), por dos razones:
  ///
  /// - el router necesita saber si el onboarding esta pendiente en el mismo
  ///   momento en que la sesion se abre; guardando primero, el usuario veria
  ///   el Inicio un instante antes de ser llevado al onboarding;
  /// - si `/me` falla no queda nada guardado, y el usuario reintenta desde el
  ///   login en vez de quedar con una sesion abierta y sin perfil.
  ///
  /// El [gate] se evalua en ese mismo hueco, antes de tocar nada: el origen
  /// guardado, el "recordarme" y la sesion.
  ///
  /// Cuando no se guarda nada, la sesion que `signin` ya abrio en el servidor
  /// se cierra con `logout`: el backend admite una sola por usuario y canal,
  /// y sin cerrarla seguiria viva hasta vencer y el reintento avisaria de una
  /// sesion abierta que nadie usa (hasta el 2026-11-16, un 409).
  Future<void> _completeLogin(
    AuthTokens tokens,
    String? rememberedUser, {
    LoginGate? gate,
    bool claimsDevice = false,
    bool markPasswordOffer = false,
    String? passwordForLink,
  }) async {
    switch (await _repository.userFor(tokens)) {
      case Success(:final value):
        final onboarding = _onboardingOf(value);
        final rejection = gate?.call(value, onboarding);
        if (rejection != null) {
          await _session.revoke(tokens.accessToken);
          state = AsyncValue.error(rejection, StackTrace.current);
          return;
        }
        final user = await _withOrigin(value);
        await _remember(rememberedUser);
        if (claimsDevice) {
          await ref.read(phoneLinkServiceProvider).keepOnlyFor(value.username);
        }
        if (markPasswordOffer) {
          await ref
              .read(phoneLinkServiceProvider)
              .afterPasswordLogin(value.username);
          ref.read(passwordLoginMarkerProvider.notifier).mark(value.username);
          if (passwordForLink != null &&
              !(value.taxpayer?.isLegalEntity ?? false)) {
            ref.read(pendingBiometricPasswordProvider).hold(passwordForLink);
          }
        }
        // Persistir el token dispara el notifyListeners que hace que el
        // router salga del login, ya con el destino resuelto. `replace`
        // cierra ademas en el servidor la sesion que hubiera abierta.
        await _session.replace(tokens, onboarding: onboarding);
        _sessionBeforeLogin = null;
        state = AsyncValue.data(AuthState.authenticated(user));
      case Error(:final failure):
        await _session.revoke(tokens.accessToken);
        state = AsyncValue.error(failure, StackTrace.current);
    }
  }

  /// Abre la sesion con [tokens] que no salieron de `signin`: los del cierre
  /// de "Soy nuevo", que crea la cuenta y la devuelve ya iniciada, o los del
  /// onboarding pendiente de quien ya habia iniciado sesion.
  ///
  /// Hace lo mismo que un login (perfil, origen y sesion), sin captcha.
  /// Devuelve el fallo de `/me` si lo hubo: en ese caso no se guarda nada y
  /// la persona puede entrar desde el login.
  ///
  /// Sin [keepRemembered] olvida el usuario recordado, como un login sin
  /// "recordarme". Con [keepRemembered] lo conserva: es la misma persona que
  /// ya habia entrado, y el login la habia recordado o no a pedido suyo.
  Future<Failure?> adoptSession(
    AuthTokens tokens, {
    bool keepRemembered = false,
  }) async {
    _sessionBeforeLogin = null;
    await _completeLogin(
      tokens,
      keepRemembered
          ? ref.read(appPreferencesProvider).rememberedUsername
          : null,
    );
    return switch (state) {
      AsyncError(:final error) => failureOf(error),
      _ => null,
    };
  }

  /// `true` mientras un ingreso exitoso borra el bloqueo, para que
  /// [_onLockoutChanged] no lo tome por un vencimiento.
  bool _clearingLockout = false;

  /// Al vencer el bloqueo temporal pide otro captcha, si se esta mostrando.
  ///
  /// El desafio que se pidio tras el 423 vive 300 s, lo mismo que el
  /// bloqueo: al terminar la cuenta regresiva ya no sirve, y el primer
  /// intento fallaria por «captcha vencido».
  void _onLockoutChanged(SignInLock? previous, SignInLock? next) {
    if (previous == null || next != null || _clearingLockout) return;
    if (ref.read(captchaGateProvider)) unawaited(_refreshCaptcha());
  }

  /// Pide un desafio nuevo, sin dejar que su fallo tape el del login.
  ///
  /// Si el captcha no se puede renovar, eso aparece en la pantalla como estado
  /// del propio captcha; el error que interesa mostrar arriba es el del intento
  /// de ingreso.
  Future<void> _refreshCaptcha() =>
      ref.read(captchaProvider.notifier).refresh();

  /// Guarda o borra el usuario recordado. Nunca la clave.
  Future<void> _remember(String? username) =>
      ref.read(appPreferencesProvider).saveRememberedUsername(username);

  /// Usuario duenio de la biometria de este telefono, si se puede entrar con
  /// ella: hay registro y el telefono tiene huella o rostro. Si no, `null`.
  Future<String?> biometricUsername() async {
    final signin = ref.read(biometricSigninProvider);
    if (!await signin.canUnlock()) return null;
    return (await signin.record())?.username;
  }

  /// Entra con la llave del telefono: reto, biometria y sesion nueva.
  ///
  /// Antes, como el login con clave, pregunta si hay otra sesion abierta del
  /// mismo usuario ([confirmReplace]); si la persona no confirma, no se pide
  /// la biometria. El resto es el mismo cierre que el login: `/me`, requisito
  /// de onboarding y `replace`. Los desenlaces:
  ///
  /// - **Cancelar el aviso del sistema:** nada; cancelar no es un error.
  /// - **La llave ya no sirve** (cambio la biometria o el backend la
  ///   rechazo): `BiometricSignin` ya la borro; queda un
  ///   [UnauthorizedFailure] con el mensaje para la persona.
  /// - **Otro fallo** (sin red, 503, la cuenta no puede entrar): el error,
  ///   y la llave se conserva.
  ///
  /// Devuelve `true` solo si este intento abrio la sesion.
  Future<bool> loginWithBiometrics({
    ConfirmSessionReplace? confirmReplace,
  }) async {
    // Antes del registro: con el entorno frenado no se abre el dialogo
    // biometrico.
    if (!await _environmentAllows()) return false;
    final signin = ref.read(biometricSigninProvider);
    final record = await signin.record();
    if (record == null) return false;
    _sessionBeforeLogin = _session.status == SessionStatus.authenticated
        ? state.value
        : null;

    state = const AsyncValue.loading();
    if (confirmReplace != null &&
        !await _confirmsReplace(record.username, confirmReplace)) {
      _restoreBeforeLogin();
      return false;
    }

    switch (await signin.unlock()) {
      case BiometricUnlocked(:final tokens):
        // Mismo cierre que el login con clave. La biometria ya es de esta
        // cuenta: no hace falta reclamar el telefono.
        await _completeLogin(
          tokens,
          ref.read(appPreferencesProvider).rememberedUsername,
        );
        return !state.hasError;
      case BiometricUnlockCancelled():
        _restoreBeforeLogin();
        return false;
      case BiometricUnlockRevoked(:final message):
        state = AsyncValue.error(
          UnauthorizedFailure(message: message),
          StackTrace.current,
        );
        return false;
      case BiometricUnlockFailed(:final failure):
        state = AsyncValue.error(failure, StackTrace.current);
        return false;
    }
  }

  /// Pide `/me` y completa el origen con el snapshot guardado.
  ///
  /// Si el token no viene de un switch, borra un snapshot que haya quedado
  /// de antes: es residuo de otra sesion.
  Future<Result<User>> _loadUser() async {
    final result = await _repository.currentUser();
    if (result case Success(:final value)) {
      return Success(await _withOrigin(value));
    }
    return result;
  }

  Future<User> _withOrigin(User user) async {
    final store = ref.read(sessionOriginStoreProvider);
    final origin = user.links.origin;
    if (origin == null) {
      await store.clear();
      return user;
    }
    return user.withLinks(
      user.links.withOrigin(origin.mergedWith(await store.read())),
    );
  }

  /// Cambia la sesion a la empresa [rif] con `signin-switch`.
  ///
  /// El orden es el que hace que un fallo no deje nada a medias:
  /// 1. `signin-switch` con el token actual.
  /// 2. `/me` con el token **nuevo, todavia sin guardar** (`userFor`).
  /// 3. Si se sale de la cuenta de origen, se guarda su snapshot.
  /// 4. `SessionController.switchIdentity` guarda el token y, antes de
  ///    notificar, se publica el usuario nuevo.
  ///
  /// Un `Error` en 1 no toca nada. Desde el token opaco, el servidor invalida
  /// el token anterior en cuanto 1 responde: un `Error` en 2 deja la sesion
  /// con un token que ya no sirve, y la primera request la cierra con su 401.
  /// Los cuatro pasos corren dentro de `SessionController.rotatingToken`,
  /// para que las requests de ese intervalo esperen al token nuevo en vez de
  /// cerrar la sesion.
  Future<Result<void>> switchTo(String rif) async {
    final current = state.value;
    if (current is! AuthAuthenticated) return const Error(_noSession);

    return _session.rotatingToken(() async {
      final tokens = await _repository.switchTo(rif);
      if (tokens case Error(:final failure)) return Error(failure);
      final newTokens = (tokens as Success<AuthTokens>).value;

      final user = await _repository.userFor(newTokens);
      if (user case Error(:final failure)) return Error(failure);

      if (!current.user.links.isSwitched) {
        final me = current.user;
        await ref
            .read(sessionOriginStoreProvider)
            .save(
              SessionOrigin(
                username: me.username,
                displayName: me.taxpayer?.displayName,
                rif: me.taxpayer?.rif,
                isLegalEntity: me.taxpayer?.isLegalEntity ?? false,
              ),
            );
      }
      final published = await _withOrigin((user as Success<User>).value);
      await _session.switchIdentity(
        newTokens,
        onboarding: _onboardingOf(published),
        onPersisted: () =>
            state = AsyncValue.data(AuthState.authenticated(published)),
      );
      return const Success(null);
    });
  }

  /// Vuelve al usuario de origen con `signin-back`. Mismo orden que
  /// [switchTo], tambien dentro de la rotacion; al final se borra el
  /// snapshot.
  ///
  /// Si el backend dice que la sesion no viene de un switch, el estado local
  /// estaba desfasado: se vuelve a pedir `/me` para alinearlo.
  Future<Result<void>> back() => _session.rotatingToken(() async {
    final tokens = await _repository.back();
    if (tokens case Error(:final failure)) {
      if (failure is ValidationFailure) ref.invalidateSelf();
      return Error(failure);
    }
    final newTokens = (tokens as Success<AuthTokens>).value;

    final user = await _repository.userFor(newTokens);
    if (user case Error(:final failure)) return Error(failure);

    await ref.read(sessionOriginStoreProvider).clear();
    final published = (user as Success<User>).value;
    await _session.switchIdentity(
      newTokens,
      onboarding: _onboardingOf(published),
      onPersisted: () =>
          state = AsyncValue.data(AuthState.authenticated(published)),
    );
    return const Success(null);
  });

  static const _noSession = UnauthorizedFailure(
    message: 'No hay una sesión activa.',
  );

  /// Descarta el error del ultimo intento de ingreso.
  ///
  /// La pantalla lo llama cuando el usuario edita un campo. **No es cosmetico:
  /// sin esto el login queda trabado.** `AppTextField` pinta el error del
  /// backend con `forceErrorText`, y mientras ese valor no sea nulo Flutter
  /// **saltea la validacion y `Form.validate()` devuelve siempre `false`**; el
  /// envio corta antes de llamar al repositorio, con lo cual el estado nunca
  /// cambia y el error nunca se va. Corregir la clave no servia de nada.
  ///
  /// No toca nada si no hay error, para no reconstruir la pantalla en cada
  /// pulsacion de tecla. Con sesion abierta distingue de donde viene el error:
  /// si es de `build()` —falta el perfil, no las credenciales— no lo borra,
  /// porque dejaria a la pantalla afirmando una sesion que no termino de
  /// cargar; si es de un login hecho encima de esa sesion, vuelve a ella.
  void dismissError() {
    if (!state.hasError) return;
    if (_session.status == SessionStatus.authenticated) {
      final before = _sessionBeforeLogin;
      if (before != null) state = AsyncValue.data(before);
      return;
    }

    state = const AsyncValue.data(AuthState.unauthenticated());
  }

  /// Cierra la sesion por accion del usuario, tambien en el servidor
  /// (`POST /api/auth/logout`, ver `SessionController.logout`).
  Future<void> logout() async {
    // La clave retenida para la biometria de un flujo de alta no sobrevive a
    // la sesion que la trajo.
    ref.read(pendingBiometricPasswordProvider).clear();
    state = const AsyncValue.loading();
    state = AsyncValue.data(await _clearSession());
  }

  Future<AuthState> _clearSession() async {
    await _session.logout();
    return const AuthState.unauthenticated();
  }
}
