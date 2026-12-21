import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_document.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/domain/recovery_rules.dart';
import 'package:seniat/features/recovery/presentation/recovery_outcome.dart';

/// El primer paso de las dos recuperaciones: documento (o usuario), empresa y
/// captcha.
///
/// Los dos flujos lo hacen igual y cambia solo el endpoint, asi que vive aca
/// y no copiado en cada notifier.
abstract final class RecoveryIdentifyStep {
  /// Aviso a quien escribe un RIF de empresa: el padron no tiene preguntas
  /// para ellas y el backend las rechazaria con un mensaje generico.
  static const companyMessage =
      'Las empresas recuperan su acceso por el canal asistido del SENIAT.';

  /// El codigo del captcha no coincide con la imagen.
  static const wrongCaptchaMessage =
      'El código de verificación no coincide. Intenta de nuevo.';

  /// El captcha vencio o ya se habia usado. Para cuando se muestra, la
  /// pantalla ya tiene uno nuevo. Reemplaza al texto crudo del servidor
  /// (`token expirado, <uuid>`), como hace el login.
  static const captchaExpiredMessage =
      'El código de verificación ya no es válido. '
      'Usa el nuevo e intenta otra vez.';

  /// Se intento buscar sin un desafio de captcha cargado.
  static const missingCaptchaMessage =
      'No pudimos cargar el código de verificación. Refréscalo e intenta '
      'de nuevo.';

  /// El documento no tiene la forma de una cedula o un RIF.
  static const invalidDocumentMessage =
      'Revisa el documento: por ejemplo V-12345678 o V-123456789.';

  /// Comprueba el documento, frena a las empresas salvo con [allowCompany]
  /// y verifica el captcha.
  /// Despues llama a [call] con el documento como viaja (con letra y sin
  /// separadores) y el token del captcha, y refresca el captcha, que el
  /// servidor consume salga bien o mal.
  ///
  /// Lo que corta antes de llamar, y un rechazo de captcha del servidor,
  /// quedan en la pantalla. Lo demas lo decide [resolve].
  static Future<RecoveryOutcome> run<T>(
    Ref ref, {
    required RecoveryDocumentType type,
    required String number,
    required String captchaCode,
    required Future<RecoveryReply<T>> Function(
      RecoveryDocument document,
      String captchaToken,
    )
    call,
    required RecoveryOutcome Function(RecoveryReply<T> reply) resolve,
    bool allowCompany = false,
  }) async {
    final document = RecoveryDocument(type: type, number: number);
    if (!isValidDocument(document)) {
      return const RecoveryStay(invalidDocumentMessage);
    }
    if (!allowCompany && isCompanyDocument(document)) {
      return const RecoveryStay(
        companyMessage,
        reason: RecoveryRejection.companyAccount,
      );
    }

    final challenge = ref.read(captchaProvider).value;
    if (challenge == null) return const RecoveryStay(missingCaptchaMessage);

    final rejected = await checkCaptcha(ref, challenge.token, captchaCode);
    if (rejected != null) return rejected;

    final reply = await call(
      RecoveryDocument(type: type, number: wireDocumentNumber(document)),
      challenge.token,
    );
    await refreshCaptcha(ref);

    if (reply case RecoveryRejected(reason: RecoveryRejection.captcha)) {
      return const RecoveryStay(
        captchaExpiredMessage,
        reason: RecoveryRejection.captcha,
      );
    }
    return resolve(reply);
  }

  /// Falta el usuario: el boton no deja buscar sin el, esto cubre el teclado.
  static const missingUsernameMessage = 'Escribe tu usuario del SENIAT.';

  /// El primer paso de «Olvidé mi contraseña», que identifica con el usuario
  /// (diseno del 12/11) y no con un documento.
  ///
  /// **El captcha va solo si [CaptchaGate] esta encendido** (captcha por
  /// riesgo, 2026-11-23): entonces lo verifica, llama a [call] con su token y
  /// lo refresca, que el servidor consume salga bien o mal. Sin el aviso,
  /// [captchaCode] se ignora y [call] recibe `null`. Lo demas lo decide
  /// [resolve].
  static Future<RecoveryOutcome> runForUser<T>(
    Ref ref, {
    required String username,
    required String captchaCode,
    required Future<RecoveryReply<T>> Function(String? captchaToken) call,
    required RecoveryOutcome Function(RecoveryReply<T> reply) resolve,
  }) async {
    if (username.isEmpty) return const RecoveryStay(missingUsernameMessage);

    final String? token;
    if (ref.read(captchaGateProvider)) {
      final challenge = ref.read(captchaProvider).value;
      if (challenge == null) return const RecoveryStay(missingCaptchaMessage);

      final rejected = await checkCaptcha(ref, challenge.token, captchaCode);
      if (rejected != null) return rejected;
      token = challenge.token;
    } else {
      token = null;
    }

    final reply = await call(token);
    await afterRiskAttempt(ref, reply, sentCaptcha: token != null);

    return captchaOutcomeOf(reply) ?? resolve(reply);
  }

  /// Lo que sigue a un intento de un endpoint con captcha por riesgo
  /// (`password-recovery/identify`, `onboarding/process`): enciende
  /// [CaptchaGate] si la respuesta lo pide, y renueva el desafio si
  /// [sentCaptcha] y el servidor lo gasto —todo desenlace menos los `503` de
  /// [RiskCaptcha.keepsToken]—.
  static Future<void> afterRiskAttempt(
    Ref ref,
    RecoveryReply<Object?> reply, {
    required bool sentCaptcha,
  }) async {
    final askedForCaptcha = switch (reply) {
      RecoveryRejected(reason: RecoveryRejection.captchaRequired) => true,
      _ => reply.captchaRequired,
    };
    if (askedForCaptcha) ref.read(captchaGateProvider.notifier).require();

    final kept = switch (reply) {
      RecoveryFailed(:final failure) => RiskCaptcha.keepsToken(failure),
      _ => false,
    };
    if (sentCaptcha && !kept) await refreshCaptcha(ref);
  }

  /// La pantalla para un rechazo del captcha, o `null` si [reply] no lo es:
  /// el vencido o ya usado, y el `CAPTCHA_REQUIRED` con el texto de la app.
  static RecoveryStay? captchaOutcomeOf(RecoveryReply<Object?> reply) =>
      switch (reply) {
        RecoveryRejected(reason: RecoveryRejection.captcha) =>
          const RecoveryStay(
            captchaExpiredMessage,
            reason: RecoveryRejection.captcha,
          ),
        RecoveryRejected(reason: RecoveryRejection.captchaRequired) =>
          const RecoveryStay(
            RiskCaptcha.requiredMessage,
            reason: RecoveryRejection.captchaRequired,
          ),
        _ => null,
      };

  /// Verifica [code] contra el desafio [token]. Devuelve `null` si coincide o
  /// el resultado para la pantalla. Tambien lo usa "Recuperar mis datos".
  static Future<RecoveryStay?> checkCaptcha(
    Ref ref,
    String token,
    String code,
  ) async {
    switch (await ref
        .read(captchaRepositoryProvider)
        .verifyCaptcha(token: token, code: code)) {
      case Success(value: false):
        // El token sigue vivo: cambiarle la imagen a quien solo se equivoco
        // al transcribirla seria hostil.
        return const RecoveryStay(
          wrongCaptchaMessage,
          reason: RecoveryRejection.captcha,
        );
      case Error():
        await refreshCaptcha(ref);
        return const RecoveryStay(
          captchaExpiredMessage,
          reason: RecoveryRejection.captcha,
        );
      case Success():
        return null;
    }
  }

  /// Pide un desafio nuevo: el anterior ya se uso.
  static Future<void> refreshCaptcha(Ref ref) =>
      ref.read(captchaProvider.notifier).refresh();
}
