import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_service.dart';

/// [PushService] sobre Firebase Cloud Messaging.
///
/// En iOS FCM entrega a traves de APNs: Firebase cambia el token de APNs por
/// uno de FCM, asi que el backend envia siempre a FCM sin importar la
/// plataforma.
class FirebasePushService implements PushService {
  /// Crea el servicio sobre la instancia de Firebase Messaging.
  FirebasePushService(this._messaging);

  final FirebaseMessaging _messaging;

  /// Cuanto se espera, como maximo, a que iOS entregue el token de APNs.
  static const _apnsWait = Duration(seconds: 5);
  static const _apnsPoll = Duration(milliseconds: 250);

  @override
  Future<String?> token() async {
    try {
      // En iOS el token de APNs llega asincrono despues del arranque, y
      // `getToken` lanza `apns-token-not-set` si se lo pide antes. En el
      // simulador puede no llegar nunca: por eso hay un tope.
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          !await _waitForApnsToken()) {
        debugLog('push', 'iOS no entrego el token de APNs');
        return null;
      }
      return await _messaging.getToken();
    } on Exception catch (error) {
      debugLog('push', 'no se pudo obtener el token: $error');
      return null;
    }
  }

  Future<bool> _waitForApnsToken() async {
    final deadline = DateTime.now().add(_apnsWait);
    while (await _messaging.getAPNSToken() == null) {
      if (DateTime.now().isAfter(deadline)) return false;
      await Future<void>.delayed(_apnsPoll);
    }
    return true;
  }

  @override
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get foregroundMessages =>
      FirebaseMessaging.onMessage.map(pushMessageFromRemote);

  @override
  Stream<PushMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp.map(pushMessageFromRemote);

  @override
  Future<PushMessage?> launchMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : pushMessageFromRemote(message);
  }
}

/// Traduce un mensaje de Firebase al [PushMessage] de la app.
///
/// Un `notificationId` vacio cuenta como ausente: con un id vacio la ruta del
/// detalle no encontraria nada, y abrir el Centro es mas util.
@visibleForTesting
PushMessage pushMessageFromRemote(RemoteMessage message) {
  final id = message.data[PushMessage.idKey];
  return PushMessage(
    notificationId: id is String && id.isNotEmpty ? id : null,
    title: message.notification?.title,
    body: message.notification?.body,
  );
}
