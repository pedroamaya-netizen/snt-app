/// Si el usuario que eligio una persona nueva sirve.
///
/// Es solo un aviso: el cierre vuelve a decidir, porque el nombre puede
/// ocuparse entre una llamada y otra.
sealed class UsernameCheck {
  const UsernameCheck();
}

/// Libre al momento de responder.
final class UsernameFree extends UsernameCheck {
  /// Crea el resultado.
  const UsernameFree();
}

/// No sirve, con el motivo y los usuarios libres que propone el servidor.
final class UsernameRejected extends UsernameCheck {
  /// Crea el resultado.
  const UsernameRejected(this.reason, {this.suggestions = const []});

  /// Por que no sirve.
  final UsernameRejection reason;

  /// Hasta tres usuarios libres. Puede venir vacia.
  final List<String> suggestions;
}

/// Por que un usuario no sirve.
enum UsernameRejection {
  /// Ya lo usa otra cuenta.
  taken,

  /// Lleva los digitos de la cedula.
  containsDocument,

  /// No cumple las reglas del usuario.
  invalid,
}
