/// Lectura del 409 «todavia no decide» de la verificacion de identidad de
/// auth-service (`process/identity` y `process/new-person/identity`).
///
/// Lo leen el alta (`features/onboarding`) y la reactivacion
/// (`features/recovery`), y vive en `core` para que ninguna feature importe a
/// la otra (regla 6 de CLAUDE.md). Trabaja sobre el cuerpo crudo de la
/// respuesta: cada feature sigue siendo la unica que mira su `DioException`.
library;

/// `code` del 409 de identidad sin decidir (desde el 2026-11-15, `b04216b9`).
const identityInProgressCode = 'ONBOARDING_IDENTITY_IN_PROGRESS';

/// `true` si [body] trae el `code` de identidad sin decidir.
bool hasIdentityInProgressCode(Object? body) =>
    body is Map && body['code'] == identityInProgressCode;

/// El `result` del 409 cuando el proveedor cerro la verificacion pidiendo
/// otra captura: `POOR_QUALITY` o `NOT_VERIFIABLE` (desde el 2026-11-15,
/// `f78dec01`). Cualquier otro valor, o ninguno, es `null`: la guia pide
/// tratar uno desconocido como «en curso».
String? identityRetakeResult(Object? body) {
  if (body is! Map) return null;
  return switch (body['result']) {
    final String result
        when result == 'POOR_QUALITY' || result == 'NOT_VERIFIABLE' =>
      result,
    _ => null,
  };
}
