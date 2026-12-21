/// Por que se cerro una sesion que la persona no cerro.
///
/// Lo fija `SessionController` al cerrar (`SessionController.expire` y
/// `forceLogout`) y lo muestra el aviso que aparece sobre el login. Un cierre
/// voluntario no lleva motivo: no hay nada que explicar.
enum SessionEnd {
  /// Vencio la inactividad: 30 minutos sin solicitudes al backend.
  inactivity,

  /// Llego al tope de 8 horas desde el ingreso, que ninguna actividad
  /// extiende.
  timeLimit,

  /// El servidor ya no la reconoce (un 401): vencio, otro ingreso del mismo
  /// usuario la reemplazo o se cerro. La app no puede distinguir la causa.
  ended,

  /// La situacion del contribuyente en el padron ya no le permite entrar
  /// (`SituationGate`). El aviso no dice cual: la situacion es un control
  /// interno y no se le muestra al contribuyente (QA, 2026-12-07).
  accessRestricted;

  /// Titulo del aviso.
  String get title => switch (this) {
    inactivity => 'Tu sesión se cerró por inactividad',
    timeLimit => 'Tu sesión llegó a su límite de 8 horas',
    ended => 'Tu sesión terminó',
    accessRestricted => 'No puedes usar la app con esta cuenta',
  };

  /// Texto del aviso.
  String get message => switch (this) {
    inactivity ||
    timeLimit ||
    ended => 'Por seguridad, inicia sesión de nuevo.',
    accessRestricted => 'Para más información, comunícate con el SENIAT.',
  };
}
