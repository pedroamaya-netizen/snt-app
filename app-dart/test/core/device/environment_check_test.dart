import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';

class _MockRuntime extends Mock implements RuntimeEnvironmentService {}

class _FakePrompter implements EnvironmentPrompter {
  bool rootAnswer = true;
  Completer<void>? gate;
  final blocked = <EnvironmentBlocked>[];
  int rootCalls = 0;

  @override
  Future<void> showBlocked(EnvironmentBlocked verdict) async {
    blocked.add(verdict);
    await gate?.future;
  }

  @override
  Future<bool> confirmRoot() async {
    rootCalls++;
    await gate?.future;
    return rootAnswer;
  }
}

void main() {
  late _MockRuntime runtime;
  late _FakePrompter prompter;

  ProviderContainer build({bool isProd = false, bool withPrompter = true}) {
    final container = ProviderContainer(
      overrides: [
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        isProdBuildProvider.overrideWithValue(isProd),
        if (withPrompter)
          environmentPrompterProvider.overrideWithValue(prompter),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  void answer(Set<EnvironmentSignal> signals) =>
      when(() => runtime.environmentSignals()).thenAnswer((_) async => signals);

  setUp(() {
    runtime = _MockRuntime();
    prompter = _FakePrompter();
  });

  EnvironmentCheck notifierOf(ProviderContainer c) =>
      c.read(environmentCheckProvider.notifier);

  test('resolve con hooking bloquea y no llama al prompter', () {
    final c = build();
    notifierOf(c).resolve({EnvironmentSignal.hooking});
    expect(c.read(environmentCheckProvider).blocks, isTrue);
    expect(prompter.blocked, isEmpty);
    expect(prompter.rootCalls, 0);
  });

  test('con {} devuelve true sin leer el prompter', () async {
    answer({});
    final c = build(withPrompter: false);
    expect(await notifierOf(c).checkBeforeSensitive(), isTrue);
  });

  test('con hooking devuelve false y llama una vez a showBlocked', () async {
    answer({EnvironmentSignal.hooking});
    final c = build();
    expect(await notifierOf(c).checkBeforeSensitive(), isFalse);
    expect(prompter.blocked, [
      const EnvironmentBlocked(EnvironmentSignal.hooking),
    ]);
  });

  test('root aceptado: segunda llamada no vuelve a preguntar', () async {
    answer({EnvironmentSignal.root});
    final c = build();
    expect(await notifierOf(c).checkBeforeSensitive(), isTrue);
    expect(await notifierOf(c).checkBeforeSensitive(), isTrue);
    expect(prompter.rootCalls, 1);
  });

  test('root rechazado: vuelve a preguntar', () async {
    answer({EnvironmentSignal.root});
    prompter.rootAnswer = false;
    final c = build();
    expect(await notifierOf(c).checkBeforeSensitive(), isFalse);
    expect(await notifierOf(c).checkBeforeSensitive(), isFalse);
    expect(prompter.rootCalls, 2);
  });

  test('el bloqueo no baja aunque la senal desaparezca', () async {
    final c = build();
    answer({EnvironmentSignal.hooking});
    expect(await notifierOf(c).checkBeforeSensitive(), isFalse);
    answer({});
    expect(await notifierOf(c).checkBeforeSensitive(), isFalse);
    expect(prompter.blocked, hasLength(2));
  });

  test('senal tardia despues de un arranque limpio', () async {
    final c = build();
    notifierOf(c).resolve({});
    answer({EnvironmentSignal.hooking});
    expect(await notifierOf(c).checkBeforeSensitive(), isFalse);
    expect(c.read(environmentCheckProvider).blocks, isTrue);
  });

  test('emulador: solo bloquea en prod, con SEG-03', () async {
    answer({EnvironmentSignal.emulator});
    expect(await notifierOf(build()).checkBeforeSensitive(), isTrue);

    final prod = build(isProd: true);
    expect(await notifierOf(prod).checkBeforeSensitive(), isFalse);
    expect(prompter.blocked.single.code, 'SEG-03');
  });

  test('un servicio que lanza no bloquea', () async {
    when(() => runtime.environmentSignals()).thenThrow(StateError('boom'));
    expect(await notifierOf(build()).checkBeforeSensitive(), isTrue);
  });

  group('llamadas concurrentes', () {
    test('root: comparten la misma consulta y la misma respuesta', () async {
      answer({EnvironmentSignal.root});
      prompter
        ..rootAnswer = false
        ..gate = Completer<void>();
      final c = build();
      final first = notifierOf(c).checkBeforeSensitive();
      final second = notifierOf(c).checkBeforeSensitive();
      await Future<void>.delayed(Duration.zero);
      prompter.gate!.complete();
      expect(await first, isFalse);
      expect(await second, isFalse);
      expect(prompter.rootCalls, 1);
      verify(() => runtime.environmentSignals()).called(1);
    });

    test('hooking: showBlocked sale una sola vez', () async {
      answer({EnvironmentSignal.hooking});
      prompter.gate = Completer<void>();
      final c = build();
      final first = notifierOf(c).checkBeforeSensitive();
      final second = notifierOf(c).checkBeforeSensitive();
      await Future<void>.delayed(Duration.zero);
      prompter.gate!.complete();
      expect(await first, isFalse);
      expect(await second, isFalse);
      expect(prompter.blocked, hasLength(1));
    });

    test('una llamada posterior consulta de nuevo el servicio', () async {
      answer({});
      final c = build();
      expect(await notifierOf(c).checkBeforeSensitive(), isTrue);
      answer({EnvironmentSignal.hooking});
      expect(await notifierOf(c).checkBeforeSensitive(), isFalse);
      verify(() => runtime.environmentSignals()).called(2);
    });
  });

  group('allowsAutoPrompt', () {
    test('Clear es true', () {
      expect(
        const EnvironmentStatus(verdict: EnvironmentClear()).allowsAutoPrompt,
        isTrue,
      );
    });
    test('RootWarning sin aceptar es false', () {
      expect(
        const EnvironmentStatus(
          verdict: EnvironmentRootWarning(),
        ).allowsAutoPrompt,
        isFalse,
      );
    });
    test('RootWarning aceptado es true', () {
      expect(
        const EnvironmentStatus(
          verdict: EnvironmentRootWarning(),
          rootWarningAccepted: true,
        ).allowsAutoPrompt,
        isTrue,
      );
    });
    test('Blocked es false', () {
      expect(
        const EnvironmentStatus(
          verdict: EnvironmentBlocked(EnvironmentSignal.hooking),
        ).allowsAutoPrompt,
        isFalse,
      );
    });
  });
}
