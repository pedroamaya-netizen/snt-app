import 'package:flutter/foundation.dart';

/// Escribe una traza de diagnostico unicamente durante ejecuciones debug.
///
/// Los mensajes deben construirse sin credenciales ni datos personales. Este
/// helper evita que una traza temporal termine activa en una build release.
void debugLog(
  String scope,
  String message, {
  StackTrace? stackTrace,
}) {
  if (!kDebugMode) return;

  debugPrint('[$scope] $message');
  if (stackTrace != null) debugPrint(stackTrace.toString());
}
