import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';
import 'package:seniat/features/recovery/domain/entities/password_recovery_start.dart';
import 'package:seniat/features/recovery/domain/entities/password_reset_ticket.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Los cuatro pasos de `/api/user/password-recovery/*`, "Olvidé mi
/// contraseña".
///
/// Es otro flujo que `RecoveryRepository`: no hay preguntas (la prueba de
/// identidad es el codigo), el contribuyente tiene un solo usuario y el ultimo
/// paso pide un permiso propio. **Cada paso exige un estado
/// exacto de la sesion**: no se puede repetir uno ya cumplido. Ver
/// `docs/features/recovery.md`.
abstract interface class PasswordRecoveryRepository {
  /// Paso 1: identifica la cuenta por su [username], abre la sesion y
  /// devuelve los destinos enmascarados. Consume [captchaToken], que va solo
  /// si el backend lo pidio (captcha por riesgo): cualquier fallo puede
  /// traer `RecoveryReply.captchaRequired`.
  Future<RecoveryReply<PasswordRecoveryStart>> identify({
    required String username,
    String? captchaToken,
  });

  /// Paso 2: manda un codigo por [channel]. Llamarlo otra vez es el reenvio,
  /// que puede cambiar de canal; solo vale el ultimo codigo.
  ///
  /// Desde el 2026-11-30 el reenvio consume un [captchaToken] ya verificado:
  /// sin el responde `CAPTCHA_REQUIRED`. El primer envio correcto de la
  /// sesion no lo lleva (el paso 1 ya lo cobro), y un envio que fallo no
  /// cuenta: el siguiente sigue siendo el primero.
  Future<RecoveryReply<CodeDelivery>> sendCode({
    required String token,
    required RecoveryChannel channel,
    String? captchaToken,
  });

  /// Paso 3: valida el ultimo codigo con su [channel]. Si acierta, cierra la
  /// sesion y emite el permiso de cambio.
  Future<RecoveryReply<PasswordResetTicket>> verifyCode({
    required String token,
    required RecoveryChannel channel,
    required String code,
  });

  /// Paso 4: fija la clave nueva con el permiso del paso 3.
  Future<RecoveryReply<void>> changePassword({
    required String resetToken,
    required String password,
  });
}
