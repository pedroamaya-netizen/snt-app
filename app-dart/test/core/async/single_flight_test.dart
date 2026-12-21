import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/async/single_flight.dart';

void main() {
  group('SingleFlight', () {
    test('ignora las llamadas mientras una accion esta en curso', () async {
      final flight = SingleFlight();
      final gate = Completer<void>();
      var calls = 0;
      Future<void> action() async {
        calls++;
        await gate.future;
      }

      final first = flight.run(action);
      final second = flight.run(action);
      expect(calls, 1);
      expect(flight.isRunning, isTrue);

      gate.complete();
      await Future.wait([first, second]);
      expect(calls, 1);
      expect(flight.isRunning, isFalse);
    });

    test('queda libre al terminar y corre la siguiente', () async {
      final flight = SingleFlight();
      var calls = 0;
      await flight.run(() async => calls++);
      await flight.run(() async => calls++);
      expect(calls, 2);
    });

    test('queda libre aunque la accion falle', () async {
      final flight = SingleFlight();
      await expectLater(
        flight.run(() async => throw StateError('falla')),
        throwsStateError,
      );
      expect(flight.isRunning, isFalse);
      var ran = false;
      await flight.run(() async => ran = true);
      expect(ran, isTrue);
    });

    test('un error sincrono tambien libera', () async {
      final flight = SingleFlight();
      await expectLater(
        flight.run(() => throw StateError('falla')),
        throwsStateError,
      );
      expect(flight.isRunning, isFalse);
    });
  });
}
