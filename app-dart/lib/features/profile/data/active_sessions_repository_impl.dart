import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/profile/data/active_sessions_api.dart';
import 'package:seniat/features/profile/domain/active_sessions_repository.dart';
import 'package:seniat/features/profile/domain/entities/active_session.dart';

/// [ActiveSessionsRepository] contra `auth-service`.
///
/// La lectura es estricta con lo que identifica (`sid`, el dispositivo de un
/// aviso) y tolerante con lo demas: un canal desconocido es
/// [SessionChannel.unknown] y una fecha ilegible queda en `null`. Los errores
/// salen con el texto del servicio (`SESSION_NOT_FOUND`,
/// `SESSION_STORE_UNAVAILABLE`), que ya esta escrito para la persona.
class ApiActiveSessionsRepository implements ActiveSessionsRepository {
  /// Crea el repositorio.
  const ApiActiveSessionsRepository(this._api);

  final ActiveSessionsApi _api;

  @override
  Future<Result<List<ActiveSession>>> sessions() =>
      _guard(() async => _list(await _api.sessions(), sessionFromJson));

  @override
  Future<Result<List<SessionNotice>>> notices() =>
      _guard(() async => _list(await _api.notices(), noticeFromJson));

  @override
  Future<Result<void>> close(String sid) => _guard(() => _api.close(sid));

  @override
  Future<Result<void>> recognize(String sid, {required bool recognized}) =>
      _guard(() => _api.recognize(sid, {'recognized': recognized}));

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  static List<T> _list<T>(Object? json, T Function(Object? item) read) {
    if (json is! List) {
      throw const FormatException('La respuesta no es un arreglo.');
    }
    return List.unmodifiable([for (final item in json) read(item)]);
  }
}

/// Lee una sesion de `GET /api/auth/sessions`.
ActiveSession sessionFromJson(Object? json) {
  final map = _map(json);
  return ActiveSession(
    sid: _sid(map),
    channel: SessionChannel.of(map['channel'] as String?),
    current: map['current'] == true,
    device: switch (map['device']) {
      null => null,
      final Object device => _device(device),
    },
    signedInAt: _instant(map['signedInAt']),
    pendingRecognition: map['pendingRecognition'] == true,
  );
}

/// Lee un aviso de `GET /api/auth/sessions/notices`. Sin dispositivo no hay
/// a quien preguntarle «¿Fuiste tú?»: lanza [FormatException].
SessionNotice noticeFromJson(Object? json) {
  final map = _map(json);
  return SessionNotice(
    sid: _sid(map),
    device: _device(map['device']),
    channel: SessionChannel.of(map['channel'] as String?),
    signedInAt: _instant(map['signedInAt']),
    sessionActive: map['sessionActive'] != false,
  );
}

Map<String, dynamic> _map(Object? json) => switch (json) {
  final Map<String, dynamic> map => map,
  _ => throw const FormatException('El elemento no es un objeto.'),
};

String _sid(Map<String, dynamic> map) => switch (map['sid']) {
  final String sid when sid.isNotEmpty => sid,
  _ => throw const FormatException('Falta el sid.'),
};

SessionDevice _device(Object? json) {
  final map = _map(json);
  return SessionDevice(
    name: switch (map['name']) {
      final String name => name,
      _ => throw const FormatException('Falta el nombre del dispositivo.'),
    },
    os: switch (map['os']) {
      final String os => os,
      _ => throw const FormatException('Falta el sistema del dispositivo.'),
    },
    appVersion: map['appVersion'] as String?,
  );
}

/// ISO-8601 con offset, en la hora del telefono. `null` si falta o no se
/// lee.
DateTime? _instant(Object? value) => switch (value) {
  final String text => DateTime.tryParse(text)?.toLocal(),
  _ => null,
};

/// [ActiveSessionsRepository] de `USE_FAKE_AUTH`: el token falso no existe
/// en el backend. Solo la sesion de este telefono, sin avisos.
class DemoActiveSessionsRepository implements ActiveSessionsRepository {
  /// Crea la demo.
  const DemoActiveSessionsRepository();

  /// El `sid` de la sesion de la demo.
  static const currentSid = 'demo-current';

  @override
  Future<Result<List<ActiveSession>>> sessions() async => const Success([
    ActiveSession(
      sid: currentSid,
      channel: SessionChannel.mobile,
      current: true,
    ),
  ]);

  @override
  Future<Result<List<SessionNotice>>> notices() async =>
      const Success(<SessionNotice>[]);

  @override
  Future<Result<void>> close(String sid) async => const Success(null);

  @override
  Future<Result<void>> recognize(
    String sid, {
    required bool recognized,
  }) async => const Success(null);
}
