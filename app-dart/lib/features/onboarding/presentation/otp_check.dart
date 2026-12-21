/// Resultado de comprobar el codigo que escribio la persona.
sealed class OtpCheck {
  const OtpCheck();
}

/// Codigo aceptado y dato guardado. El router ya navego.
final class OtpAccepted extends OtpCheck {
  /// Crea el resultado.
  const OtpAccepted();
}

/// El codigo no sirvio.
final class OtpRejected extends OtpCheck {
  /// Crea el rechazo.
  const OtpRejected(
    this.message, {
    this.needsNewCode = false,
    this.retype = false,
    this.attemptsLeft,
  });

  /// Por que.
  final String message;

  /// `true` si el intento consumio el codigo y hay que pedir otro.
  final bool needsNewCode;

  /// `true` si el codigo esta mal y el mismo envio admite otro intento: las
  /// casillas se vacian y recuperan el foco.
  final bool retype;

  /// Intentos que quedan, o `null` si no se sabe.
  final int? attemptsLeft;
}

/// El codigo estaba bien, pero guardar el dato fallo. Reintentar solo vuelve
/// a guardar.
final class OtpSaveFailed extends OtpCheck {
  /// Crea el resultado.
  const OtpSaveFailed(this.message);

  /// Por que fallo el guardado.
  final String message;
}

/// Resultado de pedir otro codigo.
sealed class OtpResend {
  const OtpResend();
}

/// Se envio un codigo nuevo.
final class OtpResent extends OtpResend {
  /// Crea el resultado.
  const OtpResent({this.destination, this.expiresAt, this.attemptsLeft});

  /// Destino enmascarado del codigo nuevo, si cambio.
  final String? destination;

  /// Vencimiento del codigo nuevo.
  final DateTime? expiresAt;

  /// Intentos que admite el codigo nuevo, o `null` si no se sabe.
  final int? attemptsLeft;
}

/// No se pudo enviar.
final class OtpResendFailed extends OtpResend {
  /// Crea el resultado.
  const OtpResendFailed(this.message, {this.exhausted = false});

  /// Por que.
  final String message;

  /// `true` si el servidor ya no manda mas codigos por este canal desde aca
  /// (`OTP_TOO_MANY_SENDS` o el tope de la hora, 2026-11-30): la pantalla
  /// apaga «Reenviar» en vez de dejar que se vuelva a tocar en vano.
  final bool exhausted;
}

/// No se mando nada y no hay nada que mostrar: la persona cerro el paso
/// previo al reenvio (el captcha de «Olvidé mi contraseña»). La pantalla
/// queda como estaba.
final class OtpResendCancelled extends OtpResend {
  /// Crea el resultado.
  const OtpResendCancelled();
}
