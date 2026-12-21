import 'package:flutter/widgets.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/pending_biometric_password.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/widgets/biometric_password_sheet.dart';

/// Activa la biometria al final de un flujo de alta (D1 del diseno).
///
/// Usa la clave que la persona acaba de escribir en el flujo, retenida en
/// [held], y la descarta al usarla. Si no hay —la reactivacion del
/// onboarding pendiente cierra con el JWT, sin clave—, la pide en la hoja de
/// Perfil.
///
/// Antes de tocar la clave consulta [checkEnvironment]: si frena, no se crea
/// la llave y [held] conserva la clave; la hoja del chequeo ya explico el
/// motivo.
Future<BiometricEnrollOutcome> enrollBiometrics(
  BuildContext context, {
  required BiometricSignin signin,
  required PendingBiometricPassword held,
  required String username,
  required Future<bool> Function() checkEnvironment,
}) async {
  if (username.isEmpty) {
    held.clear();
    return const BiometricEnrollRejected(
      UnknownFailure(message: 'No pudimos identificar tu cuenta.'),
    );
  }
  if (!await checkEnvironment()) return const BiometricEnrollCancelled();
  if (held.take() case final password?) {
    return signin.enroll(username: username, password: password);
  }
  if (!context.mounted) return const BiometricEnrollCancelled();
  return showBiometricPasswordSheet(
    context,
    enroll: (password) => signin.enroll(username: username, password: password),
  );
}
