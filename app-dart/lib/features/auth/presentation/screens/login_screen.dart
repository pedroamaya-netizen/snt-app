import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:seniat/core/biometric/biometric_kind.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/situation_blocked.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/session/login_username.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_back_button.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/environment_notice.dart';
import 'package:seniat/core/widgets/featured_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/sign_in_lock_banner.dart';
import 'package:seniat/core/widgets/task_title.dart';
import 'package:seniat/core/widgets/unlink_phone_sheet.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/auth/presentation/widgets/active_session_sheet.dart';
import 'package:seniat/features/auth/presentation/widgets/app_version_label.dart';
import 'package:seniat/features/auth/presentation/widgets/linked_login_card.dart';
import 'package:seniat/features/auth/presentation/widgets/unofficial_app_notice.dart';

/// Pantalla de inicio de sesion: el `login` del rediseno ("Acceso directo").
/// Reemplaza tambien a la bienvenida: "Activa tu cuenta" lleva a la pantalla
/// de la cedula, que crea o reactiva la cuenta.
///
/// Desde el diseno del 12/11 se ingresa con el **usuario del SENIAT**, como en
/// el portal web; el RIF ya no es el usuario. El backend acepta igual un RIF
/// (entra con la cuenta titular), asi que quien siga escribiendolo no queda
/// afuera.
///
/// Difiere del diseno en lo que el backend exige o todavia no da (ver
/// `docs/redesign-v3-backend-gaps.md`): el captcha. El bloqueo temporal sale
/// solo con el 423 del servidor (`SignInLockout`), como un aviso con cuenta
/// regresiva sobre el formulario.
///
/// No navega a ningun lado al terminar: el `AuthNotifier` actualiza la sesion y
/// el guard de `go_router` mueve al usuario. Ver CLAUDE.md, seccion de red.
///
/// Los destinos de los enlaces tampoco los decide ella: llegan como callbacks y
/// el router los resuelve, asi la pantalla se monta en un test sin router.
class LoginScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const LoginScreen({
    super.key,
    this.onForgotPassword,
    this.onForgotInfo,
    this.onCreateAccount,
    this.openActivationRequest,
    this.onOpenSavedRif,
    this.onQuickRifWithPassword,
    this.onQuickInvoice,
    this.onCancelQuickInvoice,
  });

  /// Enlace "Olvidé mi contraseña". Abre la recuperacion y devuelve el usuario
  /// de la cuenta recuperada, o `null` si se salio sin terminar.
  final Future<String?> Function()? onForgotPassword;

  /// Boton "Recuperar mis datos". Igual que [onForgotPassword]: devuelve el
  /// usuario que la persona eligio para entrar.
  final Future<String?> Function()? onForgotInfo;

  /// "Activa tu cuenta". Igual que [onForgotInfo]: devuelve
  /// el usuario si la persona reactivo su cuenta.
  final Future<String?> Function()? onCreateAccount;

  /// Pedido de abrir [onCreateAccount] apenas se monta: es lo que hacen
  /// «Activar ahora» y «Activar mi cuenta» de la bienvenida. Pasar por aca, y
  /// no empujar la activacion desde la bienvenida, deja el login debajo
  /// —«atras» vuelve aca— y conserva el usuario que la activacion devuelve.
  ///
  /// Es un objeto y no un `bool` porque go_router reutiliza este login si ya
  /// estaba en la pila (la bienvenida vista de nuevo desde la activacion):
  /// cada `go` trae un pedido nuevo, y uno distinto del anterior la vuelve a
  /// abrir aunque el anterior tambien la haya abierto.
  final Object? openActivationRequest;

  /// Acceso rapido «Mi RIF» desde el ingreso vinculado (pide biometria).
  final FutureOr<void> Function()? onOpenSavedRif;

  /// Recuerda abrir Mi RIF tras iniciar sesion con contraseña cuando el
  /// telefono no tiene biometria disponible.
  final VoidCallback? onQuickRifWithPassword;

  /// Acceso rapido «Facturar» desde el ingreso vinculado: recuerda
  /// `/facturas/nueva` antes de disparar la biometria.
  final VoidCallback? onQuickInvoice;

  /// Descarta el destino de «Facturar» si la persona cancela o desvincula.
  final VoidCallback? onCancelQuickInvoice;

  /// Texto del rechazo de credenciales, anclado al campo del usuario.
  static const wrongCredentials =
      'Usuario o contraseña incorrectos. Verifica e intenta de nuevo.';

  /// Largo maximo del campo: la columna del usuario en el padron admite 60
  /// (`password-recovery/identify` valida `@Size(max = 60)`). Es el mismo en
  /// todos los ingresos.
  static const usernameMaxLength = 60;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _captchaController = TextEditingController();

  /// Foco del campo del captcha.
  ///
  /// Existe para encadenar desde la clave: el captcha es el ultimo campo del
  /// formulario, y sin esto el "siguiente" del teclado no tiene a donde ir.
  final _captchaFocus = FocusNode();

  bool _rememberUser = false;

  /// Si el ultimo intento fue con la llave de acceso. Su rechazo no es un
  /// "RIF o clave incorrectos": la persona no escribio nada.
  bool _lastAttemptBiometric = false;

  /// Vista de pantalla completa que reemplaza al formulario.
  _LoginView _view = _LoginView.form;

  /// Si este telefono tiene una llave biometrica que pueda abrir la sesion.
  ///
  /// Se resuelve una vez al montar y no en cada `build`: consultarlo implica
  /// dos viajes —Keychain y sensor— y hacerlo en el build lo repetiria en cada
  /// pulsacion de tecla.
  bool _canUseBiometrics = false;

  /// Ventanas biometricas fallidas en este arranque (Vercel `login?bio=fallo`).
  int _biometricFailures = 0;

  /// Usuario cuyos accesos rapidos se apagaron por un cambio de biometria:
  /// muestra «Accesos rápidos desactivados» sobre el formulario.
  String? _disabledByChange;

  /// Si el ultimo intento en vista vinculada fallo por red: franja «Sin
  /// conexión» en la tarjeta vinculada en vez de la vista a pantalla completa.
  bool _offlineHint = false;

  /// Vista actual dentro del ingreso vinculado: inicio, «Ingresar como …» con
  /// la biometria o con la contraseña.
  LinkedLoginMode _linkedMode = LinkedLoginMode.home;

  /// Evita lanzar dos dialogos biometricos simultaneos al tocar «Mi RIF».
  bool _openingRif = false;

  /// El telefono esta vinculado **sin** biometria («Ahora no», 30/11): el
  /// ingreso vinculado se muestra igual, pero todo pide la contraseña.
  bool _passwordOnlyLink = false;

  /// A donde va la contraseña del ingreso vinculado: cambia la frase y el
  /// boton («Continuar» para Mi RIF y Facturar).
  _LinkedPurpose _linkedPurpose = _LinkedPurpose.signIn;

  @override
  void initState() {
    super.initState();
    _prefillDemoCredentials();
    // El boton se habilita solo con los tres datos completos.
    for (final controller in [
      _usernameController,
      _passwordController,
      _captchaController,
    ]) {
      controller.addListener(_refreshCanSubmit);
    }
    // unawaited y no await: initState no puede ser async, y la pantalla es
    // usable mientras la lectura del Keychain esta en vuelo.
    unawaited(_restorePreferences());
    if (widget.openActivationRequest != null) _openActivationAfterFrame();
  }

  @override
  void didUpdateWidget(LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // go_router reutiliza la pagina del login si ya estaba en la pila (la
    // bienvenida vista de nuevo desde la Ayuda o desde la activacion):
    // initState no vuelve a correr.
    final request = widget.openActivationRequest;
    if (request != null &&
        !identical(request, oldWidget.openActivationRequest)) {
      _openActivationAfterFrame();
    }
  }

  /// Abre la activacion despues del primer cuadro: empujar una ruta mientras
  /// el router todavia esta armando esta pagina lo rechaza el Navigator.
  void _openActivationAfterFrame() =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_openRecovery(widget.onCreateAccount));
      });

  /// Precarga el acceso falso cuando la build corresponde al modo demo.
  ///
  /// En telefonos bajos la tira informativa se oculta para evitar scroll. Los
  /// campos precargados mantienen el acceso demo disponible sin consumir alto
  /// adicional y sin permitir que estas credenciales aparezcan fuera de dev.
  void _prefillDemoCredentials() {
    // La constante va primero: en release sin login falso el compilador
    // descarta el bloque y las credenciales demo no llegan al binario.
    if (AppConfig.demoCodeIncluded && ref.read(demoHelpersEnabledProvider)) {
      _usernameController.text = FakeAuthRemoteDataSource.demoUsername;
      _passwordController.text = FakeAuthRemoteDataSource.demoPassword;
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _captchaController.dispose();
    _captchaFocus.dispose();
    super.dispose();
  }

  void _refreshCanSubmit() {
    final can = _canSubmit;
    final locked = _isLocked;
    if (can != _lastCanSubmit || locked != _lastLocked) {
      setState(() {
        _lastCanSubmit = can;
        _lastLocked = locked;
      });
    }
  }

  bool _lastCanSubmit = false;
  bool _lastLocked = false;

  /// Si "Iniciar sesión" se puede tocar: usuario, clave, si se muestra el
  /// captcha de 6, y el usuario escrito sin bloqueo vigente.
  bool get _canSubmit =>
      !_attempting &&
      _username.isNotEmpty &&
      _passwordController.text.isNotEmpty &&
      (!_withCaptcha || _captchaController.text.trim().length == 6) &&
      !_isLocked &&
      !_blocked;

  /// Si no se puede iniciar sesion: la copia no es la oficial o el entorno
  /// bloquea (SEG-APP-003-01). Se lee con `read`; `build` observa los dos
  /// providers, asi que un bloqueo detectado en una operacion aparece solo.
  bool get _blocked =>
      !ref.read(appSignatureProvider).allowsSensitive ||
      ref.read(environmentCheckProvider).blocks;

  /// `true` desde el toque hasta que termina el intento, incluida la consulta
  /// del entorno, que corre antes de que el notifier pase a `loading`. Sin
  /// esto el boton seguiria vivo durante esa vuelta al lado nativo y un
  /// doble toque abriria dos ingresos.
  bool _attempting = false;

  /// `true` si el entorno freno el ultimo intento antes del captcha: bloquea,
  /// o el aviso de root sigue sin aceptar porque se cancelo. Una consulta que
  /// deja seguir con root marca el aviso como aceptado.
  bool get _stoppedByEnvironment =>
      !ref.read(environmentCheckProvider).allowsAutoPrompt;

  /// Aviso que explica [_blocked]. La firma gana sobre el entorno.
  Widget get _blockedNotice => switch (ref.read(environmentCheckProvider)) {
    _ when !ref.read(appSignatureProvider).allowsSensitive =>
      const UnofficialAppNotice(),
    EnvironmentStatus(:final EnvironmentBlocked verdict) =>
      EnvironmentBlockedNotice(verdict),
    _ => const UnofficialAppNotice(),
  };

  /// Si el usuario escrito tiene un bloqueo temporal vigente (423). Es por
  /// usuario, como lo cuenta el backend: escribir otro habilita el envio.
  bool get _isLocked =>
      ref.read(signInLockoutProvider.notifier).isLocked(_username);

  /// Si el backend pidio el captcha para el proximo intento (ver
  /// [CaptchaGate]). Sin el aviso el campo no se muestra.
  bool get _withCaptcha => ref.read(captchaGateProvider);

  /// Reacciona al aviso del captcha: lo enciende un error del intento que
  /// acaba de volver. El campo aparece bajo la clave y se lleva el foco
  /// (decision de Ezequiel, 2026-11-24); el error del intento queda donde
  /// estaba.
  void _onCaptchaGateChanged(bool? previous, bool next) {
    _refreshCanSubmit();
    if (!next || (previous ?? false)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _captchaFocus.requestFocus();
    });
  }

  /// El usuario que viaja a `signin`: sin espacios en los extremos y **con su
  /// caja**. El diseno lo pasa a minusculas, pero el backend lo compara exacto
  /// (`NOMBRE_USUARIO_INTERNET = ?`) y una cuenta vieja con mayusculas
  /// quedaria afuera.
  String get _username => _usernameController.text.trim();

  /// Lleva la cuenta de rechazos y decide si hay que cambiar de vista.
  void _onAuthChanged(AsyncValue<Object?>? previous, AsyncValue<Object?> next) {
    if (!next.hasError || (previous?.hasError ?? false)) return;
    final failure = failureOf(next.error!);
    switch (failure) {
      case NetworkFailure():
        setState(() {
          if (_view == _LoginView.linked) {
            _offlineHint = true;
          } else {
            _view = _LoginView.offline;
          }
        });
      case RateLimitedFailure():
        break;
      // La situacion del contribuyente no le deja entrar (APLICACION-85). La
      // clave o la llave eran correctas: no se borra nada del telefono ni
      // cuenta como fallo de la biometria. Lo explica la alerta.
      case UnauthorizedFailure(code: SituationBlocked.code):
        break;
      case UnauthorizedFailure(:final message) when _lastAttemptBiometric:
        final user = _usernameController.text.trim();
        if (user.isNotEmpty) {
          final store = ref.read(phoneLinkServiceProvider).store;
          unawaited(store.clearReceipt(user));
          if (message == BiometricSignin.changedMessage) {
            unawaited(store.setDisabledByBiometricChange(user));
          }
        }
        if (message == BiometricSignin.changedMessage) {
          setState(() {
            _disabledByChange = user.isNotEmpty ? user : _disabledByChange;
            _canUseBiometrics = false;
            _view = _LoginView.form;
          });
        } else if (_view == _LoginView.linked) {
          setState(() {
            _canUseBiometrics = false;
            _view = _LoginView.form;
          });
        }
      case UnauthorizedFailure():
        // El bloqueo solo con el 423 del servidor: contar rechazos en el
        // telefono afirmaria un bloqueo que no existe (decision de Ezequiel,
        // 2026-11-23).
        _passwordController.clear();
        unawaited(HapticFeedback.mediumImpact());
      case final Failure _ when _lastAttemptBiometric:
        setState(() => _biometricFailures++);
      default:
        break;
    }
  }

  /// Vuelve al formulario desde una vista de pantalla completa.
  void _backToForm() {
    ref.read(authProvider.notifier).dismissError();
    _passwordController.clear();
    _captchaController.clear();
    if (_withCaptcha) unawaited(ref.read(captchaProvider.notifier).refresh());
    setState(() {
      _view = _LoginView.form;
    });
  }

  /// Precarga el usuario recordado y decide si ofrecer la biometria.
  ///
  /// Con biometria activa se precarga el usuario duenio de la llave y, la
  /// primera vez en este proceso, se pide la biometria sola
  /// ([BiometricAutoPrompt]).
  Future<void> _restorePreferences() async {
    // Primero comprobar si la biometria del sistema cambio (sin prompt).
    final changedFor = await ref
        .read(phoneLinkServiceProvider)
        .checkOnLoginOpen();
    // Un RIF recordado de antes del 12/11 no se escribe: ya no es el usuario.
    final remembered = LoginUsername.prefillable(
      ref.read(appPreferencesProvider).rememberedUsername,
    );
    final biometricUser = await ref
        .read(authProvider.notifier)
        .biometricUsername();
    final passwordUser = biometricUser == null && changedFor == null
        ? await ref.read(phoneLinkServiceProvider).passwordLinkedUser()
        : null;
    if (!mounted) return;

    setState(() {
      if (remembered != null) {
        _rememberUser = true;
        _usernameController.text = remembered;
      }
      if (changedFor != null) {
        _disabledByChange = changedFor;
        if (remembered?.toLowerCase() != changedFor.toLowerCase()) {
          _rememberUser = false;
        }
        _usernameController.text = changedFor;
      }
      if (biometricUser != null) {
        _usernameController.text = biometricUser;
        _view = _LoginView.linked;
      } else if (passwordUser != null) {
        _usernameController.text = passwordUser;
        _passwordOnlyLink = true;
        _view = _LoginView.linked;
      }
      _canUseBiometrics = biometricUser != null;
    });

    final autoPrompt = ref.read(biometricAutoPromptProvider.notifier);
    // Sin bloqueo y sin un aviso de root pendiente: la hoja del aviso no
    // puede abrirse sola al entrar.
    if (!_blocked &&
        ref.read(environmentCheckProvider).allowsAutoPrompt &&
        biometricUser != null &&
        !ref.read(biometricAutoPromptProvider)) {
      autoPrompt.markUsed();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_submitWithBiometrics());
      });
    }
  }

  /// Descarta el error del intento anterior cuando el usuario corrige un campo.
  ///
  /// Se engancha al `onChanged` de los campos y **no** a un listener del
  /// controlador: `onChanged` solo se dispara por edicion del usuario, mientras
  /// que un listener tambien reaccionaria al `clear()` que esta misma pantalla
  /// hace despues de cada envio, borrando el error recien llegado.
  /// Abre una recuperacion y, si vuelve con el usuario, lo deja escrito. Un
  /// RIF no: ver `LoginUsername`.
  ///
  /// **No** lo guarda como "Recordar usuario": eso lo decide la persona con
  /// la casilla. La clave se limpia porque la anterior ya no corresponde.
  Future<void> _openRecovery(Future<String?> Function()? open) async {
    if (open == null) return;
    final returned = await open();
    if (!mounted || returned == null) return;
    ref.read(authProvider.notifier).dismissError();
    // Si la recuperacion devolvio un RIF, el campo se queda como estaba.
    final username = LoginUsername.prefillable(returned);
    setState(() {
      if (username != null) _usernameController.text = username;
      _passwordController.clear();
    });
  }

  void _onFieldEdited(String _) {
    ref.read(authProvider.notifier).dismissError();
  }

  Future<void> _submit() async {
    // Se descarta el error anterior **antes** de validar. Mientras el campo
    // lleve `forceErrorText`, Flutter saltea la validacion y `validate()`
    // devuelve `false` para siempre: sin esta linea, un camino que no pase por
    // `_onFieldEdited` —el teclado, un autocompletado, una pantalla futura—
    // dejaria el formulario incapaz de reintentar.
    ref.read(authProvider.notifier).dismissError();

    // El boton solo se habilita con los datos completos; esto cubre el envio
    // desde el teclado.
    if (!_canSubmit) return;
    _lastAttemptBiometric = false;

    setState(() => _attempting = true);
    try {
      await ref
          .read(authProvider.notifier)
          .login(
            username: _username,
            password: _passwordController.text,
            captchaCode: _captchaController.text,
            rememberUser: _rememberUser,
            confirmReplace: () => confirmActiveSessionReplace(context),
            // D3: la biometria del telefono queda solo para quien entra.
            claimsDevice: true,
          );
    } finally {
      if (mounted) setState(() => _attempting = false);
    }

    // El desafio se renovo dentro del notifier —`signin` consume el token—,
    // asi que el codigo que quedo escrito ya no corresponde a la imagen que se
    // esta viendo. Dejarlo ahi haria que el siguiente intento fallara por algo
    // que el usuario no puede ver. Si el entorno freno el intento, el desafio
    // no se uso y el codigo sigue valiendo.
    if (mounted && !_stoppedByEnvironment) _captchaController.clear();
  }

  Future<void> _submitWithBiometrics({bool fromQuickInvoice = false}) async {
    // Un intento en curso (doble toque, o el autoarranque y un toque): el
    // segundo no hace nada.
    if (_attempting) return;
    // Defensa extra: el boton ya esta apagado en una copia no oficial.
    if (_blocked) {
      if (fromQuickInvoice) widget.onCancelQuickInvoice?.call();
      return;
    }
    setState(() => _attempting = true);
    try {
      await _signInWithBiometrics(fromQuickInvoice: fromQuickInvoice);
    } finally {
      if (mounted) setState(() => _attempting = false);
    }
  }

  Future<void> _signInWithBiometrics({required bool fromQuickInvoice}) async {
    _lastAttemptBiometric = true;
    if (_view == _LoginView.linked &&
        !fromQuickInvoice &&
        _linkedMode != LinkedLoginMode.account) {
      setState(() => _linkedMode = LinkedLoginMode.account);
    }
    if (_offlineHint) setState(() => _offlineHint = false);
    final notifier = ref.read(authProvider.notifier)..dismissError();
    final signedIn = await notifier.loginWithBiometrics(
      confirmReplace: () => confirmActiveSessionReplace(context),
    );
    if (!signedIn && fromQuickInvoice) {
      widget.onCancelQuickInvoice?.call();
    }
    // Un rechazo pudo borrar la llave: el enlace solo sigue si aun sirve.
    final biometricUser = await notifier.biometricUsername();
    if (!mounted) return;
    setState(() {
      _canUseBiometrics = biometricUser != null;
      if (!_canUseBiometrics && _view == _LoginView.linked) {
        _view = _LoginView.form;
      }
    });
  }

  Future<void> _openSavedRif() async {
    if (_openingRif) return;
    if (_passwordOnlyLink) {
      // Sin biometria no hay RIF guardado que abrir: la contraseña inicia la
      // sesion y el router abre Mi RIF.
      widget.onQuickRifWithPassword?.call();
      _showPasswordForm(purpose: _LinkedPurpose.rif);
      return;
    }
    setState(() => _openingRif = true);
    try {
      final availability = await ref
          .read(biometricServiceProvider)
          .availability();
      if (!mounted) return;
      if (availability != BiometricAvailability.available) {
        widget.onQuickRifWithPassword?.call();
        _showPasswordForm();
        return;
      }
      await widget.onOpenSavedRif?.call();
    } finally {
      if (mounted) setState(() => _openingRif = false);
    }
  }

  void _backToLinkedHome() {
    ref.read(authProvider.notifier).dismissError();
    setState(() => _linkedMode = LinkedLoginMode.home);
  }

  /// Atras dentro del ingreso vinculado: de la contraseña a «Ingresar como …»
  /// con la biometria, y de ahi al inicio.
  void _linkedBack() {
    if (_passwordOnlyLink) {
      // Sin biometria no hay «Ingresar como …» con el circulo: vuelve al
      // inicio y olvida a donde iba (Mi RIF o Facturar).
      widget.onCancelQuickInvoice?.call();
      _passwordController.clear();
      _captchaController.clear();
      _linkedPurpose = _LinkedPurpose.signIn;
      return _backToLinkedHome();
    }
    if (_linkedMode != LinkedLoginMode.password) return _backToLinkedHome();
    ref.read(authProvider.notifier).dismissError();
    _passwordController.clear();
    _captchaController.clear();
    setState(() => _linkedMode = LinkedLoginMode.account);
  }

  /// «Ingresa con tu contraseña» desde el telefono vinculado: el campo va en la
  /// misma tarjeta «Ingresar como …» (diseno del 28/11), sin volver al
  /// formulario completo, porque el usuario ya es el de la vinculacion.
  void _showPasswordForm({_LinkedPurpose purpose = _LinkedPurpose.signIn}) {
    ref.read(authProvider.notifier).dismissError();
    _passwordController.clear();
    setState(() {
      _linkedPurpose = purpose;
      _linkedMode = LinkedLoginMode.password;
    });
  }

  void _backToLinked() {
    widget.onCancelQuickInvoice?.call();
    ref.read(authProvider.notifier).dismissError();
    _passwordController.clear();
    setState(() => _view = _LoginView.linked);
  }

  Future<void> _quickInvoice() async {
    widget.onQuickInvoice?.call();
    if (_passwordOnlyLink) {
      _showPasswordForm(purpose: _LinkedPurpose.invoice);
      return;
    }
    if (_biometricFailures >= LinkedLoginCard.maxFailures) {
      _showPasswordForm();
      return;
    }
    final availability = await ref
        .read(biometricServiceProvider)
        .availability();
    if (!mounted) return;
    if (availability != BiometricAvailability.available) {
      _showPasswordForm();
      return;
    }
    await _submitWithBiometrics(fromQuickInvoice: true);
  }

  Future<void> _unlink() async {
    final service = ref.read(phoneLinkServiceProvider);
    final unlinked = await showUnlinkPhoneSheet(
      context,
      fromLogin: true,
      unlink: () async => switch (await service.unlinkFromLogin()) {
        BiometricUnlinked() => const UnlinkSheetDone(),
        BiometricUnlinkCancelled() => const UnlinkSheetCancelled(),
        BiometricUnlinkFailed(:final failure) => UnlinkSheetError(
          failure.message,
        ),
      },
    );
    if (!unlinked || !mounted) return;
    widget.onCancelQuickInvoice?.call();
    setState(() {
      _canUseBiometrics = false;
      _passwordOnlyLink = false;
      _linkedPurpose = _LinkedPurpose.signIn;
      _biometricFailures = 0;
      _offlineHint = false;
      _disabledByChange = null;
      _linkedMode = LinkedLoginMode.home;
      _usernameController.clear();
      _passwordController.clear();
      _view = _LoginView.form;
    });
  }

  /// Cambia la casilla de "Recordarme".
  ///
  /// Existe como metodo y no como un `setState` desde el widget del formulario
  /// porque `setState` solo puede invocarse dentro de la propia `State`.
  void _setRememberUser(bool value) {
    setState(() => _rememberUser = value);
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(authProvider, _onAuthChanged)
      ..listen(captchaGateProvider, _onCaptchaGateChanged)
      ..listen(signInLockoutProvider, (_, _) => _refreshCanSubmit());
    // Suscribe la pantalla a la firma y al entorno (ver `_blocked`).
    ref
      ..watch(appSignatureProvider)
      ..watch(environmentCheckProvider);
    final state = ref.watch(authProvider);
    final withCaptcha = ref.watch(captchaGateProvider);
    final isSubmitting = state.isLoading || _attempting;

    if (_view == _LoginView.offline) {
      return _OfflineState(onBack: _backToForm);
    }
    final failure = state.hasError ? failureOf(state.error!) : null;
    final lock = _isLocked ? ref.watch(signInLockoutProvider) : null;
    final showDemoHelpers =
        AppConfig.demoCodeIncluded && ref.watch(demoHelpersEnabledProvider);

    final insets = MediaQuery.paddingOf(context);
    final linked = _view == _LoginView.linked;
    final appVersion = ref.watch(appVersionProvider).value;

    return PopScope(
      canPop:
          !(_view == _LoginView.form && _canUseBiometrics) &&
          !(_view == _LoginView.linked &&
              (_linkedMode == LinkedLoginMode.password ||
                  (_linkedMode == LinkedLoginMode.account &&
                      _biometricFailures < LinkedLoginCard.maxFailures))),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_view == _LoginView.form && _canUseBiometrics) {
          _backToLinked();
        } else if (_view == _LoginView.linked &&
            _linkedMode != LinkedLoginMode.home) {
          _linkedBack();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: linked ? AppColors.brand950 : AppColors.surface,
          body: linked
              ? LinkedLoginCard(
                  mode: _linkedMode,
                  onBackToHome: _linkedBack,
                  passwordForm: _LinkedPasswordForm(
                    screen: this,
                    isSubmitting: isSubmitting,
                    failure: failure,
                    lock: lock,
                    withCaptcha: withCaptcha,
                  ),
                  username: _usernameController.text,
                  kind: biometricKindFor(Theme.of(context).platform),
                  failures: _biometricFailures,
                  offline: _offlineHint,
                  busy: isSubmitting || _openingRif,
                  errorMessage: failure != null && failure is! NetworkFailure
                      ? failure.message
                      : null,
                  showQuickInvoice: AppConfig.invoicingEnabled,
                  onBiometric: () => unawaited(_submitWithBiometrics()),
                  onPassword: _showPasswordForm,
                  onOpenRif: () => unawaited(_openSavedRif()),
                  onQuickInvoice: () => unawaited(_quickInvoice()),
                  onUnlink: () => unawaited(_unlink()),
                  appVersion: appVersion,
                  withBiometrics: !_passwordOnlyLink,
                  blocked: _blocked,
                  blockedNotice: _blockedNotice,
                )
              : LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: _LoginLayout(
                        top: insets.top,
                        bottom: math.max(
                          insets.bottom,
                          AppSizes.loginBottomGap,
                        ),
                        children: [
                          const DecoratedBox(
                            key: Key('login_header'),
                            decoration: BoxDecoration(
                              gradient: AppColors.loginHeaderGradient,
                            ),
                          ),
                          const _Brand(),
                          Center(
                            child: _CreateAccount(
                              onTap: widget.onCreateAccount == null
                                  ? null
                                  : () => _openRecovery(widget.onCreateAccount),
                            ),
                          ),
                          // La version va con el formulario, debajo de la
                          // tarjeta: el layout ubica el azul por el borde de
                          // arriba de este hijo, que no cambia.
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Center(
                                child: _Form(
                                  screen: this,
                                  isSubmitting: isSubmitting,
                                  failure: failure,
                                  lock: lock,
                                  showDemoHelpers: showDemoHelpers,
                                  withCaptcha: withCaptcha,
                                ),
                              ),
                              if (appVersion != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                AppVersionLabel(version: appVersion),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Encabezado azul con la marca, "Activa tu cuenta" y la
/// tarjeta del formulario montada encima, en ese orden (diseno del 21/11,
/// `login` de `grupos/acceso.tsx`: la tarjeta de la cuenta va antes del
/// ingreso, sobre el azul).
///
/// Hijos, en orden: el fondo azul, la marca, la tarjeta de la cuenta y el
/// formulario. El azul termina [AppSizes.loginCardOverlap] dentro del
/// formulario.
///
/// Los espacios siguen al prototipo: arriba del logo y entre el lema y la
/// tarjeta son proporcionales al alto de la pantalla (`clamp(24px, 5dvh,
/// 56px)` y `clamp(20px, 4dvh, 40px)`). Si sobra alto, crece por igual arriba
/// del logo (hasta 16) y antes de la tarjeta (hasta 40); el resto queda
/// abajo, en el fondo claro.
///
/// Es un render propio porque un `Column` con `Expanded` dentro de un scroll
/// pide `IntrinsicHeight`, que reparte de mas y obligaria a desplazarse en
/// telefonos donde todo cabe.
class _LoginLayout extends MultiChildRenderObjectWidget {
  const _LoginLayout({
    required this.top,
    required this.bottom,
    required super.children,
  });

  /// Area segura de arriba: el azul la cubre, la marca va debajo.
  final double top;

  /// Alto minimo debajo del formulario.
  final double bottom;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLoginLayout(top, bottom);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLoginLayout renderObject,
  ) {
    renderObject
      ..top = top
      ..bottom = bottom;
  }
}

class _RenderLoginLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  _RenderLoginLayout(this._top, this._bottom);

  double _top;

  double get top => _top;

  set top(double value) {
    if (value == _top) return;
    _top = value;
    markNeedsLayout();
  }

  double _bottom;

  double get bottom => _bottom;

  set bottom(double value) {
    if (value == _bottom) return;
    _bottom = value;
    markNeedsLayout();
  }

  /// Tope de lo que crece arriba del logo.
  static const _maxExtraTop = 16.0;

  /// Tope de lo que crece entre el lema y la tarjeta de la cuenta.
  static const _maxExtraMiddle = 40.0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  void _place(RenderBox child, double y) =>
      (child.parentData! as MultiChildLayoutParentData).offset = Offset(0, y);

  @override
  void performLayout() {
    final background = firstChild!;
    final brand = childAfter(background)!;
    final account = childAfter(brand)!;
    final form = childAfter(account)!;
    final width = constraints.maxWidth;
    final screen = constraints.minHeight;
    final natural = BoxConstraints(minWidth: width, maxWidth: width);

    brand.layout(natural, parentUsesSize: true);
    account.layout(natural, parentUsesSize: true);
    form.layout(natural, parentUsesSize: true);

    final topGap = _top + (screen * 0.05).clamp(24.0, 56.0);
    final middleGap = (screen * 0.04).clamp(20.0, 40.0);
    final accountGap = account.size.height > 0 ? AppSpacing.md : 0.0;
    final content =
        topGap +
        brand.size.height +
        middleGap +
        account.size.height +
        accountGap +
        form.size.height +
        _bottom;

    // Como el `flex` con `max-h` del prototipo: los dos espacios crecen por
    // igual hasta su tope; lo que sobre despues queda abajo.
    final spare = math.max(0, screen - content);
    final extraTop = math.min(spare / 2, _maxExtraTop);
    final extraMiddle = math.min(spare - extraTop, _maxExtraMiddle);

    final brandY = topGap + extraTop;
    final accountY = brandY + brand.size.height + middleGap + extraMiddle;
    final formY = accountY + account.size.height + accountGap;
    _place(brand, brandY);
    _place(account, accountY);
    _place(form, formY);

    background.layout(
      BoxConstraints.tightFor(
        width: width,
        height: formY + AppSizes.loginCardOverlap,
      ),
    );
    _place(background, 0);
    size = constraints.constrain(Size(width, content + spare));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Marca del encabezado: el logo en negativo, "SeniatApp" y el lema.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/logos/seniat-sintesis-negativo.svg',
            width: AppSizes.loginLogoWidth,
            semanticsLabel: 'SENIAT',
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'SeniatApp',
            textAlign: TextAlign.center,
            style: AppTypography.accessTitle,
          ),
          const SizedBox(height: 2),
          const Text(
            'La llave de tu formalización aduanera y tributaria',
            textAlign: TextAlign.center,
            style: AppTypography.accessSubtitle,
          ),
        ],
      ),
    );
  }
}

/// Que muestra el login en lugar del formulario.
enum _LoginView {
  /// El formulario.
  form,

  /// El ingreso con el telefono vinculado («Ingresar como ...»).
  linked,

  /// "Sin conexión".
  offline,
}

/// Tarjeta blanca con el formulario: "Inicia sesión", usuario, contraseña,
/// captcha (si el backend lo pidio), recordarme, recuperaciones y la llave de
/// acceso.
class _Form extends StatelessWidget {
  const _Form({
    required this.screen,
    required this.isSubmitting,
    required this.failure,
    required this.lock,
    required this.showDemoHelpers,
    required this.withCaptcha,
  });

  final _LoginScreenState screen;
  final bool isSubmitting;
  final Failure? failure;

  /// Bloqueo temporal vigente del usuario escrito: va en lugar de la alerta.
  final SignInLock? lock;
  final bool showDemoHelpers;

  /// Si se muestra el captcha: ver [CaptchaGate].
  final bool withCaptcha;

  /// Error que corresponde pintar bajo el campo del usuario.
  ///
  /// Un rechazo de credenciales no pertenece a ningun campo en el contrato del
  /// backend, pero el diseno lo ancla al usuario, con su propio texto. Si el
  /// backend manda errores por campo, esos ganan.
  String? get _usernameError {
    final current = failure;
    return switch (current) {
      ValidationFailure(:final fieldErrors) => _firstError(
        fieldErrors,
        'username',
      ),
      // La situacion bloqueada no es de ningun campo: va a la alerta.
      UnauthorizedFailure(code: SituationBlocked.code) => null,
      // El rechazo de la llave de acceso va a la alerta, con su texto.
      UnauthorizedFailure() when screen._lastAttemptBiometric => null,
      UnauthorizedFailure() => LoginScreen.wrongCredentials,
      _ => null,
    };
  }

  /// Error del campo de contraseña. Solo llega si el backend lo manda por
  /// campo.
  String? get _passwordError {
    final current = failure;
    return current is ValidationFailure
        ? _firstError(current.fieldErrors, 'password')
        : null;
  }

  /// Error que corresponde pintar bajo el campo del captcha.
  ///
  /// El backend no devuelve errores por campo —su `message` es una unica cadena
  /// con todo concatenado—, asi que se anclan aca los que arma la app: el
  /// codigo que no coincide con la imagen, el captcha vencido y el
  /// `CAPTCHA_REQUIRED` (los dos ultimos, como error del campo `captcha`).
  ///
  /// Sin el campo en pantalla no hay donde pintarlo, y va a la alerta.
  String? get _captchaError {
    final current = failure;
    if (!withCaptcha || current is! ValidationFailure) return null;

    final byField = _firstError(current.fieldErrors, 'captcha');
    if (byField != null) return byField;

    return current.message == AuthNotifier.wrongCaptchaMessage
        ? current.message
        : null;
  }

  /// Fallos que no pertenecen a ningun campo y van a la alerta de arriba.
  ///
  /// La condicion es "hay un fallo y **ningun campo lo esta mostrando**", y no
  /// una lista de tipos que se excluyen: asi un fallo nuevo no puede quedar
  /// mudo. La falta de conexion tiene su propia vista, y el 423 su aviso
  /// ([SignInLockBanner]), que sigue al bloqueo y no al error.
  bool get _showsBanner =>
      failure != null &&
      failure is! NetworkFailure &&
      failure?.code != SignInLockoutCodes.locked &&
      _usernameError == null &&
      _passwordError == null &&
      _captchaError == null;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      constraints: const BoxConstraints(maxWidth: AppSizes.loginCardMaxWidth),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        boxShadow: AppColors.loginCardShadow,
      ),
      child: Form(
        key: screen._formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            if (screen._canUseBiometrics)
              Align(
                alignment: Alignment.centerLeft,
                child: AppBackButton(
                  key: const Key('login_back_to_linked'),
                  onPressed: screen._backToLinked,
                ),
              ),
            if (screen._blocked) screen._blockedNotice,
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Inicia sesión', style: AppTypography.loginCardTitle),
                SizedBox(height: AppSpacing.xxs),
                Text(
                  'Ingresa tu usuario y la clave de tu cuenta',
                  style: AppTypography.loginCardSubtitle,
                ),
              ],
            ),
            if (screen._disabledByChange != null)
              const InfoBanner.warning(
                key: Key('login_biometric_changed_banner'),
                title: 'Accesos rápidos desactivados',
                message:
                    'Por seguridad, inicia sesión con tu contraseña para '
                    'volver a activar tus accesos rápidos.',
              ),
            if (AppConfig.demoCodeIncluded && showDemoHelpers)
              _DemoCredentials(),
            if (lock case final lock?)
              SignInLockBanner(lock: lock)
            else if (_showsBanner)
              InfoBanner.error(message: failure!.message),
            // Como en el portal web: «Usuario» con «Tu usuario del SENIAT».
            AppTextField(
              key: const Key('login_username_field'),
              label: 'Usuario',
              hint: 'Tu usuario del SENIAT',
              prefixIcon: LucideIcons.user,
              controller: screen._usernameController,
              enabled: !isSubmitting,
              maxLength: LoginScreen.usernameMaxLength,
              autocorrect: false,
              autofillHints: const [AutofillHints.username],
              errorText: _usernameError,
              onChanged: screen._onFieldEdited,
              textInputAction: TextInputAction.next,
            ),
            AppTextField.password(
              key: const Key('login_password_field'),
              label: 'Contraseña',
              hint: 'Tu contraseña',
              prefixIcon: LucideIcons.lock,
              controller: screen._passwordController,
              enabled: !isSubmitting,
              errorText: _passwordError,
              onChanged: screen._onFieldEdited,
              textInputAction: withCaptcha
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: (_) => withCaptcha
                  ? screen._captchaFocus.requestFocus()
                  : screen._submit(),
            ),
            if (withCaptcha)
              CaptchaField(
                controller: screen._captchaController,
                focusNode: screen._captchaFocus,
                enabled: !isSubmitting,
                errorText: _captchaError,
                onChanged: screen._onFieldEdited,
                onSubmitted: (_) => screen._submit(),
              ),
            // Wrap y no Row: con tipografia grande "Recordarme" y
            // "¿Olvidaste tu contraseña?" no entran juntos en 320px.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                AppCheckbox(
                  key: const Key('login_remember_checkbox'),
                  value: screen._rememberUser,
                  label: 'Recordarme',
                  small: true,
                  onChanged: isSubmitting ? null : screen._setRememberUser,
                ),
                AppTextLink(
                  key: const Key('login_forgot_password'),
                  label: '¿Olvidaste tu contraseña?',
                  onPressed: () =>
                      screen._openRecovery(screen.widget.onForgotPassword),
                ),
              ],
            ),
            AppButton.primary(
              key: const Key('login_submit_button'),
              label: 'Iniciar sesión',
              isLoading: isSubmitting,
              onPressed: screen._canSubmit ? screen._submit : null,
            ),
            AppButton.secondary(
              key: const Key('login_forgot_info'),
              label: 'Recuperar mis datos',
              icon: LucideIcons.userRoundSearch,
              onPressed: () => screen._openRecovery(screen.widget.onForgotInfo),
            ),
            if (screen._canUseBiometrics)
              Center(
                child: AppTextLink(
                  key: const Key('login_biometrics_button'),
                  label: 'Ingresar con llave de acceso',
                  icon: LucideIcons.keyRound,
                  onPressed: isSubmitting || screen._blocked
                      ? null
                      : screen._submitWithBiometrics,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Primer mensaje que el backend devolvio para [field], si hay alguno.
  String? _firstError(Map<String, List<String>> fieldErrors, String field) {
    final messages = fieldErrors[field];
    return (messages == null || messages.isEmpty) ? null : messages.first;
  }
}

/// Contraseña y «Ingresar» dentro de la tarjeta «Ingresar como …» del
/// telefono vinculado. Usa los mismos controladores y el mismo envio que el
/// formulario completo; el usuario es el de la vinculacion y no se escribe.
/// A donde lleva la contraseña del ingreso vinculado.
enum _LinkedPurpose {
  /// Ingresar al Inicio.
  signIn,

  /// Abrir Mi RIF.
  rif,

  /// Facturar.
  invoice,
}

class _LinkedPasswordForm extends StatelessWidget {
  const _LinkedPasswordForm({
    required this.screen,
    required this.isSubmitting,
    required this.failure,
    required this.lock,
    required this.withCaptcha,
  });

  final _LoginScreenState screen;
  final bool isSubmitting;
  final Failure? failure;
  final SignInLock? lock;
  final bool withCaptcha;

  String? get _passwordError => switch (failure) {
    ValidationFailure(:final fieldErrors) => _firstError(
      fieldErrors,
      'password',
    ),
    UnauthorizedFailure(code: SituationBlocked.code) => null,
    UnauthorizedFailure() when screen._lastAttemptBiometric => null,
    UnauthorizedFailure() => LoginScreen.wrongCredentials,
    _ => null,
  };

  String? get _captchaError {
    final current = failure;
    if (!withCaptcha || current is! ValidationFailure) return null;
    return _firstError(current.fieldErrors, 'captcha') ??
        (current.message == AuthNotifier.wrongCaptchaMessage
            ? current.message
            : null);
  }

  /// Frase sobre el campo cuando la contraseña abre Mi RIF o Facturar.
  String? get _purposeHint => switch (screen._linkedPurpose) {
    _LinkedPurpose.signIn => null,
    _LinkedPurpose.rif => 'Escribe tu contraseña para ver tu RIF.',
    _LinkedPurpose.invoice => 'Escribe tu contraseña para facturar.',
  };

  /// Igual que en el formulario: todo fallo que ningun campo muestra va a la
  /// alerta, salvo la red (franja de la tarjeta) y el 423 (su aviso).
  bool get _showsBanner =>
      failure != null &&
      failure is! NetworkFailure &&
      failure?.code != SignInLockoutCodes.locked &&
      _passwordError == null &&
      _captchaError == null;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('linked_password_form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (lock case final lock?)
          SignInLockBanner(lock: lock)
        else if (_showsBanner)
          InfoBanner.error(message: failure!.message),
        if (_purposeHint case final hint?)
          Text(
            hint,
            key: const Key('linked_password_purpose'),
            style: AppTypography.loginCardSubtitle,
          ),
        AppTextField.password(
          key: const Key('login_password_field'),
          label: 'Contraseña',
          hint: 'Tu contraseña',
          prefixIcon: LucideIcons.lock,
          controller: screen._passwordController,
          enabled: !isSubmitting,
          errorText: _passwordError,
          onChanged: screen._onFieldEdited,
          textInputAction: withCaptcha
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted: (_) => withCaptcha
              ? screen._captchaFocus.requestFocus()
              : screen._submit(),
        ),
        if (withCaptcha)
          CaptchaField(
            controller: screen._captchaController,
            focusNode: screen._captchaFocus,
            enabled: !isSubmitting,
            errorText: _captchaError,
            onChanged: screen._onFieldEdited,
            onSubmitted: (_) => screen._submit(),
          ),
        const SizedBox(height: AppSpacing.xxs),
        AppButton.primary(
          key: const Key('login_submit_button'),
          label: screen._linkedPurpose == _LinkedPurpose.signIn
              ? 'Ingresar'
              : 'Continuar',
          isLoading: isSubmitting,
          onPressed: screen._canSubmit ? screen._submit : null,
        ),
      ],
    );
  }

  String? _firstError(Map<String, List<String>> fieldErrors, String field) {
    final messages = fieldErrors[field];
    return (messages == null || messages.isEmpty) ? null : messages.first;
  }
}

/// "Activa tu cuenta": lleva a la pantalla de la cedula, que reparte entre
/// crear la cuenta y reactivarla. Es la tarjeta destacada del diseno: un
/// reflejo la cruza cada 2,8 s para llamar la atencion sobre ella.
class _CreateAccount extends StatelessWidget {
  const _CreateAccount({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      constraints: const BoxConstraints(maxWidth: AppSizes.loginCardMaxWidth),
      child: FeaturedCard(
        key: const Key('login_create_account'),
        semanticLabel: 'Activa tu cuenta',
        onTap: onTap,
        arrow: LucideIcons.arrowRight,
        leading: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.brand50,
            shape: BoxShape.circle,
          ),
          child: const AppIcon(
            LucideIcons.userPlus,
            size: 18,
            color: AppColors.brand900,
          ),
        ),
        title: const Text(
          'Activa tu cuenta',
          style: AppTypography.createAccountTitle,
        ),
        subtitle: const Text(
          'Con tu cédula, en pocos minutos',
          style: AppTypography.createAccountSubtitle,
        ),
      ),
    );
  }
}

/// "Sin conexión", a pantalla completa.
///
/// Hasta el 2026-11-26 tambien mostraba «Cuenta bloqueada» con el 429; el
/// bloqueo temporal (423) es ahora un aviso sobre el formulario.
class _OfflineState extends StatelessWidget {
  const _OfflineState({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final children = [
      Center(
        child: Container(
          width: 80,
          height: 80,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.neutral100,
            shape: BoxShape.circle,
          ),
          child: const AppIcon(
            LucideIcons.wifiOff,
            size: 34,
            color: AppColors.neutral600,
          ),
        ),
      ),
      const TaskTitle(
        centered: true,
        title: 'Sin conexión',
        subtitle: 'Verifica tu conexión a internet e intenta de nuevo.',
      ),
      AppButton.primary(
        key: const Key('login_retry_button'),
        label: 'Reintentar conexión',
        onPressed: onBack,
      ),
    ];

    // El atras del sistema vuelve al formulario, como "Volver": sin esto, en
    // Android cerraria la app (el login es la raiz).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.xl * 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tira con las credenciales de demostracion.
///
/// Solo se monta en el flavor `dev`: quien lo decide es `demoHelpersEnabled`,
/// que sale de `AppConfig.useFakeAuth` y **no puede** ser `true` fuera de dev.
///
/// Va en una sola linea: es una ayuda de desarrollo y no tiene que competir
/// con el formulario.
class _DemoCredentials extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: AppColors.info,
    );
    final valueStyle = labelStyle?.copyWith(fontWeight: FontWeight.w700);

    return InfoBanner.info(
      key: const Key('login_demo_credentials'),
      child: Text.rich(
        TextSpan(
          style: labelStyle,
          children: [
            const TextSpan(text: 'Demo: '),
            TextSpan(
              text: FakeAuthRemoteDataSource.demoUsername,
              style: valueStyle,
            ),
            const TextSpan(text: ' / '),
            TextSpan(
              text: FakeAuthRemoteDataSource.demoPassword,
              style: valueStyle,
            ),
          ],
        ),
      ),
    );
  }
}
