import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/lifecycle/app_foreground.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/notifications/notifications_stream.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';

import '../../support/fake_notifications_source.dart';
import '../../support/in_memory_secure_storage.dart';

/// Stream en memoria: cada conexion es un `StreamController` que el test
/// maneja a mano.
class _FakeStream implements NotificationsStream {
  final connections =
      <({String? lastEventId, StreamController<LiveSignal> server})>[];

  StreamController<LiveSignal> get server => connections.last.server;

  @override
  Stream<LiveSignal> connect({String? lastEventId}) {
    final server = StreamController<LiveSignal>();
    connections.add((lastEventId: lastEventId, server: server));
    return server.stream;
  }
}

LiveNotification _arrival(String id, {DateTime? at}) => LiveNotification(
  inboxNotification(
    id: id,
    title: 'Aviso $id',
    createdAt: at ?? DateTime.utc(2026, 11, 15, 12),
  ),
  eventId: id,
);

void main() {
  late _FakeStream stream;
  late FakeNotificationsSource source;
  late ProviderContainer container;

  Future<void> start(WidgetTester tester, {bool signedIn = true}) async {
    stream = _FakeStream();
    source = FakeNotificationsSource([
      inboxNotification(createdAt: DateTime.utc(2026, 11, 14, 12)),
    ]);
    container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        notificationsSourceProvider.overrideWithValue(source),
        notificationsStreamProvider.overrideWithValue(stream),
      ],
    );
    addTearDown(container.dispose);
    if (signedIn) {
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'a'),
          );
    }
    container.listen(notificationsLiveProvider, (_, _) {});
    await tester.pump(Duration.zero);
  }

  LiveStatus status() => container.read(notificationsLiveProvider);

  testWidgets('con sesión y en primer plano abre el stream, sin '
      'Last-Event-ID', (tester) async {
    await start(tester);

    expect(stream.connections, hasLength(1));
    expect(stream.connections.single.lastEventId, isNull);
    expect(status(), LiveStatus.connecting);

    stream.server.add(const LiveRetry(Duration(seconds: 3)));
    await tester.pump(Duration.zero);

    expect(status(), LiveStatus.open);
  });

  testWidgets('sin sesión no conecta', (tester) async {
    await start(tester, signedIn: false);

    expect(stream.connections, isEmpty);
    expect(status(), LiveStatus.idle);
  });

  testWidgets('resync recarga el contador y la bandeja por REST', (
    tester,
  ) async {
    await start(tester);
    container
      ..listen(unreadNotificationCountProvider, (_, _) {})
      ..listen(notificationInboxProvider(InboxFilter.none), (_, _) {});
    await tester.pump(Duration.zero);
    final counts = source.countCalls;
    final pages = source.calls;

    stream.server.add(const LiveResync());
    await tester.pump(Duration.zero);

    expect(source.countCalls, counts + 1);
    expect(source.calls, pages + 1);
  });

  testWidgets('un aviso nuevo aparece arriba en la bandeja, una sola vez, y '
      'el contador se vuelve a pedir', (tester) async {
    await start(tester);
    container
      ..listen(unreadNotificationCountProvider, (_, _) {})
      ..listen(notificationInboxProvider(InboxFilter.none), (_, _) {});
    await tester.pump(Duration.zero);
    final counts = source.countCalls;

    stream.server
      ..add(_arrival('2'))
      ..add(_arrival('2'));
    await tester.pump(Duration.zero);

    final items = container
        .read(notificationInboxProvider(InboxFilter.none))
        .value!
        .items;
    expect(items.map((n) => n.id), ['2', '1']);

    await tester.pump(NotificationsLive.countDebounce);
    expect(source.countCalls, counts + 1);
  });

  testWidgets('un aviso que no pasa el filtro no entra en esa bandeja', (
    tester,
  ) async {
    await start(tester);
    const filter = InboxFilter(category: 'PAGOS');
    container.listen(notificationInboxProvider(filter), (_, _) {});
    await tester.pump(Duration.zero);

    stream.server.add(_arrival('2'));
    await tester.pump(Duration.zero);

    expect(
      container.read(notificationInboxProvider(filter)).value!.items,
      isEmpty,
    );
    // El contador se vuelve a pedir igual: el aviso es de la bandeja.
    await tester.pump(NotificationsLive.countDebounce);
  });

  testWidgets('cuando el servidor cierra, reconecta tras el retry con el '
      'último id', (tester) async {
    await start(tester);
    stream.server
      ..add(const LiveRetry(Duration(seconds: 3)))
      ..add(_arrival('41'))
      ..add(_arrival('40'));
    await tester.pump(Duration.zero);

    await stream.server.close();
    await tester.pump(Duration.zero);
    expect(status(), LiveStatus.waiting);

    await tester.pump(const Duration(seconds: 2));
    expect(stream.connections, hasLength(1));

    await tester.pump(const Duration(seconds: 1));
    expect(stream.connections, hasLength(2));
    expect(stream.connections.last.lastEventId, '40');
  });

  testWidgets('tras un fallo de red espera más con cada intento', (
    tester,
  ) async {
    await start(tester);

    stream.server.addError(const FailureException(NetworkFailure()));
    await tester.pump(Duration.zero);
    await tester.pump(NotificationsLive.defaultRetry);
    expect(stream.connections, hasLength(2));

    stream.server.addError(const FailureException(NetworkFailure()));
    await tester.pump(Duration.zero);
    await tester.pump(NotificationsLive.defaultRetry);
    expect(stream.connections, hasLength(2));

    await tester.pump(NotificationsLive.defaultRetry);
    expect(stream.connections, hasLength(3));
  });

  testWidgets('un 401 o 403 no se reintenta', (tester) async {
    await start(tester);

    stream.server.addError(const FailureException(UnauthorizedFailure()));
    await tester.pump(Duration.zero);
    await tester.pump(NotificationsLive.maxBackoff);

    expect(status(), LiveStatus.failed);
    expect(stream.connections, hasLength(1));
  });

  testWidgets('session-closed no reconecta', (tester) async {
    await start(tester);

    stream.server.add(const LiveSessionClosed());
    await stream.server.close();
    await tester.pump(Duration.zero);
    await tester.pump(NotificationsLive.maxBackoff);

    expect(status(), LiveStatus.closed);
    expect(stream.connections, hasLength(1));
  });

  testWidgets('replaced no reconecta solo, pero sí al pedirlo la persona', (
    tester,
  ) async {
    await start(tester);

    stream.server.add(const LiveReplaced());
    await stream.server.close();
    await tester.pump(Duration.zero);
    await tester.pump(NotificationsLive.maxBackoff);
    expect(status(), LiveStatus.replaced);
    expect(stream.connections, hasLength(1));

    container.read(notificationsLiveProvider.notifier).resume();
    await tester.pump(Duration.zero);

    expect(stream.connections, hasLength(2));
  });

  testWidgets('en segundo plano corta, y al volver abre otra sin '
      'Last-Event-ID', (tester) async {
    await start(tester);
    stream.server.add(_arrival('41'));
    await tester.pump(Duration.zero);
    final first = stream.server;

    container.read(appForegroundProvider.notifier).foreground = false;
    await tester.pump(Duration.zero);

    expect(status(), LiveStatus.idle);
    expect(first.hasListener, isFalse);

    container.read(appForegroundProvider.notifier).foreground = true;
    await tester.pump(Duration.zero);

    expect(stream.connections, hasLength(2));
    expect(stream.connections.last.lastEventId, isNull);
  });

  testWidgets('al cerrar la sesión corta y no vuelve a conectar', (
    tester,
  ) async {
    await start(tester);
    final first = stream.server;

    await container.read(sessionControllerProvider).forceLogout();
    await tester.pump(Duration.zero);

    expect(status(), LiveStatus.idle);
    expect(first.hasListener, isFalse);
    expect(stream.connections, hasLength(1));
  });
}
