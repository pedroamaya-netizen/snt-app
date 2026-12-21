import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/profile/domain/entities/active_session.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

part 'active_sessions_notifier.g.dart';

/// Sin reintento automatico: pega a la red (CLAUDE.md, seccion 7).
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Como termino responder un aviso de dispositivo nuevo.
sealed class NoticeAnswer {
  const NoticeAnswer();
}

/// Respondido. [closedThisPhone]: dijo «No soy yo» al inicio de sesion de
/// este mismo telefono y el servidor cerro la sesion actual.
final class NoticeAnswered extends NoticeAnswer {
  /// Crea el desenlace.
  const NoticeAnswered({this.closedThisPhone = false});

  /// `true` si la sesion de este telefono quedo cerrada.
  final bool closedThisPhone;
}

/// No se pudo responder: [message] dice por que.
final class NoticeFailed extends NoticeAnswer {
  /// Crea el desenlace.
  const NoticeFailed(this.message);

  /// Texto para la persona.
  final String message;
}

/// «Dispositivos y sesiones»: las sesiones abiertas y los avisos sin
/// responder, que se piden juntos.
///
/// Sin `keepAlive`: se pide al abrir la pantalla, y lo que muestra cambia
/// desde otros equipos. Responder o cerrar recarga las dos listas, como pide
/// el contrato.
@Riverpod(retry: _noAutoRetry)
class ActiveSessions extends _$ActiveSessions {
  /// Lo que se ve cuando la sesion ya no estaba (404 `SESSION_NOT_FOUND`).
  static const alreadyClosedMessage = 'Esa sesión ya no estaba abierta.';

  @override
  Future<ActiveSessionsOverview> build() => _load();

  Future<ActiveSessionsOverview> _load() async {
    final repository = ref.read(activeSessionsRepositoryProvider);
    final (sessions, notices) = await (
      repository.sessions(),
      repository.notices(),
    ).wait;
    return switch ((sessions, notices)) {
      (Success(value: final open), Success(value: final pending)) =>
        ActiveSessionsOverview(sessions: open, notices: pending),
      (Error(:final failure), _) ||
      (_, Error(:final failure)) => throw FailureException(failure),
    };
  }

  /// Vuelve a pedir las dos listas. Si falla, el error queda en el estado
  /// junto con lo que ya se veia.
  Future<void> reload() async => state = await AsyncValue.guard(_load);

  /// Cierra la sesion [sid]. Devuelve `null` si salio bien, o el texto para
  /// la persona. Una sesion que ya no estaba tambien recarga la lista.
  Future<String?> close(String sid) async {
    final result = await ref.read(activeSessionsRepositoryProvider).close(sid);
    switch (result) {
      case Success():
        await reload();
        return null;
      case Error(failure: NotFoundFailure()):
        await reload();
        return alreadyClosedMessage;
      case Error(:final failure):
        return failure.message;
    }
  }

  /// Responde el aviso [notice]. Con [recognized] en `false` el servidor
  /// cierra esa sesion: si es la de este telefono, no se recarga nada, porque
  /// la app tiene que volver al inicio de sesion.
  Future<NoticeAnswer> answer(
    SessionNotice notice, {
    required bool recognized,
  }) async {
    final thisPhone = state.value?.isThisPhone(notice) ?? false;
    final result = await ref
        .read(activeSessionsRepositoryProvider)
        .recognize(notice.sid, recognized: recognized);
    switch (result) {
      case Error(:final failure):
        return NoticeFailed(failure.message);
      case Success():
        if (!recognized && thisPhone) {
          return const NoticeAnswered(closedThisPhone: true);
        }
        await reload();
        return const NoticeAnswered();
    }
  }
}
