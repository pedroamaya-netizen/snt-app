import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/profile/domain/active_sessions_repository.dart';
import 'package:seniat/features/profile/domain/entities/active_session.dart';

/// Repositorio en memoria: cerrar y responder cambian lo que devuelve la
/// proxima carga, como el servidor. Guarda las llamadas en [calls].
class FakeActiveSessionsRepository implements ActiveSessionsRepository {
  /// Crea el fake con [sessions] y [notices].
  FakeActiveSessionsRepository({
    List<ActiveSession> sessions = const [],
    List<SessionNotice> notices = const [],
  }) : _sessions = [...sessions],
       _notices = [...notices];

  final List<ActiveSession> _sessions;
  final List<SessionNotice> _notices;

  /// Lo que se pidio, en orden.
  final calls = <String>[];

  /// Si no es `null`, la proxima carga de sesiones falla con esto.
  Failure? sessionsFailure;

  /// Si no es `null`, cerrar falla con esto.
  Failure? closeFailure;

  /// Si no es `null`, responder falla con esto.
  Failure? recognizeFailure;

  @override
  Future<Result<List<ActiveSession>>> sessions() async {
    calls.add('sessions');
    final failure = sessionsFailure;
    if (failure != null) {
      sessionsFailure = null;
      return Error(failure);
    }
    return Success(List.unmodifiable(_sessions));
  }

  @override
  Future<Result<List<SessionNotice>>> notices() async {
    calls.add('notices');
    return Success(List.unmodifiable(_notices));
  }

  @override
  Future<Result<void>> close(String sid) async {
    calls.add('close:$sid');
    final failure = closeFailure;
    if (failure != null) return Error(failure);
    _sessions.removeWhere((session) => session.sid == sid);
    return const Success(null);
  }

  @override
  Future<Result<void>> recognize(String sid, {required bool recognized}) async {
    calls.add('recognize:$sid:$recognized');
    final failure = recognizeFailure;
    if (failure != null) return Error(failure);
    _notices.removeWhere((notice) => notice.sid == sid);
    if (!recognized) _sessions.removeWhere((session) => session.sid == sid);
    return const Success(null);
  }
}

/// La sesion de este telefono.
const thisPhoneSession = ActiveSession(
  sid: 'phone',
  channel: SessionChannel.mobile,
  current: true,
  device: SessionDevice(name: 'Pixel 8', os: 'Android 15'),
  pendingRecognition: true,
);

/// Una sesion del portal, sin dispositivo.
final webSession = ActiveSession(
  sid: 'web',
  channel: SessionChannel.webTaxpayer,
  current: false,
  signedInAt: DateTime(2026, 11, 26, 8, 42),
);

/// El aviso del inicio de sesion de este telefono.
const thisPhoneNotice = SessionNotice(
  sid: 'phone',
  device: SessionDevice(name: 'Pixel 8', os: 'Android 15'),
  channel: SessionChannel.mobile,
);

/// El aviso de otro telefono, cuya sesion ya se cerro.
final otherNotice = SessionNotice(
  sid: 'other',
  device: const SessionDevice(name: 'Moto G', os: 'Android 14'),
  channel: SessionChannel.mobile,
  signedInAt: DateTime(2026, 11, 20, 18, 40),
  sessionActive: false,
);
