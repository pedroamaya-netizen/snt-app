import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/current_password_lockout.dart';

import '../../support/in_memory_secure_storage.dart';

const _locked = RateLimitedFailure(
  code: CurrentPasswordLockCodes.tooManyAttempts,
);

void main() {
  late InMemorySecureStorage storage;
  late DateTime now;
  late ProviderContainer container;

  ProviderContainer build() {
    final created = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        currentPasswordClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(created.dispose);
    return created;
  }

  setUp(() {
    storage = InMemorySecureStorage();
    now = DateTime(2026, 12, 8, 14, 47);
    container = build();
  });

  CurrentPasswordLockout lockout() =>
      container.read(currentPasswordLockoutProvider.notifier);

  Future<DateTime?> lockOf(String? username) async {
    await container.read(currentPasswordLockoutProvider.future);
    return container.read(currentPasswordLockProvider(username));
  }

  group('CurrentPasswordLockCodes.lockFor', () {
    test('el 429 sin Retry-After (bloqueo del padrón) bloquea una hora', () {
      expect(
        CurrentPasswordLockCodes.lockFor(_locked),
        const Duration(hours: 1),
      );
    });

    test('con Retry-After manda el servidor', () {
      expect(
        CurrentPasswordLockCodes.lockFor(
          const RateLimitedFailure(
            code: CurrentPasswordLockCodes.tooManyAttempts,
            retryAfter: Duration(minutes: 12),
          ),
        ),
        const Duration(minutes: 12),
      );
    });

    test('el aviso de la clave errada habla del primer bloqueo', () {
      expect(
        CurrentPasswordLockCodes.wrongPasswordMessage,
        'Clave incorrecta. Si te equivocas 3 veces, tendrás que esperar al '
        'menos 10 minutos para intentarlo de nuevo.',
      );
    });

    test('otro 429 o la clave errada no bloquean', () {
      expect(
        CurrentPasswordLockCodes.lockFor(
          const RateLimitedFailure(code: 'OTP_TOO_MANY_REQUESTS'),
        ),
        isNull,
      );
      expect(
        CurrentPasswordLockCodes.lockFor(
          const ValidationFailure(
            message: 'Clave incorrecta',
            code: CurrentPasswordLockCodes.wrongPassword,
          ),
        ),
        isNull,
      );
    });
  });

  group('CurrentPasswordLockout', () {
    test('arranca sin bloqueos', () async {
      expect(await lockOf('msalas1985'), isNull);
    });

    test('record del 429 bloquea al usuario una hora y lo guarda', () async {
      await container.read(currentPasswordLockoutProvider.future);

      expect(await lockout().record('msalas1985', _locked), isTrue);

      final until = DateTime(2026, 12, 8, 15, 47);
      expect(await lockOf('msalas1985'), until);
      expect(await lockOf('otro'), isNull);
      final saved = jsonDecode(
        storage.values[CurrentPasswordLockout.storageKey]!,
      ) as Map<String, dynamic>;
      expect(saved.keys, ['msalas1985']);
      expect(DateTime.parse(saved['msalas1985'] as String), until.toUtc());
    });

    test('record de otro fallo no bloquea', () async {
      expect(
        await lockout().record('msalas1985', const NetworkFailure()),
        isFalse,
      );
      expect(await lockOf('msalas1985'), isNull);
      expect(storage.values, isEmpty);
    });

    test('sin usuario reconoce el 429 pero no guarda nada', () async {
      expect(await lockout().record(null, _locked), isTrue);
      expect(storage.values, isEmpty);
    });

    test('sobrevive al cierre de la app', () async {
      await lockout().record('msalas1985', _locked);

      now = now.add(const Duration(minutes: 20));
      container = build();

      expect(await lockOf('msalas1985'), DateTime(2026, 12, 8, 15, 47));
    });

    test('al reabrir descarta los vencidos', () async {
      await lockout().record('msalas1985', _locked);

      now = now.add(const Duration(hours: 1, seconds: 1));
      container = build();

      expect(await lockOf('msalas1985'), isNull);
    });

    test('descarta y borra el bloqueo de una hora de v0.29.0', () async {
      storage.values[CurrentPasswordLockout.legacyStorageKey] = jsonEncode({
        'msalas1985': now
            .add(const Duration(minutes: 50))
            .toUtc()
            .toIso8601String(),
      });
      container = build();

      expect(await lockOf('msalas1985'), isNull);
      await pumpEventQueue();
      expect(storage.values, isEmpty);
    });

    test('lo guardado ilegible cuenta como sin bloqueo', () async {
      storage.values[CurrentPasswordLockout.storageKey] = 'no es json';
      container = build();

      expect(await lockOf('msalas1985'), isNull);
    });

    test('un almacen roto no impide bloquear en memoria', () async {
      container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(ThrowingSecureStorage()),
          currentPasswordClockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);

      await lockout().record('msalas1985', _locked);

      expect(await lockOf('msalas1985'), DateTime(2026, 12, 8, 15, 47));
    });

    test('expireIfDue quita el vencido aunque el timer no dispare', () async {
      await lockout().record('msalas1985', _locked);

      now = now.add(const Duration(hours: 2));
      await lockout().expireIfDue();

      expect(await lockOf('msalas1985'), isNull);
      expect(storage.values, isEmpty);
    });

    // `testWidgets`: el `Timer` del vencimiento avanza con `pump`.
    testWidgets('el timer lo quita al vencer', (tester) async {
      // Se mira el estado del notifier (`keepAlive`) y no el provider de
      // familia, cuya baja deja un timer de Riverpod pendiente.
      Map<String, DateTime>? locks() =>
          container.read(currentPasswordLockoutProvider).value;
      locks();
      await tester.pump();
      unawaited(lockout().record('msalas1985', _locked));
      await tester.pump();
      expect(locks(), contains('msalas1985'));

      now = now.add(const Duration(hours: 1));
      await tester.pump(const Duration(hours: 1));

      expect(locks(), isEmpty);
    });
  });
}
