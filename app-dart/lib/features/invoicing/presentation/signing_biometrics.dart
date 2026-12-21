import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';

/// Pide la biometria del sistema antes de firmar un documento.
///
/// Devuelve `null` si se confirmo, o el texto del problema para mostrar. En
/// una build con el codigo de demostracion y los ayudantes de demo
/// encendidos, un emulador sin huella registrada la salta: no hay otra forma
/// de recorrer el flujo en el.
Future<String?> confirmSigningBiometrics(
  Ref ref, {
  required String reason,
}) async {
  final biometrics = ref.read(biometricServiceProvider);
  final availability = await biometrics.availability();
  if (availability == BiometricAvailability.available) {
    final check = await biometrics.authenticate(reason: reason);
    if (check.confirmed) return null;
    // Cancelar no se explica; un bloqueo por intentos, si (QA, 2026-12-07).
    return check.message ??
        'No pudimos confirmar tu biometría. Inténtalo de nuevo.';
  }
  if (AppConfig.demoCodeIncluded && ref.read(demoHelpersEnabledProvider)) {
    return null;
  }
  return 'Registra tu huella o tu rostro en los ajustes del teléfono: '
      'el documento se firma con tu biometría.';
}
