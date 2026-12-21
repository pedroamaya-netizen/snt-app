import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';

/// Vuelve a pedir la identidad de la sesion, si es lo que fallo.
///
/// Una pantalla de demostracion a nombre de la sesion falla mientras la
/// identidad no se confirme, y recargar solo esa pantalla da el mismo error:
/// su "Reintentar" tiene que reintentar tambien esto.
void retryFailedIdentity(WidgetRef ref) {
  if (ref.read(sessionTaxpayerStatusProvider) == SessionTaxpayerStatus.failed) {
    ref.read(sessionTaxpayerRetryProvider)();
  }
}
