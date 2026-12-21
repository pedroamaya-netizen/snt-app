import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';

void main() {
  group('SignInLockout', () {
    late ProviderContainer container;
    late DateTime now;

    setUp(() {
      now = DateTime(2026, 11, 25, 10, 15, 40);
      container = ProviderContainer(
        overrides: [signInClockProvider.overrideWithValue(() => now)],
      );
      addTearDown(container.dispose);
    });

    SignInLock? lock() => container.read(signInLockoutProvider);
    SignInLockout lockout() => container.read(signInLockoutProvider.notifier);

    test('arranca sin bloqueo', () {
      expect(lock(), isNull);
      expect(lockout().isLocked('exicol'), isFalse);
    });

    test('lock guarda el usuario y el fin = ahora + retryAfter', () {
      lockout().lock('exicol', const Duration(minutes: 5));

      expect(lock()!.username, 'exicol');
      expect(lock()!.until, DateTime(2026, 11, 25, 10, 20, 40));
      expect(lock()!.remaining(now), const Duration(minutes: 5));
    });

    test('isLocked distingue mayusculas, como el backend', () {
      lockout().lock('exicol', const Duration(minutes: 5));

      expect(lockout().isLocked('exicol'), isTrue);
      expect(lockout().isLocked('EXICOL'), isFalse);
      expect(lock()!.isFor('exicol'), isTrue);
      expect(lock()!.isFor('EXICOL'), isFalse);
    });

    // `testWidgets` y no `test`: corre en una zona con reloj falso, y el
    // `Timer` del bloqueo avanza con `pump`.
    testWidgets('el estado vuelve a null al vencer el timer', (tester) async {
      lockout().lock('exicol', const Duration(minutes: 5));

      await tester.pump(const Duration(minutes: 4, seconds: 59));
      expect(lock(), isNotNull);

      await tester.pump(const Duration(seconds: 1));
      expect(lock(), isNull);
    });

    test('remaining usa la hora de fin, no los ticks del timer', () {
      lockout().lock('exicol', const Duration(minutes: 5));

      // La app estuvo en segundo plano: el reloj avanzo y ningun timer corrio.
      now = now.add(const Duration(minutes: 4));

      expect(lock()!.remaining(now), const Duration(minutes: 1));
    });

    test('remaining nunca es negativo', () {
      lockout().lock('exicol', const Duration(minutes: 5));

      now = now.add(const Duration(minutes: 7));

      expect(lock()!.remaining(now), Duration.zero);
    });

    test('isLocked es false si el reloj paso el fin aunque el timer no haya '
        'corrido', () {
      lockout().lock('exicol', const Duration(minutes: 5));

      now = now.add(const Duration(minutes: 5));

      expect(lockout().isLocked('exicol'), isFalse);
    });

    testWidgets('un lock nuevo reemplaza al anterior y reinicia el timer', (
      tester,
    ) async {
      lockout().lock('exicol', const Duration(minutes: 1));
      lockout().lock('jperez', const Duration(minutes: 5));

      expect(lock()!.username, 'jperez');

      await tester.pump(const Duration(minutes: 2));
      expect(lock()!.username, 'jperez', reason: 'el timer viejo no lo borra');

      await tester.pump(const Duration(minutes: 3));
      expect(lock(), isNull);
    });

    testWidgets('expireIfDue quita un bloqueo vencido aunque el timer no haya '
        'corrido', (tester) async {
      lockout().lock('exicol', const Duration(minutes: 5));

      now = now.add(const Duration(minutes: 4));
      lockout().expireIfDue();
      expect(lock(), isNotNull, reason: 'todavia faltaba un minuto');

      // El telefono durmio: el reloj paso el fin y el timer no disparo.
      now = now.add(const Duration(minutes: 1));
      lockout().expireIfDue();
      expect(lock(), isNull);

      // El timer quedo cancelado: no hay nada pendiente.
      await tester.pump(const Duration(minutes: 5));
      expect(lock(), isNull);
    });

    testWidgets('clear quita el bloqueo y cancela el timer', (tester) async {
      lockout().lock('exicol', const Duration(minutes: 5));

      lockout().clear();
      expect(lock(), isNull);

      // Un lock posterior no lo borra el timer cancelado.
      await tester.pump(const Duration(minutes: 3));
      lockout().lock('exicol', const Duration(minutes: 5));
      await tester.pump(const Duration(minutes: 3));
      expect(lock(), isNotNull);

      // Sin esto el timer queda pendiente al terminar el test.
      lockout().clear();
    });
  });
}
