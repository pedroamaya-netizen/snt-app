import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/app_update/update_gate.dart';
import 'package:seniat/core/app_update/update_policy.dart';
import 'package:seniat/core/app_update/update_policy_source.dart';

import '../../support/fake_update_policy_source.dart';

void main() {
  final storeUrl = Uri.parse('https://play.google.com/store/apps/details');
  final blocking = UpdatePolicy(minimumBuild: 40, updateUrl: storeUrl);

  UpdateGate gate(
    FakeUpdatePolicySource source, {
    Future<int?> Function()? installedBuild,
  }) {
    final gate = UpdateGate(
      source,
      installedBuild: installedBuild ?? () async => 37,
    );
    addTearDown(gate.dispose);
    return gate;
  }

  group('UpdatePolicy.blocks', () {
    test('bloquea un build menor al minimo y deja pasar el igual', () {
      const policy = UpdatePolicy(minimumBuild: 40);

      expect(policy.blocks(39), isTrue);
      expect(policy.blocks(40), isFalse);
      expect(policy.blocks(41), isFalse);
    });

    test('sin build conocido no bloquea', () {
      expect(const UpdatePolicy(minimumBuild: 40).blocks(null), isFalse);
    });

    test('sin minimo no bloquea nada', () {
      expect(UpdatePolicy.none.blocks(1), isFalse);
    });
  });

  group('UpdateGate', () {
    test('arranca sin bloquear', () {
      expect(gate(FakeUpdatePolicySource()).updateRequired, isFalse);
    });

    test('restore aplica la copia del telefono y avisa', () async {
      final subject = gate(FakeUpdatePolicySource(cachedPolicy: blocking));
      var notified = 0;
      subject.addListener(() => notified++);

      await subject.restore();

      expect(subject.updateRequired, isTrue);
      expect(subject.updateUrl, storeUrl);
      expect(notified, 1);
    });

    test('refresh aplica lo de la consola', () async {
      final subject = gate(FakeUpdatePolicySource(remotePolicy: blocking));

      await subject.refresh();

      expect(subject.updateRequired, isTrue);
    });

    test('la pagina solo se expone mientras bloquea', () async {
      final subject = gate(
        FakeUpdatePolicySource(
          cachedPolicy: UpdatePolicy(minimumBuild: 10, updateUrl: storeUrl),
        ),
      );

      await subject.restore();

      expect(subject.updateRequired, isFalse);
      expect(subject.updateUrl, isNull);
    });

    test('si la consola falla, conserva lo que sabia', () async {
      final source = FakeUpdatePolicySource(cachedPolicy: blocking)
        ..fetchError = Exception('sin red');
      final subject = gate(source);
      await subject.restore();

      await subject.refresh();

      expect(subject.updateRequired, isTrue, reason: 'no desbloquea');
    });

    test('si no se puede leer el build, no bloquea', () async {
      final subject = gate(
        FakeUpdatePolicySource(cachedPolicy: blocking),
        installedBuild: () async => throw StateError('sin plugin'),
      );

      await subject.restore();

      expect(subject.updateRequired, isFalse);
    });

    test('una politica que no cambia el resultado no avisa', () async {
      final source = FakeUpdatePolicySource(
        cachedPolicy: blocking,
        remotePolicy: blocking,
      );
      final subject = gate(source);
      await subject.restore();
      var notified = 0;
      subject.addListener(() => notified++);

      await subject.refresh();

      expect(notified, 0);
    });

    test('dos refresh a la vez comparten la descarga', () async {
      final source = FakeUpdatePolicySource(remotePolicy: blocking)
        ..fetchGate = Completer<void>();
      final subject = gate(source);

      final first = subject.refresh();
      final second = subject.refresh();
      source.fetchGate!.complete();
      await Future.wait([first, second]);

      expect(source.fetches, 1);
      expect(subject.updateRequired, isTrue);
    });

    testWidgets('restore no espera mas que su tope', (tester) async {
      final subject = UpdateGate(
        _HangingSource(),
        installedBuild: () async => 37,
      );
      addTearDown(subject.dispose);
      var done = false;
      unawaited(subject.restore().then((_) => done = true));

      await tester.pump(UpdateGate.restoreTimeout + const Duration(seconds: 1));

      expect(done, isTrue);
      expect(subject.updateRequired, isFalse);
    });
  });
}

/// Fuente cuya copia del telefono nunca responde.
class _HangingSource implements UpdatePolicySource {
  @override
  Future<UpdatePolicy> cached() => Completer<UpdatePolicy>().future;

  @override
  Future<UpdatePolicy> fetch() => Completer<UpdatePolicy>().future;
}
