import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/session/login_username.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/read_only_value.dart';
import 'package:seniat/core/widgets/sign_in_lock_banner.dart';
import 'package:seniat/core/widgets/task_title.dart';

/// Credenciales que la pantalla entrega al enviar.
@immutable
class OnboardingCredentials {
  /// Crea las credenciales.
  const OnboardingCredentials({
    required this.username,
    required this.password,
    required this.captchaCode,
    required this.rememberSession,
  });

  /// Usuario SENIAT, sin espacios alrededor.
  final String username;

  /// Contrasena, tal cual se escribio.
  final String password;

  /// Codigo transcrito de la imagen del captcha.
  final String captchaCode;

  /// Estado de la casilla "Recordar sesion".
  final bool rememberSession;
}

/// Textos del login de quien opera una empresa, despues del panel.
///
/// Cambian con el caso de la persona (`login-pn-pj` o `validar-cuenta-pn-pj`
/// del prototipo v3); el envio es el mismo: captcha y `signin`.
@immutable
class OnboardingCompanyLoginTexts {
  /// Crea los textos.
  const OnboardingCompanyLoginTexts({
    required this.title,
    required this.subtitle,
    required this.button,
    required this.userLabel,
    this.stepLabel,
    this.showsStepLabel = true,
  });

  /// Rotulo en vez de "Paso X de N", o `null` para el paso del proceso.
  final String? stepLabel;

  /// `false` deja solo la barra, sin texto: el camino B no numera este paso.
  final bool showsStepLabel;

  /// Titulo.
  final String title;

  /// Bajada.
  final String subtitle;

  /// Texto del boton.
  final String button;

  /// Etiqueta del campo de usuario.
  final String userLabel;
}

/// Construye el bloque del captcha con el estado que le pasa la pantalla.
///
/// La pantalla es duenia del campo —controlador, foco, habilitado— y quien la
/// monta pone el widget que muestra la imagen y la renueva. Ver
/// [OnboardingLoginScreen.captchaBuilder].
typedef OnboardingCaptchaBuilder = Widget Function({
  required TextEditingController controller,
  required FocusNode focusNode,
  required bool enabled,
  required ValueChanged<String> onChanged,
  required ValueChanged<String> onSubmitted,
  String? errorText,
});

/// Inicio de sesion **dentro** del flujo de activacion.
///
/// Es distinta de `LoginScreen`, la pantalla general de la app, aunque se
/// parezcan: aquella abre sesion y deja al usuario en Inicio; esta es un paso
/// del wizard y al terminar continua al checklist. Unificarlas obligaria a que
/// un mismo widget a veces navegue a un lado y a veces al otro.
///
/// **El login es el mismo que el de la app**: captcha verificado y despues
/// `signin`. Pero esta pantalla no lo conoce: `onboarding` no puede importar
/// `auth` (CLAUDE.md, regla 6), asi que el router le inyecta el envio
/// ([onSubmit]), el estado a pintar ([isSubmitting], [errorMessage],
/// [captchaErrorMessage]) y el bloque del captcha ([captchaBuilder]).
///
/// La usan los dos caminos de "ya tengo usuario", el de persona natural y el
/// de empresa —este dos veces: la cuenta de la empresa y despues la de quien
/// la opera—; [companyTexts] da los textos de este ultimo.
class OnboardingLoginScreen extends StatefulWidget {
  /// Crea la pantalla.
  const OnboardingLoginScreen({
    required this.onSubmit,
    required this.captchaBuilder,
    super.key,
    this.isSubmitting = false,
    this.errorMessage,
    this.userErrorMessage,
    this.captchaErrorMessage,
    this.onDismissError,
    this.demoHint,
    this.onBack,
    this.onRecoverAccess,
    this.onActivateAccount,
    this.onNeedHelp,
    this.initialUsername,
    this.process,
    this.companyTexts,
    this.credentialsRejected = false,
    this.signInLock,
    this.showCaptcha = false,
    this.attemptStopped,
  });

  /// Punto del proceso. Con el, la vista v3 del login que "soy nuevo" hace
  /// despues de crear su cuenta: un paso que el diseno no tiene y que el
  /// backend exige (`signup` no devuelve sesion). El usuario va fijo.
  final ProcessStep? process;

  /// Envia las credenciales. Quien la monta decide que pasa al terminar.
  final Future<void> Function(OnboardingCredentials credentials) onSubmit;

  /// Dice si el entorno freno el ultimo intento. Si lo freno, el desafio no se
  /// consumio y el codigo escrito sigue valiendo: no se borra. Sin este
  /// callback, el codigo siempre se limpia.
  final bool Function()? attemptStopped;

  /// Bloque del captcha: imagen, boton de renovar y campo del codigo. Solo
  /// se arma con [showCaptcha].
  final OnboardingCaptchaBuilder captchaBuilder;

  /// Si el backend pidio el captcha para el proximo intento (captcha por
  /// riesgo, 2026-11-23). Al encenderse, el campo aparece bajo la clave y se
  /// lleva el foco.
  final bool showCaptcha;

  /// Textos del login de quien opera una empresa. Requiere [process].
  final OnboardingCompanyLoginTexts? companyTexts;

  /// `true` mientras hay un intento de ingreso en vuelo.
  final bool isSubmitting;

  /// Error del ultimo intento que no pertenece al captcha.
  final String? errorMessage;

  /// Error del usuario escrito, bajo su campo: «El usuario no corresponde a
  /// la cuenta personal de la cédula …» (PRO-12).
  final String? userErrorMessage;

  /// Clave de `ValidationFailure.fieldErrors` para [userErrorMessage].
  static const usernameField = 'username';

  /// Error a pintar bajo el captcha: el codigo no coincide con la imagen.
  final String? captchaErrorMessage;

  /// Descarta el error del intento anterior.
  ///
  /// Se llama al editar cualquier campo y al abrir la pantalla: el estado del
  /// login se comparte con la pantalla general, y un error de alla no deberia
  /// recibir a nadie aca.
  final VoidCallback? onDismissError;

  /// Ayuda con el acceso de demostracion. `null` fuera del modo demo.
  final String? demoHint;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Enlace "Recuperar acceso". Si devuelve el usuario, queda escrito.
  final FutureOr<String?> Function()? onRecoverAccess;

  /// «Activar mi cuenta como persona natural», debajo del login de quien
  /// opera una empresa ([companyTexts]). Si devuelve el usuario, queda
  /// escrito.
  final FutureOr<String?> Function()? onActivateAccount;

  /// Enlace "¿Necesitas ayuda para entrar?".
  final VoidCallback? onNeedHelp;

  /// Usuario con el que arranca el campo. Lo usa "soy nuevo" despues de
  /// crear su cuenta, para que solo falte la clave.
  final String? initialUsername;

  /// `true` si el ultimo intento fue rechazado por las credenciales.
  final bool credentialsRejected;

  /// Bloqueo temporal de `signin` vigente (423, `SignInLockout`), o `null`.
  /// Solo cuenta si es del usuario escrito: el backend bloquea por usuario.
  final SignInLock? signInLock;

  @override
  State<OnboardingLoginScreen> createState() => _OnboardingLoginScreenState();
}

class _OnboardingLoginScreenState extends State<OnboardingLoginScreen> {
  late final _userController = TextEditingController(
    text: widget.initialUsername ?? '',
  );
  final _passwordController = TextEditingController();
  final _captchaController = TextEditingController();

  /// Foco del captcha, para encadenarlo desde la contrasena.
  final _captchaFocus = FocusNode();

  bool _rememberSession = false;

  /// Hay un envio en curso. `isSubmitting` solo se enciende cuando el login
  /// ya cambio el estado, y antes espera la revision nativa del entorno: sin
  /// esta marca, un segundo toque en ese rato lanzaria un segundo `signin`.
  bool _submitting = false;

  /// Envio en curso, ya sea por la marca local o por el estado del login.
  bool get _busy => widget.isSubmitting || _submitting;

  @override
  void initState() {
    super.initState();
    // Despues del primer frame y no aca mismo: descartar el error modifica un
    // provider, y Riverpod no lo permite mientras el arbol se construye.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDismissError?.call();
    });
  }

  @override
  void didUpdateWidget(OnboardingLoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.credentialsRejected && !oldWidget.credentialsRejected) {
      _passwordController.clear();
    }
    if (widget.showCaptcha && !oldWidget.showCaptcha) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _captchaFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _userController.dispose();
    _passwordController.dispose();
    _captchaController.dispose();
    _captchaFocus.dispose();
    super.dispose();
  }

  /// El codigo del captcha, si se muestra, tiene 6 caracteres. Se exige
  /// completo antes de habilitar el boton, igual que los otros dos campos:
  /// mandarlo incompleto solo serviria para que el backend lo rechace.
  bool get _canSubmit =>
      _userController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty &&
      (!widget.showCaptcha || _captchaController.text.trim().length == 6) &&
      !_busy &&
      _lock == null;

  /// [OnboardingLoginScreen.signInLock] si es del usuario escrito.
  SignInLock? get _lock {
    final lock = widget.signInLock;
    return lock != null && lock.isFor(_username) ? lock : null;
  }

  /// Bloque del captcha, o `null` si no se muestra.
  Widget? _captcha(bool isSubmitting) => widget.showCaptcha
      ? widget.captchaBuilder(
          controller: _captchaController,
          focusNode: _captchaFocus,
          enabled: !isSubmitting,
          errorText: widget.captchaErrorMessage,
          onChanged: _onFieldEdited,
          onSubmitted: (_) => _canSubmit ? _submit() : null,
        )
      : null;

  /// La clave pasa al captcha si se muestra; si no, envia.
  void _onPasswordSubmitted(String _) {
    if (widget.showCaptcha) {
      _captchaFocus.requestFocus();
    } else if (_canSubmit) {
      unawaited(_submit());
    }
  }

  /// Abre [action] y escribe el usuario que devuelva: la persona solo pone
  /// la clave.
  Future<void> _openForUser(FutureOr<String?> Function()? action) async {
    final returned = await action?.call();
    if (returned == null || !mounted) return;
    // Si el flujo devolvio un RIF, el campo se queda como estaba.
    final user = LoginUsername.prefillable(returned);
    setState(() {
      if (user != null) _userController.text = user;
      _passwordController.clear();
    });
    widget.onDismissError?.call();
  }

  void _onFieldEdited(String _) {
    widget.onDismissError?.call();
    setState(() {});
  }

  /// Sin espacios en los extremos y con su caja: el backend lo compara
  /// exacto. Desde el 12/11 ningun ingreso usa el RIF.
  String get _username => _userController.text.trim();

  Future<void> _submit() async {
    // Un envio en curso (doble toque, o teclado y boton): el segundo no hace
    // nada.
    if (_submitting) return;
    widget.onDismissError?.call();

    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        OnboardingCredentials(
          username: _username,
          password: _passwordController.text,
          captchaCode: _captchaController.text.trim(),
          rememberSession: _rememberSession,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }

    // Cualquier intento renueva el desafio, asi que el codigo escrito ya no
    // corresponde a la imagen nueva. Si el codigo estaba mal, en cambio, la
    // imagen no cambia; limpiarlo igual obliga a mirarla de nuevo, que es lo
    // que hace la pantalla general. Si el entorno freno el intento, el
    // desafio no se uso y el codigo sigue valiendo.
    if (mounted && !(widget.attemptStopped?.call() ?? false)) {
      setState(_captchaController.clear);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = _busy;
    final errorMessage = widget.errorMessage;
    const submitKey = Key('onboarding_login_submit');
    final onSubmitPressed = _canSubmit ? _submit : null;

    final process = widget.process;
    final companyTexts = widget.companyTexts;
    if (process != null && companyTexts != null) {
      final onNeedHelp = widget.onNeedHelp;
      return ProcessScaffold.at(
        process,
        onBack: widget.onBack,
        stepLabel: companyTexts.stepLabel,
        showsStepLabel: companyTexts.showsStepLabel,
        title: companyTexts.title,
        subtitle: companyTexts.subtitle,
        help: onNeedHelp == null ? null : _HelpLine(onPressed: onNeedHelp),
        children: [
          ..._accountFields(
            userLabel: companyTexts.userLabel,
            button: companyTexts.button,
          ),
          if (widget.onActivateAccount != null) _activateAccount(),
        ],
      );
    }
    if (process != null) {
      final username = widget.initialUsername ?? '';
      return ProcessScaffold.at(
        process,
        onBack: widget.onBack,
        title: 'Inicia sesión',
        subtitle: 'Con tu usuario y la clave que acabas de crear.',
        children: [
          if (username.isNotEmpty)
            ReadOnlyValue(
              label: 'Tu usuario',
              value: username,
              emphasized: true,
            )
          else
            AppTextField(
              key: const Key('onboarding_login_user'),
              label: 'Usuario',
              hint: 'Tu usuario del SENIAT',
              controller: _userController,
              enabled: !isSubmitting,
              prefixIcon: LucideIcons.user,
              autocorrect: false,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              onChanged: _onFieldEdited,
            ),
          AppTextField.password(
            key: const Key('onboarding_login_password'),
            label: 'Clave',
            hint: 'Tu clave',
            controller: _passwordController,
            enabled: !isSubmitting,
            prefixIcon: LucideIcons.lock,
            onChanged: _onFieldEdited,
            textInputAction: widget.showCaptcha
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: _onPasswordSubmitted,
          ),
          ?_captcha(isSubmitting),
          if (_lock case final lock?)
            SignInLockBanner(lock: lock)
          else if (errorMessage != null)
            InfoBanner.error(
              key: const Key('onboarding_login_error'),
              message: errorMessage,
            ),
          AppButton.primary(
            key: submitKey,
            label: 'Iniciar sesión',
            showArrow: true,
            isLoading: isSubmitting,
            onPressed: onSubmitPressed,
          ),
        ],
      );
    }

    return _personForm();
  }

  /// Login de quien ya tiene usuario (`ob-ex-login`). Va fuera del proceso:
  /// este recien arranca cuando se reconoce la cuenta.
  Widget _personForm() {
    final onNeedHelp = widget.onNeedHelp;
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              TaskTitle(
                stepLabel: 'Persona natural, usuario existente',
                title: 'Ingresa con tu cuenta SENIAT',
                subtitle: 'Usa tu usuario y tu clave de siempre.',
                onBack: widget.onBack,
              ),
              ..._accountFields(userLabel: 'Usuario', button: 'Iniciar sesión'),
              if (onNeedHelp != null) _HelpLine(onPressed: onNeedHelp),
            ],
          ),
        ),
      ),
    );
  }

  /// «¿Aún no tienes cuenta personal en SeniatApp?» con su boton, separado
  /// del login por una linea (`login-pn-pj`).
  Widget _activateAccount() => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.neutral100)),
    ),
    child: Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Text(
            '¿Aún no tienes cuenta personal en SeniatApp?',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.neutral500),
          ),
          AppButton.secondary(
            key: const Key('onboarding_login_activate_account'),
            label: 'Activar mi cuenta como persona natural',
            icon: LucideIcons.userPlus,
            onPressed: _busy
                ? null
                : () => unawaited(_openForUser(widget.onActivateAccount)),
          ),
        ],
      ),
    ),
  );

  /// Avisos, campos y boton del login con la cuenta personal.
  List<Widget> _accountFields({
    required String userLabel,
    required String button,
  }) {
    final isSubmitting = _busy;
    final message = widget.errorMessage;
    final demoHint = widget.demoHint;
    // Bloqueada solo si el servidor lo dijo (423): no se cuenta en el
    // telefono (decision de Ezequiel, 2026-11-23).
    final lock = _lock;

    return [
      if (lock != null)
        SignInLockBanner(lock: lock)
      else if (widget.credentialsRejected)
        const InfoBanner.error(
          key: Key('onboarding_login_error'),
          title: 'Usuario o clave incorrectos',
          message: 'Verifica tus datos e intenta de nuevo.',
        )
      else if (message != null)
        InfoBanner.error(
          key: const Key('onboarding_login_error'),
          message: message,
        ),
      AppTextField(
        key: const Key('onboarding_login_user'),
        label: userLabel,
        hint: 'Tu usuario del SENIAT',
        prefixIcon: LucideIcons.user,
        controller: _userController,
        maxLength: 60,
        autocorrect: false,
        autofillHints: const [AutofillHints.username],
        enabled: !isSubmitting,
        errorText: widget.userErrorMessage,
        textInputAction: TextInputAction.next,
        onChanged: _onFieldEdited,
      ),
      AppTextField.password(
        key: const Key('onboarding_login_password'),
        label: 'Clave',
        hint: 'Tu clave',
        controller: _passwordController,
        enabled: !isSubmitting,
        prefixIcon: LucideIcons.lock,
        onChanged: _onFieldEdited,
        textInputAction: widget.showCaptcha
            ? TextInputAction.next
            : TextInputAction.done,
        onSubmitted: _onPasswordSubmitted,
      ),
      ?_captcha(isSubmitting),
      _RememberRow(
        value: _rememberSession,
        onChanged: (value) => setState(() => _rememberSession = value),
        onRecoverAccess: widget.onRecoverAccess == null
            ? null
            : () => unawaited(_openForUser(widget.onRecoverAccess)),
      ),
      AppButton.primary(
        key: const Key('onboarding_login_submit'),
        label: button,
        showArrow: true,
        isLoading: isSubmitting,
        onPressed: _canSubmit ? _submit : null,
      ),
      if (demoHint != null) InfoBanner.info(message: demoHint),
    ];
  }
}

/// Ayuda al pie del login (`Ayuda` del kit v3).
class _HelpLine extends StatelessWidget {
  const _HelpLine({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.xxs,
    children: [
      Text(
        '¿Necesitas ayuda para ingresar?',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.neutral500,
        ),
      ),
      AppTextLink(label: 'Centro de ayuda', onPressed: onPressed),
    ],
  );
}

/// Fila de "Recordar sesion" y el enlace de recuperar acceso.
///
/// La casilla es [AppCheckbox]: antes esta pantalla dibujaba la suya a mano,
/// y tener dos casillas parecidas pero distintas en la misma app es justo lo
/// que el sistema de diseno existe para evitar.
class _RememberRow extends StatelessWidget {
  const _RememberRow({
    required this.value,
    required this.onChanged,
    this.onRecoverAccess,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onRecoverAccess;

  @override
  Widget build(BuildContext context) {
    // Wrap y no Row: con tipografia grande "Recordar sesión" y "Recuperar
    // acceso" no entran juntos en 320px, y un Row los desbordaria.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        AppCheckbox(
          value: value,
          label: 'Recordar sesión',
          onChanged: onChanged,
        ),
        if (onRecoverAccess != null)
          AppTextLink(label: 'Recuperar acceso', onPressed: onRecoverAccess),
      ],
    );
  }
}
