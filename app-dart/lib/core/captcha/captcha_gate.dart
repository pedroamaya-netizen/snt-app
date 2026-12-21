import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';

part 'captcha_gate.g.dart';

/// Codigos y textos del captcha por riesgo (auth-service, 2026-11-23).
///
/// Ver `docs/2026-11-23-captcha-por-riesgo.md` en la raiz del proyecto
/// SENIAT y `docs/features/risk-based-captcha.md`.
abstract final class RiskCaptcha {
  /// `400`: hace falta el captcha y no vino. No se ejecuto nada ni se conto
  /// el intento.
  static const requiredCode = 'CAPTCHA_REQUIRED';

  /// `503`: el backend no pudo contar el intento y no deja pasar. El captcha
  /// enviado no se consumio.
  static const riskUnavailableCode = 'CAPTCHA_RISK_UNAVAILABLE';

  /// `503`: el propio servicio de captcha no respondio. El captcha enviado
  /// no se consumio.
  static const unavailableCode = 'CAPTCHA_UNAVAILABLE';

  /// Lo que lee la persona cuando el backend pide el captcha sin que se haya
  /// mostrado (decision de Ezequiel, 2026-11-24).
  static const requiredMessage =
      'Por seguridad, completa el código de verificación para continuar.';

  /// Texto del `503 CAPTCHA_RISK_UNAVAILABLE`, con el tuteo de la app.
  static const riskUnavailableMessage =
      'No pudimos verificar la seguridad de tu solicitud en este momento. '
      'Intenta de nuevo en unos minutos.';

  /// `true` si el captcha que acompaño al intento sigue sin usar y se puede
  /// volver a mandar: el backend no lo consume tras estos dos `503`. En
  /// cualquier otro desenlace ya quedo gastado y hay que pedir otro.
  static bool keepsToken(Failure failure) =>
      failure.code == riskUnavailableCode || failure.code == unavailableCode;

  /// `true` si [failure] es el `400 CAPTCHA_REQUIRED`.
  static bool isRequired(Failure failure) => failure.code == requiredCode;
}

/// Si las pantallas de los flujos con captcha por riesgo tienen que
/// mostrarlo: inicio de sesion, «Olvidé mi contraseña», «Soy nuevo», la
/// reactivacion y, desde el 2026-11-24, «Recuperar mis datos».
///
/// El captcha ya no se pide de entrada. El backend avisa con
/// `captchaRequired: true` en un error (o con `400 CAPTCHA_REQUIRED`) y desde
/// ahi hace falta en el siguiente intento. Es **uno solo para todos**
/// porque el contador por IP del backend tambien lo es: quien fallo dos veces
/// en el login va a necesitar el captcha en «Olvidé mi contraseña»
/// (decision de Ezequiel, 2026-11-24).
///
/// Dura [window] desde el ultimo aviso, en memoria. La ventana del backend son
/// 15 minutos desde el **primer** intento, asi que contarla desde el aviso
/// la cubre siempre; a lo sumo el captcha se muestra unos minutos de mas. Si
/// se apaga antes de tiempo, el backend responde `CAPTCHA_REQUIRED` sin
/// contar el intento y esto lo vuelve a encender.
///
/// No se apaga con un exito: el contador por IP no se borra con eso.
///
/// `keepAlive`: el aviso tiene que sobrevivir al cambio de pantalla, que es
/// justo cuando sirve.
@Riverpod(keepAlive: true)
class CaptchaGate extends _$CaptchaGate {
  /// Cuanto dura el aviso.
  static const window = Duration(minutes: 15);

  Timer? _expiry;

  @override
  bool build() {
    ref.onDispose(() => _expiry?.cancel());
    return false;
  }

  /// Enciende el aviso si [failure] lo pide. Se llama con **cualquier** error
  /// de los endpoints con captcha por riesgo.
  void observe(Failure failure) {
    if (failure.captchaRequired || RiskCaptcha.isRequired(failure)) require();
  }

  /// Enciende el aviso, o reinicia su cuenta si ya estaba encendido. Para
  /// quien no recibe un [Failure]: las recuperaciones traen su propia
  /// respuesta (`RecoveryReply.captchaRequired`).
  void require() {
    _expiry?.cancel();
    _expiry = Timer(window, () => state = false);
    state = true;
  }
}
