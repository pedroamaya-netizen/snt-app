import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_origin_store.dart';
import 'package:seniat/core/session/situation_gate.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';

import '../../support/in_memory_secure_storage.dart';

class _MockProfile extends Mock implements TaxpayerProfileSource {}

TaxpayerProfileDto _profileWith(String? situation) => TaxpayerProfileDto(
  rif: 'V000000010',
  situation: situation == null
      ? null
      : CodeDescriptionDto(code: situation, description: 'SITUACION'),
);

void main() {
  late SessionController session;
  late SessionOriginStore origin;
  late _MockProfile profile;
  late DateTime now;
  late SituationGate gate;

  setUp(() {
    final storage = InMemorySecureStorage();
    origin = SessionOriginStore(storage);
    session = SessionController(TokenStore(storage), originStore: origin);
    profile = _MockProfile();
    now = DateTime(2026, 12, 14, 10);
    gate = SituationGate(
      session: session,
      profile: profile,
      origin: origin,
      now: () => now,
    );
    addTearDown(gate.dispose);
  });

  void answer(String? situation) => when(
    profile.me,
  ).thenAnswer((_) async => Success(_profileWith(situation)));

  Future<void> signIn() =>
      session.onAuthenticated(const AuthTokens(accessToken: 'token'));

  group('blocks', () {
    test('the backend list, with 30 and 31 for the portal restriction', () {
      for (final code in [
        '10',
        '17',
        '18',
        '20',
        '30',
        '31',
        '40',
        '55',
        ' 30 ',
      ]) {
        expect(SituationGate.blocks(code), isTrue, reason: code);
      }
    });

    test('active, unknown, missing or non-numeric situations pass', () {
      for (final code in ['00', '19', '25', '26', '90', '99', '', 'X', null]) {
        expect(SituationGate.blocks(code), isFalse, reason: code);
      }
    });
  });

  test('a blocked situation closes the session with the reason', () async {
    answer('30');
    await signIn();

    expect(await gate.check(), isTrue);

    expect(session.status, SessionStatus.unauthenticated);
    expect(session.lastEnd, SessionEnd.accessRestricted);
  });

  test('an active situation keeps the session', () async {
    answer('00');
    await signIn();

    expect(await gate.check(), isFalse);

    expect(session.status, SessionStatus.authenticated);
  });

  test('a profile error keeps the session', () async {
    when(profile.me).thenAnswer(
      (_) async => const Error(NetworkFailure(message: 'sin red')),
    );
    await signIn();

    expect(await gate.check(), isFalse);

    expect(session.status, SessionStatus.authenticated);
  });

  test('a session switched to a company is not checked', () async {
    answer('30');
    await signIn();
    await origin.save(const SessionOrigin(username: 'persona'));

    expect(await gate.check(), isFalse);

    expect(session.status, SessionStatus.authenticated);
    verifyNever(profile.me);
  });

  test('a profile that arrives after a switch is ignored', () async {
    final pending = Completer<Result<TaxpayerProfileDto>>();
    when(profile.me).thenAnswer((_) => pending.future);
    await signIn();

    final checking = gate.check();
    await Future<void>.delayed(Duration.zero);
    await session.switchIdentity(const AuthTokens(accessToken: 'company'));
    pending.complete(Success(_profileWith('30')));

    expect(await checking, isFalse);
    expect(session.status, SessionStatus.authenticated);
  });

  test('a sign-in is checked as soon as the session opens', () async {
    answer('31');
    gate.start();

    await signIn();
    await pumpEventQueue();

    expect(session.status, SessionStatus.unauthenticated);
    expect(session.lastEnd, SessionEnd.accessRestricted);
  });

  test('a session already open when the gate starts is checked', () async {
    answer('30');
    await signIn();

    gate.start();
    await pumpEventQueue();

    expect(session.status, SessionStatus.unauthenticated);
  });

  group('back to the foreground', () {
    setUp(() {
      when(profile.invalidate).thenReturn(null);
    });

    test('rechecks with a fresh profile after the interval', () async {
      answer('00');
      gate.start();
      await signIn();
      await pumpEventQueue();

      answer('30');
      now = now.add(SituationGate.recheckAfter);
      gate.onForeground();
      await pumpEventQueue();

      verify(profile.invalidate).called(1);
      expect(session.lastEnd, SessionEnd.accessRestricted);
    });

    test('does not ask again before the interval', () async {
      answer('00');
      gate.start();
      await signIn();
      await pumpEventQueue();

      now = now.add(const Duration(minutes: 4));
      gate.onForeground();
      await pumpEventQueue();

      verify(profile.me).called(1);
      verifyNever(profile.invalidate);
    });
  });
}
