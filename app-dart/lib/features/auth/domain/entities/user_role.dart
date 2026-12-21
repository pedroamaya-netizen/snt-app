/// Rol con el que el backend clasifica a quien inicia sesion.
///
/// Son los cuatro valores del enum `Role` del servicio de autenticacion, que
/// viajan en el claim `roles` del JWT y los devuelve `GET /api/auth/me`.
enum UserRole {
  /// Personal del SENIAT.
  funcionario,

  /// Personal de un organismo externo.
  funcionarioExterno,

  /// Contribuyente. Es el rol que usa esta app.
  contribuyente,

  /// Usuario autorizado a operar por internet.
  autorizadoInternet,

  /// Rol que el backend devolvio y esta app no conoce.
  ///
  /// Existe para que agregar un rol del lado del servidor no haga reventar el
  /// parseo de la sesion: un rol desconocido no habilita nada, pero tampoco
  /// impide entrar.
  unknown;

  /// Traduce el valor crudo del backend.
  ///
  /// Devuelve [unknown] ante cualquier cosa que no reconozca.
  static UserRole fromName(String value) => switch (value.toUpperCase()) {
    'FUNCIONARIO' => funcionario,
    'FUNCIONARIO_EXTERNO' => funcionarioExterno,
    'CONTRIBUYENTE' => contribuyente,
    'AUTORIZADO_INTERNET' => autorizadoInternet,
    _ => unknown,
  };
}
