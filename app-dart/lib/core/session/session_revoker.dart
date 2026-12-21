/// Cierra en el servidor la sesion de [accessToken] (`POST /api/auth/logout`).
///
/// Es un typedef y no una clase para cortar el ciclo de imports:
/// `core/session` no puede importar `features/auth`, que es donde vive el
/// endpoint. La
/// implementacion real la inyecta `bootstrap.dart`; en los tests se pasa un
/// closure.
///
/// Devuelve `true` si la sesion **quedo cerrada**: el servidor respondio 204,
/// o rechazo el token con 401 porque esa sesion ya no existia. Devuelve
/// `false` si no se sabe —sin red, 5xx, timeout—: la sesion puede seguir
/// abierta en el servidor hasta que venza.
///
/// **Por que hace falta.** Borrar el token del telefono no cierra la sesion:
/// sigue viva en el servidor hasta que venza, le sirve a quien tenga el token,
/// y el backend admite una sola por usuario y canal. Mientras siga abierta,
/// el siguiente ingreso del mismo usuario ve el aviso de sesion abierta
/// (`GET /api/auth/session/active`) y su `signin` la revoca; entre el
/// 2026-11-15 y el 2026-11-16 ese `signin` respondia 409.
///
/// **Contrato de la implementacion:** sale por un cliente **sin**
/// `AuthInterceptor`. Un 401 del logout no puede disparar un refresh ni un
/// `forceLogout`, que volveria a llamar a este mismo revocador.
typedef SessionRevoker = Future<bool> Function(String accessToken);
