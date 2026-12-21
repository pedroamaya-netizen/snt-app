import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/notifications/presentation/widgets/push_foreground_listener.dart';

import '../../../support/fake_notifications_source.dart';
import '../../../support/fake_push_service.dart';
import '../../../support/in_memory_secure_storage.dart';

void main() {
  late FakePushService push;
  late FakeNotificationsSource repository;
  late List<PushMessage> opened;

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    bool canOpen = true,
    bool withNavigator = true,
  }) async {
    final navigator = GlobalKey<NavigatorState>();
    push = FakePushService();
    repository = FakeNotificationsSource([inboxNotification()]);
    opened = [];
    final container = ProviderContainer(
      overrides: [
        pushServiceProvider.overrideWithValue(push),
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        notificationsSourceProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(sessionControllerProvider)
        .onAuthenticated(
          const AuthTokens(accessToken: 'a'),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navigator,
          builder: (context, child) => PushForegroundListener(
            onOpen: opened.add,
            canOpen: () => canOpen,
            // Como en bootstrap: el overlay del navegador raiz.
            overlay: () =>
                withNavigator ? navigator.currentState?.overlay : null,
            child: child!,
          ),
          home: const Scaffold(body: Text('Inicio')),
        ),
      ),
    );
    return container;
  }

  testWidgets('un aviso con la app abierta se muestra con su titulo', (
    tester,
  ) async {
    await pump(tester);

    push.receiveInForeground(
      const PushMessage(notificationId: 'n1', title: 'Vence tu IVA'),
    );
    await tester.pump();

    expect(find.text('Vence tu IVA'), findsOneWidget);
    expect(find.byKey(const Key('app_toast_action')), findsOneWidget);
  });

  testWidgets('sin navegador todavia no se muestra ni falla', (tester) async {
    await pump(tester, withNavigator: false);

    push.receiveInForeground(
      const PushMessage(notificationId: 'n1', title: 'Vence tu IVA'),
    );
    await tester.pump();

    expect(find.text('Vence tu IVA'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin titulo, muestra uno generico', (tester) async {
    // Un mensaje de solo datos no trae titulo, y un aviso vacio no dice
    // nada.
    await pump(tester);

    push.receiveInForeground(const PushMessage(notificationId: 'n1'));
    await tester.pump();

    expect(find.text('Tienes un nuevo aviso del SENIAT'), findsOneWidget);
  });

  testWidgets('"Ver" entrega el mensaje para abrirlo, sin navegar', (
    tester,
  ) async {
    await pump(tester);
    const message = PushMessage(notificationId: 'n1', title: 'Vence tu IVA');

    push.receiveInForeground(message);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Ver'));
    await tester.pump();

    expect(opened, [message]);
  });

  testWidgets('sin sesion lista, el aviso se muestra sin "Ver"', (
    tester,
  ) async {
    // En el login el router no abre avisos: ofrecer "Ver" seria un boton que
    // no hace nada.
    await pump(tester, canOpen: false);

    push.receiveInForeground(
      const PushMessage(notificationId: 'n1', title: 'Vence tu IVA'),
    );
    await tester.pump();

    expect(find.text('Vence tu IVA'), findsOneWidget);
    expect(find.text('Ver'), findsNothing);
  });

  testWidgets('un aviso nuevo recarga el contador y la bandeja', (
    tester,
  ) async {
    // Sin esto la campana del Inicio seguiria contando los avisos de antes.
    final container = await pump(tester);
    container
      ..listen(unreadNotificationCountProvider, (_, _) {})
      ..listen(notificationInboxProvider(InboxFilter.none), (_, _) {});
    await tester.pump();
    final counts = repository.countCalls;
    final pages = repository.calls;
    expect(pages, 1);

    push.receiveInForeground(const PushMessage(notificationId: 'n1'));
    await tester.pump();
    await tester.pump();

    expect(repository.countCalls, counts + 1);
    expect(repository.calls, pages + 1);

    // El aviso se cierra solo a los 9 s (lleva «Ver»).
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });
}
