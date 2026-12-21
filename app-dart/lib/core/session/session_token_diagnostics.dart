import 'package:seniat/core/diagnostics/debug_log.dart';

/// Registra metadatos no sensibles del token de sesion unicamente en debug.
///
/// El token es opaco: no hay nada que decodificar, y no se intenta. Solo se
/// escriben el largo y los extremos, que alcanzan para ver si cambio (un
/// `signin-switch`) sin dejar una credencial reutilizable en el log.
void debugLogSessionToken({
  required String event,
  required String accessToken,
}) {
  debugLog(
    'session.token',
    '$event · accessToken=${_maskToken(accessToken)} · '
        'length=${accessToken.length}',
  );
}

String _maskToken(String token) {
  if (token.length < 12) return '<oculto:${token.length} caracteres>';
  return '${token.substring(0, 6)}…${token.substring(token.length - 4)}';
}
