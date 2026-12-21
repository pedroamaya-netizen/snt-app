/// Credenciales de la sesion activa.
///
/// Vive en `core` y no en la feature de auth porque la capa de red depende de
/// el para firmar cada request: si estuviera en `features/auth`, `core/network`
/// tendria que importar una feature.
///
/// No es un DTO: no refleja el JSON del backend, sino lo que la app necesita
/// persistir. El mapeo desde la respuesta de `/api/auth/signin` ocurre en la
/// capa `data` de auth.
class AuthTokens {
  /// Crea las credenciales de sesion.
  const AuthTokens({required this.accessToken});

  /// Token que se manda en el header `Authorization`.
  ///
  /// Es una cadena opaca sin contenido que solo api-gateway sabe resolver: no
  /// se decodifica. La sesion vence tras 30 minutos sin solicitudes y a las 8
  /// horas del `signin`, y no se renueva. Solo `signin-switch` y `signin-back`
  /// lo cambian por otro.
  final String accessToken;

  // Los tokens no se imprimen nunca: un toString descuidado los filtra a los
  // logs, que es lo que evitamos redactando el header Authorization.
  @override
  String toString() => 'AuthTokens(<oculto>)';
}
