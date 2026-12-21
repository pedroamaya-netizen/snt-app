import 'package:freezed_annotation/freezed_annotation.dart';

/// Canal de una sesion. Hay a lo sumo una por canal y persona.
enum SessionChannel {
  /// Esta app (`MOBILE`).
  mobile,

  /// El portal web del contribuyente (`WEB_CONTRIBUYENTE`).
  webTaxpayer,

  /// El portal web de funcionarios (`WEB_FUNCIONARIO`).
  webOfficial,

  /// Un canal que la app no conoce.
  unknown;

  /// El canal de [code], o [unknown].
  static SessionChannel of(String? code) => switch (code) {
    'MOBILE' => mobile,
    'WEB_CONTRIBUYENTE' => webTaxpayer,
    'WEB_FUNCIONARIO' => webOfficial,
    _ => unknown,
  };
}

/// El telefono o equipo que se declaro al iniciar sesion.
@immutable
class SessionDevice {
  /// Crea el dispositivo.
  const SessionDevice({required this.name, required this.os, this.appVersion});

  /// «Pixel 8».
  final String name;

  /// «Android 15».
  final String os;

  /// Version de la app, o `null`.
  final String? appVersion;

  @override
  bool operator ==(Object other) =>
      other is SessionDevice &&
      other.name == name &&
      other.os == os &&
      other.appVersion == appVersion;

  @override
  int get hashCode => Object.hash(name, os, appVersion);
}

/// Una sesion abierta de la persona (`GET /api/auth/sessions`).
@immutable
class ActiveSession {
  /// Crea la sesion.
  const ActiveSession({
    required this.sid,
    required this.channel,
    required this.current,
    this.device,
    this.signedInAt,
    this.pendingRecognition = false,
  });

  /// Identificador de la sesion: lo usan cerrar y reconocer.
  final String sid;

  /// Canal.
  final SessionChannel channel;

  /// `true` si es la sesion de este telefono.
  final bool current;

  /// El dispositivo declarado, o `null`: la biometria, la recuperacion y el
  /// registro no lo mandan, y las sesiones de antes tampoco.
  final SessionDevice? device;

  /// Cuando se inicio, o `null` en sesiones abiertas antes de la version del
  /// backend que lo guarda.
  final DateTime? signedInAt;

  /// `true` si tiene un aviso de dispositivo nuevo sin responder.
  final bool pendingRecognition;

  @override
  bool operator ==(Object other) =>
      other is ActiveSession &&
      other.sid == sid &&
      other.channel == channel &&
      other.current == current &&
      other.device == device &&
      other.signedInAt == signedInAt &&
      other.pendingRecognition == pendingRecognition;

  @override
  int get hashCode => Object.hash(
    sid,
    channel,
    current,
    device,
    signedInAt,
    pendingRecognition,
  );
}

/// Un aviso de inicio de sesion desde un dispositivo nuevo, sin responder
/// (`GET /api/auth/sessions/notices`).
@immutable
class SessionNotice {
  /// Crea el aviso.
  const SessionNotice({
    required this.sid,
    required this.device,
    required this.channel,
    this.signedInAt,
    this.sessionActive = true,
  });

  /// La sesion avisada: la que recibe la respuesta.
  final String sid;

  /// El dispositivo de ese inicio de sesion.
  final SessionDevice device;

  /// Canal de esa sesion.
  final SessionChannel channel;

  /// Cuando se inicio, o `null` si no se lee.
  final DateTime? signedInAt;

  /// `false` si la sesion ya vencio, se cerro o la reemplazo otra. El aviso
  /// se responde igual.
  final bool sessionActive;

  @override
  bool operator ==(Object other) =>
      other is SessionNotice &&
      other.sid == sid &&
      other.device == device &&
      other.channel == channel &&
      other.signedInAt == signedInAt &&
      other.sessionActive == sessionActive;

  @override
  int get hashCode =>
      Object.hash(sid, device, channel, signedInAt, sessionActive);
}

/// Lo que muestra «Dispositivos y sesiones»: las sesiones abiertas y los
/// avisos sin responder.
///
/// Escrito a mano y no con freezed: tiene listas (CLAUDE.md, seccion 7).
@immutable
class ActiveSessionsOverview {
  /// Crea la vista.
  const ActiveSessionsOverview({
    required this.sessions,
    required this.notices,
  });

  /// Sesiones abiertas, en el orden del backend.
  final List<ActiveSession> sessions;

  /// Avisos sin responder, del mas reciente al mas antiguo.
  final List<SessionNotice> notices;

  /// El `sid` de la sesion de este telefono, o `null` si no vino.
  String? get currentSid {
    for (final session in sessions) {
      if (session.current) return session.sid;
    }
    return null;
  }

  /// `true` si [notice] es el inicio de sesion de este mismo telefono.
  bool isThisPhone(SessionNotice notice) => notice.sid == currentSid;
}
