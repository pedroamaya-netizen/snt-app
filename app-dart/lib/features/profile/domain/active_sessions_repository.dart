import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/profile/domain/entities/active_session.dart';

/// Sesiones activas y avisos de dispositivo nuevo de la persona
/// (`auth-service`, `docs/sessions-devices-mobile.md`).
///
/// Va con el JWT; con el token de una empresa, son los de la persona que
/// inicio sesion. **Nunca lanza.**
///
/// | Metodo | Path |
/// |---|---|
/// | [sessions] | `GET /api/auth/sessions` |
/// | [notices] | `GET /api/auth/sessions/notices` |
/// | [close] | `DELETE /api/auth/sessions/{sid}` |
/// | [recognize] | `POST /api/auth/sessions/{sid}/recognition` |
abstract interface class ActiveSessionsRepository {
  /// Las sesiones abiertas. Con un token valido nunca viene vacia.
  Future<Result<List<ActiveSession>>> sessions();

  /// Los avisos sin responder, del mas reciente al mas antiguo.
  Future<Result<List<SessionNotice>>> notices();

  /// Cierra la sesion [sid]. `NotFoundFailure` (404 `SESSION_NOT_FOUND`) si
  /// ya no estaba: hay que recargar la lista.
  Future<Result<void>> close(String sid);

  /// Responde el aviso de [sid]. Con `recognized: false` el servidor cierra
  /// esa sesion si sigue abierta y olvida el dispositivo.
  Future<Result<void>> recognize(String sid, {required bool recognized});
}
