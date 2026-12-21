import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/step_result_screen.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_document.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/domain/recovery_rules.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/recovery_outcome.dart';
import 'package:seniat/features/recovery/presentation/screens/recovery_channel_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recovery_identify_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recovery_new_password_screen.dart';
import 'package:seniat/features/recovery/presentation/widgets/company_forgot_everything.dart';
import 'package:seniat/features/recovery/presentation/widgets/no_code_sheet.dart';
import 'package:seniat/features/recovery/presentation/widgets/recovery_exit_dialog.dart';
import 'package:seniat/features/recovery/presentation/widgets/resend_captcha_sheet.dart';

/// Documento de la cuenta que inicio sesion, para cambiarle la clave.
///
/// En una sesion de switch es el de origen: la clave es de quien entro, no
/// de la empresa en cuyo nombre opera. `null` si todavia no se sabe quien es;
/// entonces el flujo pide el documento como en el login.
///
/// Recibe el `read` de un `Ref` o de un `WidgetRef`: lo usan el menu del
/// Perfil y el proceso de actualizacion de datos.
RecoveryDocument? sessionRecoveryAccount(
  T Function<T>(ProviderListenable<T> provider) read,
) {
  final rif =
      read(sessionLinksProvider).origin?.rif ??
      read(sessionTaxpayerProvider)?.rif;
  if (rif == null) return null;
  return RecoveryDocument(
    type: RecoveryDocumentType.rif,
    number: formatRif(rif),
  );
}

/// Rutas de "Olvidé mi contraseña": identificacion, metodo, codigo y clave
/// nueva (`/api/user/password-recovery/*`).
///
/// **Son rutas planas**, con el path completo, y no anidadas: cada `push`
/// agrega una sola pagina y la raiz se encuentra por su nombre al volver al
/// login.
///
/// La pantalla del codigo y las pantallas finales son las del onboarding,
/// compuestas aca como hace Perfil: el router puede conocer varias features.
///
/// "Olvidé mi contraseña" es tambien el cambio de clave con la sesion abierta,
/// desde el Perfil o desde el proceso de actualizacion: el flujo empieza con
/// la cuenta de la sesion (`PasswordRecoveryFlow.start(account:)`) y cambian
/// el titulo, el documento (fijo) y la salida, que vuelve a quien lo abrio.
///
/// Y es «Recupere la clave de la empresa» desde el acceso empresarial
/// (`PasswordRecoveryFlow.start(forCompany:)`): el RIF es J o G, los textos
/// son los de `RecuperarClaveEmpresa` y al terminar vuelve a ese acceso con
/// el RIF escrito.
abstract final class RecoveryRoutes {
  /// Con lo que se cierra el flujo cuando la clave cambio con la sesion
  /// abierta. Abandonar lo cierra sin valor.
  static const passwordChanged = 'password-changed';

  /// Raiz del flujo: la pantalla de identificacion.
  static const String root = Routes.forgotPassword;

  /// Eleccion del canal del codigo.
  static const channel = '$root/channel';

  /// Codigo de uso unico.
  static const code = '$root/code';

  /// Clave nueva.
  static const password = '$root/password';

  /// Clave cambiada.
  static const done = '$root/done';

  /// Patron de las pantallas finales. Para navegar, [ended].
  static const endedPattern = '$root/ended/:end';

  /// Pantalla final para [end].
  ///
  /// Termina en `assert` por la trampa de siempre: una ruta con un parametro
  /// sin resolver igual matchea y el parametro toma el valor literal.
  static String ended(RecoveryEnd end) {
    final path = endedPattern.replaceFirst(':end', end.name);
    assert(
      !path.contains(':'),
      'La ruta $path quedo con un parametro sin resolver',
    );
    return path;
  }

  /// Construye las rutas.
  static List<RouteBase> build() => _passwordFlow();

  static List<RouteBase> _passwordFlow() {
    return [
      GoRoute(
        path: root,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) => RecoveryIdentifyScreen(
            title: _passwordTitle(ref),
            process: _step(ref, 1),
            lockedUsername: ref.watch(
              passwordRecoveryFlowProvider.select((flow) => flow.account),
            ),
            // Con la sesion abierta la cuenta ya se conoce, y una empresa no
            // recupera los datos de una persona.
            onRecoverData:
                ref.watch(
                  passwordRecoveryFlowProvider.select(
                    (flow) => flow.fromSession || flow.forCompany,
                  ),
                )
                ? null
                : () => unawaited(_openDataRecovery(context, ref)),
            heading: _isCompany(ref)
                ? 'Recupera la clave de la empresa'
                : 'Identificación',
            subtitle: _isCompany(ref)
                ? 'Te enviaremos un código al correo o al teléfono '
                      'registrados de la empresa.'
                : null,
            usernameLabel: _isCompany(ref)
                ? 'Usuario de la empresa'
                : 'Usuario',
            footer: _isCompany(ref) ? _forgotEverything(context) : null,
            showCaptcha: ref.watch(captchaGateProvider),
            onBack: () => _finishAtLogin(context, ref),
            onSubmit: (username, captchaCode) async {
              final outcome = await ref
                  .read(passwordRecoveryFlowProvider.notifier)
                  .identify(username: username, captchaCode: captchaCode);
              if (!context.mounted) return null;
              return _follow(context, outcome, next: channel);
            },
          ),
        ),
      ),
      GoRoute(
        path: channel,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final flow = ref.watch(passwordRecoveryFlowProvider);
            return RecoveryChannelScreen(
              process: _step(ref, 2),
              destinations: (email: flow.maskedEmail, phone: flow.maskedPhone),
              title: flow.forCompany
                  ? '¿Dónde recibes el código?'
                  : '¿Dónde recibo el código?',
              subtitle: flow.forCompany
                  ? 'Elige el correo o el teléfono registrados de la empresa.'
                  : 'Selecciona tu correo o teléfono registrado.',
              footer: flow.forCompany
                  ? CompanyNoAccessToggle(
                      onActivatePerson: () => _openPersonActivation(context),
                    )
                  // Sin ese correo ni ese telefono el codigo no llega:
                  // «Recuperar mis datos» valida con la cedula y el rostro.
                  : flow.fromSession
                  ? null
                  : _lostContacts(context, ref),
              onBack: context.pop,
              onSubmit: (channel) async {
                final flow = ref.read(passwordRecoveryFlowProvider.notifier);
                final outcome = await _sendWithCaptcha(
                  context,
                  needsCaptcha: flow.sendNeedsCaptcha,
                  send: (captchaCode) =>
                      flow.sendCode(channel, captchaCode: captchaCode),
                );
                if (outcome == null || !context.mounted) return null;
                return _follow(context, outcome, next: code);
              },
            );
          },
        ),
      ),
      GoRoute(
        path: code,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final delivery = ref.watch(passwordRecoveryFlowProvider).delivery;
            // Solo pasa si el flujo se reinicio con esta pagina en la pila.
            if (delivery == null) return const SizedBox.shrink();
            final flow = ref.read(passwordRecoveryFlowProvider.notifier);

            return _codeScreen(
              context,
              forCompany: ref.read(passwordRecoveryFlowProvider).forCompany,
              process: _step(ref, 3),
              channel: delivery.channel,
              destination: delivery.destination,
              expiresAt: delivery.expiresAt,
              onSubmitCode: (code) async {
                final outcome = await flow.verifyCode(code);
                if (!context.mounted) return const OtpAccepted();
                return _otpCheck(context, outcome, next: password);
              },
              onNoCode: () => unawaited(_noCode(context, ref)),
              onResend: () async {
                // Cada reenvio lleva captcha (backend, 2026-11-30). Sin
                // reenvios, `resendCode` lo dice sin llamar: no se pide.
                final outcome = flow.canResend
                    ? await showResendCaptchaSheet(
                        context,
                        send: (captchaCode) =>
                            flow.resendCode(captchaCode: captchaCode),
                      )
                    : await flow.resendCode();
                if (outcome == null) return const OtpResendCancelled();
                if (!context.mounted) return const OtpResendFailed('');
                final sent = ref.read(passwordRecoveryFlowProvider).delivery!;
                return _otpResend(
                  context,
                  outcome,
                  destination: sent.destination,
                  expiresAt: sent.expiresAt,
                );
              },
            );
          },
        ),
      ),
      GoRoute(
        path: password,
        builder: (context, state) => Consumer(
          // El atras del sistema y el gesto de iOS pasan por `onBack` (el
          // proceso v3 los intercepta): preguntan antes de salir.
          builder: (context, ref, _) => RecoveryNewPasswordScreen(
            title: _isCompany(ref)
                ? 'Crea la nueva clave de la empresa'
                : 'Crea tu nueva clave',
            actionLabel: _isCompany(ref) ? 'Guardar clave' : 'Aceptar',
            process: _step(ref, 4),
            onBack: () => unawaited(_confirmExit(context, ref)),
            onSubmit: (newPassword) async {
              final outcome = await ref
                  .read(passwordRecoveryFlowProvider.notifier)
                  .changePassword(newPassword);
              // El backend desactiva la biometria de la cuenta al cambiarle
              // la clave. La de una empresa no es la de la persona: su
              // biometria sigue.
              if (outcome is RecoveryProceed && !_isCompany(ref)) {
                await ref
                    .read(phoneLinkServiceProvider)
                    .forgetFor(ref.read(passwordRecoveryFlowProvider).username);
              }
              if (!context.mounted) return null;
              return _follow(context, outcome, next: done);
            },
          ),
        ),
      ),
      GoRoute(
        path: done,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final fromSession = ref.watch(
              passwordRecoveryFlowProvider.select((flow) => flow.fromSession),
            );
            // El login recibe el usuario para no pedirlo. Con la sesion no
            // hay login al que volver: quien abrio el flujo solo necesita
            // saber que la clave cambio.
            void leave() {
              final flow = ref.read(passwordRecoveryFlowProvider);
              _finishAtLogin(
                context,
                ref,
                result: fromSession ? passwordChanged : flow.username,
              );
            }

            if (ref.read(passwordRecoveryFlowProvider).forCompany) {
              return _backDoes(
                leave,
                child: StepResultScreen(
                  process: _step(ref, 1).completed,
                  title: 'Clave de la empresa actualizada',
                  message:
                      'Ya puedes ingresar con el usuario de la empresa y la '
                      'nueva clave. Te enviamos un aviso al '
                      '${_noticeChannel(ref)} registrado.',
                  actionLabel: _exitLabel(ref),
                  onAction: leave,
                ),
              );
            }
            return _backDoes(
              leave,
              child: StepResultScreen(
                process: _step(ref, 1).completed,
                title: 'Contraseña actualizada',
                // Desde el Perfil la sesion sigue abierta: el backend no la
                // cierra al cambiar la clave.
                message: fromSession
                    ? 'Úsala la próxima vez que inicies sesión.'
                    : 'Ya puedes iniciar sesión con tu usuario y tu nueva '
                          'clave.',
                actionLabel: _exitLabel(ref),
                onAction: leave,
              ),
            );
          },
        ),
      ),
      _endedRoute(),
    ];
  }

  /// «¿Ya no tienes ese correo ni ese teléfono? Recuperar mis datos», bajo el
  /// metodo (diseno del 12/11).
  static Widget _lostContacts(BuildContext context, WidgetRef ref) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text(
        '¿Ya no tienes ese correo ni ese teléfono?',
        textAlign: TextAlign.center,
        style: AppTypography.cardDescription,
      ),
      AppTextLink(
        key: const Key('recovery_lost_contacts'),
        label: 'Recuperar mis datos',
        onPressed: () => unawaited(_openDataRecovery(context, ref)),
      ),
    ],
  );

  /// `true` si es la clave de la empresa.
  static bool _isCompany(WidgetRef ref) =>
      ref.watch(passwordRecoveryFlowProvider.select((flow) => flow.forCompany));

  /// Por donde llego el codigo, que es por donde avisa el backend del cambio.
  static String _noticeChannel(WidgetRef ref) =>
      ref.read(passwordRecoveryFlowProvider).delivery?.channel ==
          RecoveryChannel.sms
      ? 'teléfono'
      : 'correo';

  /// «¿Olvidó todos los datos de la empresa?», debajo del RIF.
  static Widget _forgotEverything(BuildContext context) =>
      CompanyForgotEverything(
        onActivatePerson: () => _openPersonActivation(context),
      );

  /// Abre «Cree o reactive su cuenta» de persona natural encima de la
  /// recuperacion: al volver, la persona sigue donde estaba.
  static void _openPersonActivation(BuildContext context) =>
      unawaited(context.push(OnboardingRoutes.situation));

  /// Abre "Recupere sus datos" desde la identificacion. Si termina con un
  /// usuario, sale tambien de este flujo y se lo lleva al login.
  static Future<void> _openDataRecovery(
    BuildContext context,
    WidgetRef ref,
  ) async {
    // Desde el acceso personal de una empresa, sin captcha (backend
    // `fde0049d`).
    ref
        .read(accountRecoveryFlowProvider.notifier)
        .start(
          companySessionToken: ref
              .read(passwordRecoveryFlowProvider)
              .companySessionToken,
        );
    final rif = await context.push<String>(Routes.forgotInfo);
    if (rif == null || !context.mounted) return;
    _finishAtLogin(context, ref, result: rif);
  }

  /// Paso [step] del flujo en el encabezado: identificar, canal, codigo y
  /// clave.
  static ProcessStep _step(WidgetRef ref, int step) =>
      ProcessStep(name: _passwordTitle(ref), step: step, total: 4);

  /// Titulo de "Olvidé mi contraseña", que desde el Perfil es el cambio de
  /// clave.
  static String _passwordTitle(WidgetRef ref) {
    final flow = ref.watch(passwordRecoveryFlowProvider);
    if (flow.forCompany) return 'Recupera la clave de la empresa';
    return flow.fromSession ? 'Cambiar contraseña' : 'Recuperación de acceso';
  }

  /// Boton que saca del flujo: al login, o al Perfil si se entro desde ahi.
  /// En los dos casos lo hace [_finishAtLogin], que vuelve a la pagina de
  /// abajo.
  static String _exitLabel(WidgetRef ref) {
    final flow = ref.watch(passwordRecoveryFlowProvider);
    if (flow.forCompany) return 'Volver al acceso empresarial';
    if (!flow.fromSession) return 'Volver al inicio de sesión';
    return flow.duringOnboarding
        ? 'Volver a la actualización'
        : 'Volver al perfil';
  }

  /// Navega segun [outcome] y devuelve el mensaje que la pantalla muestra, o
  /// `null` si ya navego.
  static String? _follow(
    BuildContext context,
    RecoveryOutcome outcome, {
    required String next,
  }) {
    switch (outcome) {
      case RecoveryProceed():
        unawaited(context.push(next));
        return null;
      case RecoveryStay(:final message):
        return message;
      case RecoveryStop(:final end, :final message):
        unawaited(context.push(ended(end), extra: message));
        return null;
    }
  }

  /// Manda un codigo de «Olvidé mi contraseña» con [send]. Con
  /// [needsCaptcha] pide antes el captcha en una hoja; sin el, manda directo,
  /// y si el servidor lo exige igual (`CAPTCHA_REQUIRED`) abre la hoja y
  /// vuelve a intentar. `null` si se cerro la hoja sin enviar.
  static Future<RecoveryOutcome?> _sendWithCaptcha(
    BuildContext context, {
    required bool needsCaptcha,
    required Future<RecoveryOutcome> Function(String? captchaCode) send,
  }) async {
    if (!needsCaptcha) {
      final outcome = await send(null);
      if (outcome
          case RecoveryStay(
            reason: RecoveryRejection.captchaRequired,
          )
          when context.mounted) {
        return showResendCaptchaSheet(context, send: send);
      }
      return outcome;
    }
    return showResendCaptchaSheet(context, send: send);
  }

  /// La pantalla del codigo del onboarding, sin "Paso N de 9" y con los
  /// textos de la recuperacion.
  static Widget _codeScreen(
    BuildContext context, {
    required bool forCompany,
    required ProcessStep process,
    required RecoveryChannel channel,
    required String destination,
    required DateTime? expiresAt,
    required Future<OtpCheck> Function(String code) onSubmitCode,
    required Future<OtpResend> Function() onResend,
    required VoidCallback onNoCode,
  }) => OtpVerificationScreen(
    channel: channel == RecoveryChannel.email
        ? ContactChannel.email
        : ContactChannel.phone,
    destination: displayDestination(destination),
    process: process,
    title: 'Ingresa el código',
    // Persona: los textos de Alex Garrido (10/11). La empresa conserva los
    // de su recuperacion en el diseno.
    subtitle: forCompany
        ? 'Lo enviamos a ${displayDestination(destination)}.'
        : 'Código enviado a ${displayDestination(destination)}.',
    pasteLabel: forCompany ? 'Pegar código' : 'Pega el código',
    errorTitle: forCompany ? null : 'Código inválido',
    changeLabel: 'Cambiar método',
    showsStep: false,
    expiresAt: expiresAt,
    resendCooldown: const Duration(seconds: 60),
    onBack: context.pop,
    onChangeDestination: context.pop,
    onSubmitCode: onSubmitCode,
    onResend: onResend,
    onNoCode: onNoCode,
  );

  /// Mensaje del fin «canal asistido» que se elige desde
  /// «¿No te llegó el código?».
  static const noCodeAssistedMessage =
      'Si el código no te llega por correo ni por SMS, el SENIAT te atiende '
      'por el canal asistido.';

  /// «¿No te llegó el código?»: el envio respondio bien, pero eso no prueba
  /// que el codigo salio (backend, 2026-12-04). «Recuperar mis datos» solo
  /// para una persona sin sesion, como bajo el metodo.
  static Future<void> _noCode(BuildContext context, WidgetRef ref) {
    final flow = ref.read(passwordRecoveryFlowProvider);
    return showNoCodeSheet(
      context,
      onRecoverData: flow.forCompany || flow.fromSession
          ? null
          : () => unawaited(_openDataRecovery(context, ref)),
      onAssistedChannel: () => unawaited(
        context.push(
          ended(RecoveryEnd.assistedChannel),
          extra: noCodeAssistedMessage,
        ),
      ),
    );
  }

  /// Lo que ve la pantalla del codigo despues de validar: sigue a [next],
  /// muestra el rechazo, o va a la pantalla final.
  static OtpCheck _otpCheck(
    BuildContext context,
    RecoveryOutcome outcome, {
    required String next,
  }) {
    switch (outcome) {
      case RecoveryProceed():
        unawaited(context.push(next));
        return const OtpAccepted();
      case RecoveryStay(:final message, :final reason):
        return OtpRejected(
          message,
          needsNewCode: reason == RecoveryRejection.codeExpired,
        );
      case RecoveryStop(:final end, :final message):
        unawaited(context.push(ended(end), extra: message));
        return OtpRejected(message);
    }
  }

  /// Lo que ve la pantalla del codigo despues de reenviar. [destination] y
  /// [expiresAt] son los del ultimo envio, que tras un exito es el nuevo.
  static OtpResend _otpResend(
    BuildContext context,
    RecoveryOutcome outcome, {
    required String destination,
    required DateTime? expiresAt,
  }) {
    switch (outcome) {
      case RecoveryProceed():
        return OtpResent(
          destination: displayDestination(destination),
          expiresAt: expiresAt,
        );
      // Sin reenvios, o el tope de la sesion o de la hora: «Reenviar» se
      // apaga.
      case RecoveryStay(:final message, :final reason):
        return OtpResendFailed(
          message,
          exhausted: reason == RecoveryRejection.tooManyCodes,
        );
      case RecoveryStop(:final end, :final message):
        unawaited(context.push(ended(end), extra: message));
        return OtpResendFailed(message);
    }
  }

  /// Envuelve una pantalla final para que el atras del sistema haga lo mismo
  /// que su boton.
  ///
  /// Debajo queda un paso que ya se gasto (la clave cambiada, la sesion
  /// cerrada): volver ahi solo llevaria a "venció", y saltearia la limpieza
  /// del flujo.
  static Widget _backDoes(VoidCallback action, {required Widget child}) =>
      PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) action();
        },
        child: child,
      );

  /// Pregunta y, si la persona elige salir, vuelve al login.
  ///
  /// El servidor no admite repetir un paso ya cumplido: con el codigo
  /// validado no se puede volver a la pantalla del codigo, y con las
  /// respuestas acertadas la sesion ya se cerro.
  static Future<void> _confirmExit(BuildContext context, WidgetRef ref) async {
    if (!await confirmRecoveryExit(context) || !context.mounted) return;
    _finishAtLogin(context, ref);
  }

  static GoRoute _endedRoute() => GoRoute(
    path: endedPattern,
    builder: (context, state) => _endScreen(
      context,
      _endOf(state.pathParameters['end']),
      state.extra is String ? state.extra! as String : null,
    ),
  );

  static RecoveryEnd _endOf(String? name) {
    for (final end in RecoveryEnd.values) {
      if (end.name == name) return end;
    }
    return RecoveryEnd.expired;
  }

  static Widget _endScreen(
    BuildContext context,
    RecoveryEnd end,
    String? message,
  ) {
    return Consumer(
      builder: (context, ref, _) {
        void restart() {
          ref.read(passwordRecoveryFlowProvider.notifier).restart();
          // La sesion dura 15 minutos y el captcha 300 s: el que muestra la
          // identificacion ya vencio. Nadie lo renueva solo, porque el login
          // y esa pagina lo siguen observando. Sin el aviso no hay ninguno.
          if (ref.read(captchaGateProvider)) {
            unawaited(ref.read(captchaProvider.notifier).refresh());
          }
          Navigator.of(context).popUntil(
            (route) => route.settings.name == root || route.isFirst,
          );
        }

        final (title, actionLabel, action) = switch (end) {
          RecoveryEnd.expired => (
            'Tu recuperación venció',
            'Comenzar de nuevo',
            restart,
          ),
          RecoveryEnd.tooManyCodes => (
            'Pidió demasiados códigos',
            'Comenzar de nuevo',
            restart,
          ),
          RecoveryEnd.assistedChannel => (
            'Dirígete al canal asistido',
            _exitLabel(ref),
            () => _finishAtLogin(context, ref),
          ),
        };

        return _backDoes(
          action,
          child: StepResultScreen.failure(
            process: _step(ref, 1).completed,
            title: title,
            message: message,
            actionLabel: actionLabel,
            onAction: action,
          ),
        );
      },
    );
  }

  /// Sale de la recuperacion a lo que esta debajo en la pila, y le devuelve
  /// [result] como resultado del `push` con el que la abrio: el usuario al
  /// login, o [passwordChanged] a quien cambio la clave con la sesion abierta.
  ///
  /// El cambio de clave sale igual: debajo de la raiz del flujo queda el
  /// Perfil o el proceso de actualizacion, y la sesion sigue abierta.
  ///
  /// `popUntil` y no `go`: `go` armaria la pila desde la ruta y reharia el
  /// login, perdiendo lo escrito. El flujo se limpia **despues**
  /// de sacar las paginas, para que ninguna se redibuje sin datos.
  static void _finishAtLogin(
    BuildContext context,
    WidgetRef ref, {
    String? result,
  }) {
    final navigator = Navigator.of(context);
    final reset = ref.read(passwordRecoveryFlowProvider.notifier).reset;
    navigator.popUntil(
      (route) => route.settings.name == root || route.isFirst,
    );
    if (navigator.canPop()) navigator.pop(result);
    reset();
  }
}
