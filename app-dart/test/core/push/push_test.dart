import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/push/firebase_push_service.dart';
import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_providers.dart';
import 'package:seniat/core/push/push_service.dart';

void main() {
  group('pushMessageFromRemote', () {
    test('toma el id del aviso del data y el texto de la notificacion', () {
      const remote = RemoteMessage(
        data: {'notificationId': 'n1', 'category': 'obligations'},
        notification: RemoteNotification(
          title: 'Tienes un nuevo aviso',
          body: 'Revisa tu bandeja',
        ),
      );

      expect(
        pushMessageFromRemote(remote),
        const PushMessage(
          notificationId: 'n1',
          title: 'Tienes un nuevo aviso',
          body: 'Revisa tu bandeja',
        ),
      );
    });

    test('sin notificationId, el mensaje no apunta a ningun aviso', () {
      // Es el caso de un mensaje de prueba enviado desde la consola.
      const remote = RemoteMessage(
        notification: RemoteNotification(title: 'Prueba'),
      );

      expect(pushMessageFromRemote(remote).notificationId, isNull);
    });

    test('un notificationId vacio cuenta como ausente', () {
      const remote = RemoteMessage(data: {'notificationId': ''});

      expect(pushMessageFromRemote(remote).notificationId, isNull);
    });

    test('un mensaje de solo datos no trae titulo ni cuerpo', () {
      const remote = RemoteMessage(data: {'notificationId': 'n1'});

      final message = pushMessageFromRemote(remote);

      expect(message.title, isNull);
      expect(message.body, isNull);
    });
  });

  group('pushServiceProvider', () {
    test('sin Firebase inicializado, el push queda deshabilitado', () async {
      // Un fallo de configuracion de Firebase no puede impedir el arranque.
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final push = container.read(pushServiceProvider);

      expect(push, isA<DisabledPushService>());
      expect(await push.token(), isNull);
      expect(await push.launchMessage(), isNull);
    });
  });

  group('PushLaunch', () {
    test('la notificacion de arranque se entrega una sola vez', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      const message = PushMessage(notificationId: 'n1');

      container.read(pushLaunchProvider.notifier).hold(message);

      expect(container.read(pushLaunchProvider.notifier).take(), message);
      expect(container.read(pushLaunchProvider.notifier).take(), isNull);
    });
  });
}
