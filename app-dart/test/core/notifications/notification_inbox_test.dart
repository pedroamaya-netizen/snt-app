import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/notifications/notifications_source.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';

import '../../support/fake_notifications_source.dart';
import '../../support/in_memory_secure_storage.dart';

/// [count] avisos, el 0 el mas nuevo; los pares ya leidos.
FakeNotificationsSource _source(int count) => FakeNotificationsSource([
  for (var i = 0; i < count; i++)
    inboxNotification(
      id: '$i',
      title: 'Aviso $i',
      category: i.isEven ? 'EMPRESAS' : 'PAGOS',
      createdAt: DateTime.utc(2026, 11, 14, 12).subtract(Duration(hours: i)),
      viewedAt: i.isEven ? DateTime.utc(2026, 11, 14, 13) : null,
    ),
]);

Future<ProviderContainer> _container(
  FakeNotificationsSource source, {
  bool signedIn = true,
}) async {
  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      notificationsSourceProvider.overrideWithValue(source),
    ],
  );
  addTearDown(container.dispose);
  if (signedIn) {
    await container
        .read(sessionControllerProvider)
        .onAuthenticated(const AuthTokens(accessToken: 'a'));
  }
  return container;
}

void main() {
  const none = InboxFilter.none;

  group('NotificationInbox', () {
    test('carga la primera página y sabe si hay más', () async {
      final source = _source(25);
      final container = await _container(source);
      container.listen(notificationInboxProvider(none), (_, _) {});

      final page = await container.read(notificationInboxProvider(none).future);

      expect(page.items, hasLength(NotificationsSource.pageSize));
      expect(page.hasMore, isTrue);
      expect(source.pages.single.page, 0);
    });

    test(
      'loadMore suma la siguiente página y se detiene en la última',
      () async {
        final source = _source(25);
        final container = await _container(source);
        container.listen(notificationInboxProvider(none), (_, _) {});
        await container.read(notificationInboxProvider(none).future);

        final inbox = container.read(notificationInboxProvider(none).notifier);
        await inbox.loadMore();
        await inbox.loadMore();

        final page = container.read(notificationInboxProvider(none)).value!;
        expect(page.items, hasLength(25));
        expect(page.hasMore, isFalse);
        expect(source.pages.map((p) => p.page), [0, 1]);
      },
    );

    test('una página que falla deja lo cargado y el error para '
        'reintentar', () async {
      final source = _source(25);
      final container = await _container(source);
      container.listen(notificationInboxProvider(none), (_, _) {});
      await container.read(notificationInboxProvider(none).future);

      source.failure = const NetworkFailure();
      await container.read(notificationInboxProvider(none).notifier).loadMore();

      final page = container.read(notificationInboxProvider(none)).value!;
      expect(page.items, hasLength(NotificationsSource.pageSize));
      expect(page.moreError, isA<NetworkFailure>());
      expect(page.hasMore, isTrue);
    });

    test('el filtro lo aplica el servidor', () async {
      final source = _source(6);
      final container = await _container(source);
      const filter = InboxFilter(unreadOnly: true, category: 'PAGOS');
      container.listen(notificationInboxProvider(filter), (_, _) {});

      final page = await container.read(
        notificationInboxProvider(filter).future,
      );

      expect(page.items.map((n) => n.id), ['1', '3', '5']);
      expect(source.pages.single.filter, filter);
    });

    test('markViewed lo marca enseguida y baja el contador', () async {
      final source = _source(4);
      final container = await _container(source);
      container
        ..listen(notificationInboxProvider(none), (_, _) {})
        ..listen(unreadNotificationCountProvider, (_, _) {});
      await container.read(notificationInboxProvider(none).future);
      expect(await container.read(unreadNotificationCountProvider.future), 2);

      await container
          .read(notificationInboxProvider(none).notifier)
          .markViewed('1');

      final items = container
          .read(notificationInboxProvider(none))
          .value!
          .items;
      expect(items.firstWhere((n) => n.id == '1').isRead, isTrue);
      expect(container.read(unreadNotificationsProvider), 1);
      expect(source.viewed, ['1']);
    });

    test('markViewed de uno ya leído no llama al servidor', () async {
      final source = _source(4);
      final container = await _container(source);
      container.listen(notificationInboxProvider(none), (_, _) {});
      await container.read(notificationInboxProvider(none).future);

      await container
          .read(notificationInboxProvider(none).notifier)
          .markViewed('0');

      expect(source.viewed, isEmpty);
    });

    test('si el servidor no lo acepta, vuelve a verse sin leer', () async {
      final source = _source(4)
        ..markFailure = const ServerFailure(statusCode: 500);
      final container = await _container(source);
      container.listen(notificationInboxProvider(none), (_, _) {});
      await container.read(notificationInboxProvider(none).future);

      await container
          .read(notificationInboxProvider(none).notifier)
          .markViewed('1');

      final items = container
          .read(notificationInboxProvider(none))
          .value!
          .items;
      expect(items.firstWhere((n) => n.id == '1').isRead, isFalse);
    });

    test('markAllViewed deja todo leído y el contador en cero', () async {
      final source = _source(4);
      final container = await _container(source);
      container
        ..listen(notificationInboxProvider(none), (_, _) {})
        ..listen(unreadNotificationCountProvider, (_, _) {});
      await container.read(notificationInboxProvider(none).future);
      await container.read(unreadNotificationCountProvider.future);

      final failure = await container
          .read(notificationInboxProvider(none).notifier)
          .markAllViewed();

      expect(failure, isNull);
      expect(
        container
            .read(notificationInboxProvider(none))
            .value!
            .items
            .every((n) => n.isRead),
        isTrue,
      );
      expect(container.read(unreadNotificationsProvider), 0);
    });

    test('markAllViewed devuelve el fallo y no cambia nada', () async {
      final source = _source(4)
        ..markFailure = const ServerFailure(statusCode: 500);
      final container = await _container(source);
      container.listen(notificationInboxProvider(none), (_, _) {});
      await container.read(notificationInboxProvider(none).future);

      final failure = await container
          .read(notificationInboxProvider(none).notifier)
          .markAllViewed();

      expect(failure, isA<ServerFailure>());
      expect(
        container
            .read(notificationInboxProvider(none))
            .value!
            .items
            .where((n) => !n.isRead),
        hasLength(2),
      );
    });

    test('sin sesión no pide nada', () async {
      final source = _source(4);
      final container = await _container(source, signedIn: false);
      container.listen(notificationInboxProvider(none), (_, _) {});

      final page = await container.read(notificationInboxProvider(none).future);

      expect(page.items, isEmpty);
      expect(source.calls, 0);
    });
  });

  group('unreadNotifications', () {
    test('vale cero si el contador falla (el mock de auth-service no lo '
        'tiene)', () async {
      final source = _source(4)
        ..countFailure = const ServerFailure(statusCode: 500);
      final container = await _container(source);
      container.listen(unreadNotificationsProvider, (_, _) {});
      await container
          .read(unreadNotificationCountProvider.future)
          .catchError((_) => 0);

      expect(container.read(unreadNotificationsProvider), 0);
    });
  });

  group('InboxFilter', () {
    test('matches imita al servidor: sin distinguir mayúsculas, sin ignorar '
        'acentos', () {
      final notification = inboxNotification(
        title: 'Declaración de IVA',
        description: 'Vence el viernes.',
      );

      expect(
        const InboxFilter(query: 'DECLARACIÓN').matches(notification),
        isTrue,
      );
      expect(
        const InboxFilter(query: 'declaracion').matches(notification),
        isFalse,
      );
      expect(const InboxFilter(query: 'viernes').matches(notification), isTrue);
    });

    test('una búsqueda en blanco no filtra y es igual a ninguna', () {
      expect(const InboxFilter(query: '   ').isEmpty, isTrue);
      expect(const InboxFilter(query: '   '), InboxFilter.none);
    });
  });
}
