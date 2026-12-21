import 'package:seniat/core/captcha/simulated_captcha_risk.dart';
import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/password_reset_ticket.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/password_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// "Olvidé mi contraseña" de demo, para `USE_FAKE_AUTH`.
///
/// Recorre los cuatro pasos sin red, con los textos reales del backend en los
/// rechazos. Los datos estan documentados en `docs/features/recovery.md`.
///
/// Como el backend desde el 2026-12-04, un usuario que no esta en la lista
/// abre una sesion senuelo: destinos inventados y estables, envios que
/// responden bien sin mandar nada y un codigo que nunca se acepta.
class FakePasswordRecoveryRepository implements PasswordRecoveryRepository {
  /// Crea el repositorio. Los tests pasan [delay] en cero.
  FakePasswordRecoveryRepository({
    this.delay = const Duration(milliseconds: 400),
  });

  /// Usuario que recorre el flujo completo, con correo y celular. Es el de
  /// Mariana en el prototipo del 12/11, el mismo del login de demo.
  static const demoUser = 'msalas1985';

  /// Usuario cuyo permiso de cambio "vence" al guardar la clave.
  static const expiredUser = 'permisovencido';

  /// Usuario con correo y sin celular: el SMS no se puede elegir.
  static const emailOnlyUser = 'solocorreo';

  /// Usuario con celular y sin correo.
  static const phoneOnlyUser = 'solotelefono';

  /// Usuario de la empresa de demo del acceso empresarial, con correo y
  /// celular.
  static const companyUser = 'horizonte01';

  /// Codigo de uso unico valido.
  static const demoCode = '123456';

  /// Correo enmascarado, como lo manda el servidor.
  static const demoEmail = 'val********@correo.com';

  /// Celular enmascarado, como lo manda el servidor.
  static const demoPhone = '0414*****67';

  /// Correo de una sesion senuelo: tiene la forma de uno real.
  static const decoyEmail = 'usu********@correo.com';

  /// Celular de una sesion senuelo.
  static const decoyPhone = '0412*****08';

  /// Intentos de validar un codigo por sesion: el tercer error es el `429`.
  static const attemptsPerSession = 3;

  /// Clave que se rechaza como "igual a la actual". Cumple las reglas
  /// fuertes, para que el rechazo sea el del padron y no el de la pantalla.
  static const demoRepeatedPassword = 'Abc_1234';

  /// Envios por sesion: uno y tres reenvios.
  static const _sendsPerSession = 4;

  static const _tokenPrefix = 'fake-password-recovery-';

  static const _resetPrefix = 'fake-reset-';

  static const _decoyPrefix = 'fake-password-decoy-';

  static const Set<String> _known = {
    demoUser,
    expiredUser,
    emailOnlyUser,
    phoneOnlyUser,
    companyUser,
  };

  /// Espera de cada llamada, para que la demo muestre los estados de carga.
  final Duration delay;

  final _sends = <String, int>{};

  final _wrongCodes = <String, int>{};

  /// Captcha por riesgo simulado: pide el captcha desde el segundo usuario
  /// que no se encuentra.
  final _risk = SimulatedCaptchaRisk();

  @override
  Future<RecoveryReply<PasswordRecoveryStart>> identify({
    required String username,
    String? captchaToken,
  }) async {
    await Future<void>.delayed(delay);
    if (_risk.demandsCaptcha(captchaToken)) {
      return const RecoveryRejected(
        RecoveryRejection.captchaRequired,
        'Por seguridad, debe completar el captcha para continuar.',
        captchaRequired: true,
      );
    }
    final user = _normalized(username);

    if (!_known.contains(user)) {
      // Sigue contando para el captcha por riesgo, que el `200` no puede
      // avisar: el proximo intento sin captcha se rechaza.
      _risk.fail();
      final token = '$_decoyPrefix$user';
      _sends.remove(token);
      _wrongCodes.remove(token);
      return RecoveryOk(
        PasswordRecoveryStart(
          token: token,
          maskedEmail: decoyEmail,
          maskedPhone: decoyPhone,
        ),
      );
    }
    // Cada identificacion abre una sesion nueva: sus envios y sus intentos
    // empiezan de cero, como en el servidor. Sin esto, "Comenzar de nuevo"
    // despues de agotar los reenvios terminaria siempre en "demasiados
    // códigos".
    final token = '$_tokenPrefix$user';
    _sends.remove(token);
    _wrongCodes.remove(token);
    return RecoveryOk(
      PasswordRecoveryStart(
        token: token,
        maskedEmail: user == phoneOnlyUser ? null : demoEmail,
        maskedPhone: user == emailOnlyUser ? null : demoPhone,
      ),
    );
  }

  @override
  Future<RecoveryReply<CodeDelivery>> sendCode({
    required String token,
    required RecoveryChannel channel,
    String? captchaToken,
  }) async {
    await Future<void>.delayed(delay);
    // Como el backend desde el 2026-11-30: el reenvio exige captcha.
    if ((_sends[token] ?? 0) > 0 && captchaToken == null) {
      return const RecoveryRejected(
        RecoveryRejection.captchaRequired,
        'Por seguridad, debe completar el captcha para continuar.',
        captchaRequired: true,
      );
    }
    if (channel == RecoveryChannel.sms && _userOf(token) == emailOnlyUser) {
      return const RecoveryRejected(
        RecoveryRejection.noContact,
        'No hay un medio de contacto registrado para enviarle el código. '
        'Dirígete al canal asistido.',
      );
    }
    final sent = _sends[token] ?? 0;
    if (sent >= _sendsPerSession) {
      return const RecoveryRejected(
        RecoveryRejection.tooManyCodes,
        'Ya solicitó el máximo de códigos para esta recuperación. Comience '
        'de nuevo.',
      );
    }
    _sends[token] = sent + 1;
    final now = DateTime.now();
    return RecoveryOk(
      CodeDelivery(
        channel: channel,
        destination: token.startsWith(_decoyPrefix)
            ? (channel == RecoveryChannel.email ? decoyEmail : decoyPhone)
            : (channel == RecoveryChannel.email ? demoEmail : demoPhone),
        expiresAt: now.add(const Duration(minutes: 5)),
        resendsLeft: _sendsPerSession - sent - 1,
        resendAvailableAt: now.add(const Duration(seconds: 60)),
      ),
    );
  }

  @override
  Future<RecoveryReply<PasswordResetTicket>> verifyCode({
    required String token,
    required RecoveryChannel channel,
    required String code,
  }) async {
    await Future<void>.delayed(delay);
    // Una sesion senuelo nunca acepta un codigo: ni el de la demo.
    if (code != demoCode || token.startsWith(_decoyPrefix)) {
      final wrong = (_wrongCodes[token] ?? 0) + 1;
      _wrongCodes[token] = wrong;
      final left = attemptsPerSession - wrong;
      if (left <= 0) {
        return const RecoveryRejected(
          RecoveryRejection.tooManyAttempts,
          'Superó el máximo de intentos para validar el código. Comience de '
          'nuevo.',
        );
      }
      return RecoveryRejected(
        RecoveryRejection.wrongCode,
        left == 1
            ? 'El código es incorrecto. Le queda 1 intento.'
            : 'El código es incorrecto. Le quedan $left intentos.',
        remainingAttempts: left,
      );
    }
    return RecoveryOk(
      PasswordResetTicket(
        token: '$_resetPrefix${_userOf(token)}',
        username: _userOf(token),
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      ),
    );
  }

  /// Exito, salvo con [demoRepeatedPassword], que contesta como el padron
  /// ante una clave repetida, y con [expiredUser], cuyo permiso vencio.
  @override
  Future<RecoveryReply<void>> changePassword({
    required String resetToken,
    required String password,
  }) async {
    await Future<void>.delayed(delay);
    if (resetToken == '$_resetPrefix$expiredUser') {
      return const RecoveryRejected(
        RecoveryRejection.sessionExpired,
        'El permiso para cambiar la contraseña no es válido o ya venció. '
        'Comience de nuevo.',
      );
    }
    if (password == demoRepeatedPassword) {
      return const RecoveryRejected(
        RecoveryRejection.sameAsCurrent,
        'La clave nueva no puede ser igual a la actual.',
      );
    }
    // Guardar la clave borra el contador, como en el backend.
    _risk.succeed();
    return const RecoveryOk(null);
  }

  /// Compara sin espacios ni mayusculas, como el login de demo: el teclado
  /// capitaliza la primera letra sin que nadie lo pida.
  static String _normalized(String username) => username.trim().toLowerCase();

  static String _userOf(String token) => token.startsWith(_tokenPrefix)
      ? token.substring(_tokenPrefix.length)
      : '';
}
