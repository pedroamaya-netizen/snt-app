/// La situacion del contribuyente en el padron ya no le permite operar, como
/// «restricción de portal» (30/31). Backend, APLICACION-85 (develop
/// a5449b25, 2026-12-16).
///
/// Llega de dos formas, y `mapDioException` las deja en un mismo [code]:
/// - api-gateway corta la sesion abierta con un 401 `problem+json` cuyo
///   `type` es [problemType], sin `code`. Solo la peticion que la corta lo
///   trae: las que salieron a la vez reciben `authentication-required`.
/// - auth-service responde `code: TAXPAYER_SITUATION_BLOCKED`: 401 con
///   sesion (`me`, `signin-switch`, `signin-back`) y 403 al ingresar
///   (`signin`, `biometric/signin`, cierre de onboarding pendiente y cambio
///   de clave de la recuperacion). Al ingresar solo lo recibe quien escribio
///   bien la clave: no revela si una cuenta existe.
///
/// Una cuenta que solo esta en el padron (nunca entro por la base nueva)
/// sigue recibiendo `USER_INCORRECT_PASSWORD`: el procedimiento del padron
/// filtra la situacion antes de comparar la clave.
abstract final class SituationBlocked {
  /// `code` del error que la app usa para decidir.
  static const code = 'TAXPAYER_SITUATION_BLOCKED';

  /// `type` del `problem+json` de api-gateway.
  static const problemType =
      'https://seniat.gob.ve/problems/taxpayer-situation-blocked';

  /// Texto para la persona, en lugar del del servidor (que va de usted). Es
  /// el mismo del aviso de cierre `SessionEnd.accessRestricted`, titulo y
  /// texto juntos. No dice la situacion: es un control interno (QA,
  /// 2026-12-07).
  static const message =
      'No puedes usar la app con esta cuenta. '
      'Para más información, comunícate con el SENIAT.';
}
