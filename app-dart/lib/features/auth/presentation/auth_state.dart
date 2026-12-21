import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';

part 'auth_state.freezed.dart';

/// Estado de autenticacion desde el punto de vista de la UI.
///
/// Los cuatro estados que necesita la app se reparten entre esta union y el
/// `AsyncValue` que envuelve al notifier, en vez de duplicarlos:
///
/// | Estado          | Como se representa                      |
/// |-----------------|-----------------------------------------|
/// | authenticating  | `AsyncLoading`                          |
/// | unauthenticated | `AsyncData(AuthUnauthenticated())`      |
/// | authenticated   | `AsyncData(AuthAuthenticated(user))`    |
/// | error           | `AsyncError` (con el `Failure` adentro) |
///
/// Meter `authenticating` y `error` dentro de esta union tambien seria posible,
/// pero obligaria a mantener a mano lo que `AsyncValue` ya hace bien.
@freezed
sealed class AuthState with _$AuthState {
  /// No hay sesion.
  const factory AuthState.unauthenticated() = AuthUnauthenticated;

  /// Hay sesion, con el [user] correspondiente.
  const factory AuthState.authenticated(User user) = AuthAuthenticated;
}
