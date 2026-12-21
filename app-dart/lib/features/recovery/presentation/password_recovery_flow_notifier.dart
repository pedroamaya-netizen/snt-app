import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/password_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_state.dart';
import 'package:seniat/features/recovery/presentation/recovery_identify_step.dart';
import 'package:seniat/features/recovery/presentation/recovery_outcome.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';

part 'password_recovery_flow_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod: los pasos pegan a la red y
/// la recuperacion de un fallo la decide la persona.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// "Olvidé mi contraseña" en curso, sobre `/api/user/password-recovery/*`.
///
/// **Es `keepAlive`**: las pantallas del flujo se apilan y cada una lee lo que
/// guardo la anterior. Se limpia con [start] al entrar y con [reset] al salir,
/// para que el permiso de cambio no quede en memoria.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class PasswordRecoveryFlow extends _$PasswordRecoveryFlow {
  /// Quien ya uso el envio y los tres reenvios. El ultimo codigo sigue
  /// valiendo, asi que no se pide otro ni se termina el flujo.
  static const noResendsLeftMessage =
      'Ya pediste todos los códigos de esta recuperación. Usa el último que '
      'te llegó.';

  PasswordRecoveryRepository get _repository =>
      ref.read(passwordRecoveryRepositoryProvider);

  @override
  PasswordRecoveryFlowState build() => const PasswordRecoveryFlowState();

  /// Empieza una recuperacion nueva, descartando la anterior.
  ///
  /// Con [account] es el cambio de clave con la sesion abierta: la
  /// identificacion queda fija en el usuario de quien inicio sesion. Con
  /// [duringOnboarding] se vuelve al proceso de actualizacion, no al Perfil.
  /// Con [forCompany] es la clave de la empresa, desde el acceso empresarial.
  /// Con [companySessionToken] es la clave de una persona desde el acceso de
  /// esa empresa: «Recuperar mis datos» sigue sin captcha.
  void start({
    String? account,
    bool duringOnboarding = false,
    bool forCompany = false,
    String? companySessionToken,
  }) => state = PasswordRecoveryFlowState(
    account: account,
    duringOnboarding: duringOnboarding,
    forCompany: forCompany,
    companySessionToken: companySessionToken,
  );

  /// Empieza de nuevo despues de un fin, con la misma cuenta: quien venia del
  /// Perfil no puede terminar con el documento libre.
  void restart() => start(
    account: state.account,
    duringOnboarding: state.duringOnboarding,
    forCompany: state.forCompany,
    companySessionToken: state.companySessionToken,
  );

  /// Olvida todo, incluido el permiso de cambio.
  void reset() => state = const PasswordRecoveryFlowState();

  /// Paso 1: comprueba el usuario y el captcha, e identifica.
  ///
  /// Desde el diseno del 12/11 se identifica con el **usuario**, nunca con el
  /// RIF: quien no lo recuerda va a «Recuperar mis datos».
  ///
  /// Un `200` no prueba que el usuario exista (backend, 2026-12-04): a uno
  /// inexistente, o sin ningun contacto, el servidor le abre una sesion
  /// senuelo que nunca entrega un codigo. Por eso aca no hay fin por usuario
  /// desconocido ni por falta de contacto.
  Future<RecoveryOutcome> identify({
    required String username,
    required String captchaCode,
  }) {
    final user = username.trim();
    return RecoveryIdentifyStep.runForUser(
      ref,
      username: user,
      captchaCode: captchaCode,
      call: (captchaToken) =>
          _repository.identify(username: user, captchaToken: captchaToken),
      resolve: (reply) {
        // Estado nuevo y no `copyWith`: quien vuelve atras y busca otro
        // usuario no puede heredar los destinos ni el envio del anterior, y
        // `copyWith` conserva lo que llega en `null`.
        return recoveryOutcomeOf(
          reply,
          (start) => state = PasswordRecoveryFlowState(
            account: state.account,
            duringOnboarding: state.duringOnboarding,
            forCompany: state.forCompany,
            companySessionToken: state.companySessionToken,
            username: user,
            token: start.token,
            maskedEmail: start.maskedEmail,
            maskedPhone: start.maskedPhone,
          ),
        );
      },
    );
  }

  /// `true` si el proximo envio lleva captcha: ya salio un codigo en esta
  /// sesion (backend, 2026-11-30). Vale para el reenvio y para pedir por el
  /// otro canal. Un envio que fallo no deja `delivery`, como tampoco cuenta
  /// para el servidor.
  bool get sendNeedsCaptcha => state.delivery != null;

  /// `false` si ya se usaron todos los reenvios: [resendCode] responde sin
  /// llamar, y la pantalla no tiene que pedir un captcha para eso.
  bool get canResend => state.delivery?.resendsLeft != 0;

  /// Paso 2, desde la pantalla de metodo: manda un codigo por [channel].
  ///
  /// Con [sendNeedsCaptcha], [captchaCode] es lo que se escribio en el
  /// captcha que esta en pantalla.
  Future<RecoveryOutcome> sendCode(
    RecoveryChannel channel, {
    String? captchaCode,
  }) => _send(
    channel,
    captchaCode,
    (reply) => recoveryOutcomeOf(
      reply,
      (delivery) => state = state.copyWith(delivery: delivery),
    ),
  );

  /// Paso 2 otra vez, desde la pantalla del codigo: reenvia por el canal del
  /// ultimo envio, con [captchaCode].
  ///
  /// Sin reenvios no llama. Y si el servidor responde que se agotaron, se
  /// queda en la pantalla en vez de terminar: el ultimo codigo sigue valiendo.
  Future<RecoveryOutcome> resendCode({String? captchaCode}) async {
    final last = state.delivery!;
    if (last.resendsLeft == 0) {
      return const RecoveryStay(
        noResendsLeftMessage,
        reason: RecoveryRejection.tooManyCodes,
      );
    }
    return _send(last.channel, captchaCode, (reply) {
      if (reply case RecoveryRejected(
        reason: RecoveryRejection.tooManyCodes,
        :final message,
      )) {
        return RecoveryStay(message, reason: RecoveryRejection.tooManyCodes);
      }
      return recoveryOutcomeOf(
        reply,
        (delivery) => state = state.copyWith(delivery: delivery),
      );
    });
  }

  /// Verifica el captcha si vino [captchaCode], manda el codigo y deja lo
  /// demas a [resolve].
  ///
  /// El servidor gasta el captcha salga bien o mal, salvo cuando su propio
  /// servicio no respondio ([RiskCaptcha.keepsToken]): ahi se conserva. Un
  /// rechazo del captcha (vencido, ya usado o faltante) queda como
  /// [RecoveryStay] con su motivo, para que la pantalla siga pidiendolo. No
  /// toca `CaptchaGate`: este captcha no es por riesgo, se pide siempre.
  Future<RecoveryOutcome> _send(
    RecoveryChannel channel,
    String? captchaCode,
    RecoveryOutcome Function(RecoveryReply<CodeDelivery> reply) resolve,
  ) async {
    String? captchaToken;
    if (captchaCode != null) {
      final challenge = ref.read(captchaProvider).value;
      if (challenge == null) {
        return const RecoveryStay(
          RecoveryIdentifyStep.missingCaptchaMessage,
          reason: RecoveryRejection.captcha,
        );
      }
      final rejected = await RecoveryIdentifyStep.checkCaptcha(
        ref,
        challenge.token,
        captchaCode,
      );
      if (rejected != null) return rejected;
      captchaToken = challenge.token;
    }

    final reply = await _repository.sendCode(
      token: state.token!,
      channel: channel,
      captchaToken: captchaToken,
    );
    final kept = switch (reply) {
      RecoveryFailed(:final failure) => RiskCaptcha.keepsToken(failure),
      _ => false,
    };
    if (captchaToken != null && !kept) {
      await RecoveryIdentifyStep.refreshCaptcha(ref);
    }
    return RecoveryIdentifyStep.captchaOutcomeOf(reply) ?? resolve(reply);
  }

  /// Paso 3: valida [code] con el canal del **ultimo** envio y guarda el
  /// permiso de cambio y el usuario.
  Future<RecoveryOutcome> verifyCode(String code) async => recoveryOutcomeOf(
    await _repository.verifyCode(
      token: state.token!,
      channel: state.delivery!.channel,
      code: code,
    ),
    (ticket) => state = state.copyWith(
      resetToken: ticket.token,
      username: ticket.username,
    ),
  );

  /// Paso 4: fija la clave nueva con el permiso del paso 3.
  Future<RecoveryOutcome> changePassword(String password) async =>
      recoveryOutcomeOf(
        await _repository.changePassword(
          resetToken: state.resetToken!,
          password: password,
        ),
        (_) {},
      );
}
