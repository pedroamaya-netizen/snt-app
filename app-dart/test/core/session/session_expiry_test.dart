import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_expiry.dart';
import 'package:seniat/core/session/token_store.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4, 10);
  late SessionExpiry expiry;
  late int notifications;

  setUp(() {
    expiry = SessionExpiry(now: () => now);
    notifications = 0;
    expiry.addListener(() => notifications++);
  });

  test('turns the remaining seconds into clock deadlines', () {
    expiry.recordHeaders(idle: '1800', absolute: ' 21450 ');

    expect(
      expiry.deadlines,
      SessionDeadlines(
        idleAt: now.add(const Duration(minutes: 30)),
        absoluteAt: now.add(const Duration(seconds: 21450)),
      ),
    );
    expect(notifications, 1);
  });

  test('a response without both headers, or with junk, changes nothing', () {
    for (final (idle, absolute) in [
      (null, '100'),
      ('100', null),
      ('', '100'),
      ('abc', '100'),
      ('-1', '100'),
      ('1.5', '100'),
    ]) {
      expiry.recordHeaders(idle: idle, absolute: absolute);
    }

    expect(expiry.deadlines, isNull);
    expect(notifications, 0);
  });

  test('the same deadlines do not notify twice', () {
    expiry
      ..recordHeaders(idle: '1800', absolute: '20000')
      ..recordHeaders(idle: '1800', absolute: '20000');

    expect(notifications, 1);
  });

  test('an idle above the absolute is bounded by it', () {
    expiry.recordHeaders(idle: '1800', absolute: '60');

    final deadlines = expiry.deadlines!;
    expect(deadlines.absoluteAt, deadlines.idleAt);
  });

  test('clear forgets the deadlines and notifies once', () {
    expiry
      ..recordHeaders(idle: '1800', absolute: '20000')
      ..clear()
      ..clear();

    expect(expiry.deadlines, isNull);
    expect(notifications, 2);
  });

  group('SessionDeadlines', () {
    SessionDeadlines at(int idle, int absolute) => SessionDeadlines(
      idleAt: now.add(Duration(seconds: idle)),
      absoluteAt: now.add(Duration(seconds: absolute)),
    );

    test('far from the limit the idle can be renewed', () {
      final deadlines = at(1800, 20000);

      expect(deadlines.idleExtendable, isTrue);
      expect(deadlines.endReason, SessionEnd.inactivity);
    });

    test('bounded by the limit, renewing does not help', () {
      for (final deadlines in [at(300, 300), at(300, 301)]) {
        expect(deadlines.idleExtendable, isFalse);
        expect(deadlines.endReason, SessionEnd.timeLimit);
      }
    });
  });

  test('each end has its own title; the expiries share the advice', () {
    expect(
      SessionEnd.values.map((end) => end.title).toSet(),
      hasLength(SessionEnd.values.length),
    );
    for (final end in [
      SessionEnd.inactivity,
      SessionEnd.timeLimit,
      SessionEnd.ended,
    ]) {
      expect(end.message, 'Por seguridad, inicia sesión de nuevo.');
    }
    // Iniciar sesion de nuevo no le sirve a una cuenta restringida.
    expect(
      SessionEnd.accessRestricted.message,
      'Para más información, comunícate con el SENIAT.',
    );
  });

  group('sessionExpiryProvider', () {
    late SessionController session;
    late SessionExpiry provided;

    setUp(() async {
      session = SessionController(TokenStore(InMemorySecureStorage()));
      await session.onAuthenticated(const AuthTokens(accessToken: 'a'));
      final container = ProviderContainer(
        overrides: [sessionControllerProvider.overrideWithValue(session)],
      );
      addTearDown(container.dispose);
      provided = container.read(sessionExpiryProvider)
        ..recordHeaders(idle: '1800', absolute: '20000');
    });

    test('keeps the deadlines while the session stays', () {
      session.updateOnboarding(OnboardingRequirement.none);

      expect(provided.deadlines, isNotNull);
    });

    test('forgets them when the session closes', () async {
      await session.logout();

      expect(provided.deadlines, isNull);
    });

    test('forgets them when the identity changes', () async {
      await session.switchIdentity(const AuthTokens(accessToken: 'empresa'));

      expect(provided.deadlines, isNull);
    });
  });
}
