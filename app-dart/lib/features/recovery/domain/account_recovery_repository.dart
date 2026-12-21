import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// "Recuperar mis datos": lo que necesita el flujo despues del rostro.
///
/// Hoy solo el nombre y el RIF son reales. El resto no tiene servicio para una
/// cuenta sin sesion y va simulado detras de esta interfaz. Lo que hay que
/// pedir a backend esta en `docs/redesign-v3-backend-gaps.md`.
abstract interface class AccountRecoveryRepository {
  /// Abre la recuperacion de [serial] (`V-12345678`) y consume [captchaToken]
  /// (sin el en la reactivacion, mientras el backend no lo pida).
  ///
  /// Va **antes** de la prueba de vida: es lo que acota cuantas cedulas se
  /// pueden tantear, porque crear una verificacion en el SAIME tiene costo.
  Future<RecoveryReply<void>> start({
    required String serial,
    String? captchaToken,
  });

  /// La persona de [serial] (`V-12345678`), o `null` si no tiene cuenta.
  ///
  /// [verifiedBySaime] es `false` solo con el atajo del simulador, que aprueba
  /// sin una verificacion real.
  Future<RecoveryReply<RecoveredPerson?>> personFor(
    String serial, {
    required bool verifiedBySaime,
  });

  /// Manda un codigo por [channel] a [destination].
  Future<RecoveryReply<void>> sendCode({
    required RecoveryChannel channel,
    required String destination,
  });

  /// Valida el ultimo codigo de [channel].
  Future<RecoveryReply<void>> verifyCode({
    required RecoveryChannel channel,
    required String code,
  });

  /// Guarda la clave nueva.
  Future<RecoveryReply<void>> savePassword(String password);

  /// Guarda el domicilio fiscal.
  Future<RecoveryReply<void>> saveAddress(FiscalAddress address);
}
