import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/profile/presentation/active_sessions_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

import '../support/fake_active_sessions_repository.dart';

void main() {
  late FakeActiveSessionsRepository repository;
  late ProviderContainer container;

  ActiveSessions notifier() => container.read(activeSessionsProvider.notifier);

  setUp(() {
    repository = FakeActiveSessionsRepository(
      sessions: [thisPhoneSession, webSession],
      notices: [thisPhoneNotice, otherNotice],
    );
    container = ProviderContainer(
      overrides: [
        activeSessionsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.listen(activeSessionsProvider, (_, _) {});
  });

  test('pide las dos listas juntas', () async {
    final overview = await container.read(activeSessionsProvider.future);

    expect(repository.calls, ['sessions', 'notices']);
    expect(overview.sessions, hasLength(2));
    expect(overview.notices, hasLength(2));
    expect(overview.currentSid, 'phone');
    expect(overview.isThisPhone(thisPhoneNotice), isTrue);
    expect(overview.isThisPhone(otherNotice), isFalse);
  });

  test('si una falla, el estado es el error y no se reintenta solo', () async {
    repository.sessionsFailure = const ServerFailure(
      statusCode: 503,
      message: 'No se pudo verificar la sesión.',
    );
    repository.calls.clear();
    container.invalidate(activeSessionsProvider);

    await expectLater(
      container.read(activeSessionsProvider.future),
      throwsA(isA<FailureException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));

    expect(repository.calls.where((call) => call == 'sessions'), hasLength(1));
  });

  test('cerrar recarga las dos listas', () async {
    await container.read(activeSessionsProvider.future);
    repository.calls.clear();

    expect(await notifier().close('web'), isNull);

    expect(repository.calls, ['close:web', 'sessions', 'notices']);
    expect(container.read(activeSessionsProvider).value!.sessions, [
      thisPhoneSession,
    ]);
  });

  test('cerrar una que ya no estaba recarga y lo dice', () async {
    await container.read(activeSessionsProvider.future);
    repository.closeFailure = const NotFoundFailure(
      message: 'No se encontró la sesión indicada.',
    );
    repository.calls.clear();

    expect(await notifier().close('web'), ActiveSessions.alreadyClosedMessage);
    expect(repository.calls, ['close:web', 'sessions', 'notices']);
  });

  test('otro error al cerrar trae el texto y no recarga', () async {
    await container.read(activeSessionsProvider.future);
    repository.closeFailure = const ServerFailure(
      statusCode: 503,
      message: 'No se pudo verificar la sesión.',
    );
    repository.calls.clear();

    expect(await notifier().close('web'), 'No se pudo verificar la sesión.');
    expect(repository.calls, ['close:web']);
  });

  test('«Sí, soy yo» responde y recarga', () async {
    await container.read(activeSessionsProvider.future);
    repository.calls.clear();

    final answer = await notifier().answer(otherNotice, recognized: true);

    expect(answer, isA<NoticeAnswered>());
    expect((answer as NoticeAnswered).closedThisPhone, isFalse);
    expect(repository.calls, ['recognize:other:true', 'sessions', 'notices']);
  });

  test(
    '«No soy yo» en este teléfono no recarga: la sesión ya se cerró',
    () async {
      await container.read(activeSessionsProvider.future);
      repository.calls.clear();

      final answer = await notifier().answer(
        thisPhoneNotice,
        recognized: false,
      );

      expect((answer as NoticeAnswered).closedThisPhone, isTrue);
      expect(repository.calls, ['recognize:phone:false']);
    },
  );

  test('un error al responder trae su texto', () async {
    await container.read(activeSessionsProvider.future);
    repository.recognizeFailure = const ServerFailure(
      statusCode: 503,
      message: 'No se pudo verificar la sesión.',
    );

    final answer = await notifier().answer(otherNotice, recognized: true);

    expect((answer as NoticeFailed).message, 'No se pudo verificar la sesión.');
  });
}
