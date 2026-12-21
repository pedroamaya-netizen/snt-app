import 'dart:async';

import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_service.dart';

/// [PushService] controlado por el test: se le inyectan los mensajes como si
/// llegaran de Firebase.
class FakePushService implements PushService {
  /// Crea el servicio. [launch] es la notificacion que "abrio la app".
  FakePushService({this.launch, this.deviceToken = 'fake-token'});

  /// Notificacion de arranque.
  PushMessage? launch;

  /// Token que devuelve [token].
  final String? deviceToken;

  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();
  final _tokens = StreamController<String>.broadcast();

  /// Simula un mensaje que llega con la app abierta.
  void receiveInForeground(PushMessage message) => _foreground.add(message);

  /// Simula que el usuario toco una notificacion con la app en segundo plano.
  void tap(PushMessage message) => _opened.add(message);

  @override
  Future<String?> token() async => deviceToken;

  @override
  Stream<String> get tokenRefreshes => _tokens.stream;

  @override
  Stream<PushMessage> get foregroundMessages => _foreground.stream;

  @override
  Stream<PushMessage> get openedMessages => _opened.stream;

  @override
  Future<PushMessage?> launchMessage() async => launch;
}
