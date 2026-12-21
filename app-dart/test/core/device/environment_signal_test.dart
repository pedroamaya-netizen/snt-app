import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/environment_signal.dart';

void main() {
  const root = EnvironmentSignal.root;
  const hooking = EnvironmentSignal.hooking;
  const debugger = EnvironmentSignal.debugger;
  const emulator = EnvironmentSignal.emulator;

  group('verdictFor', () {
    final cases =
        <
          ({
            Set<EnvironmentSignal> signals,
            bool isProd,
            bool debugBuild,
            EnvironmentVerdict expected,
          })
        >[
          (
            signals: {},
            isProd: false,
            debugBuild: false,
            expected: const EnvironmentClear(),
          ),
          (
            signals: {root},
            isProd: false,
            debugBuild: false,
            expected: const EnvironmentRootWarning(),
          ),
          (
            signals: {hooking},
            isProd: false,
            debugBuild: false,
            expected: const EnvironmentBlocked(hooking),
          ),
          (
            signals: {debugger},
            isProd: false,
            debugBuild: false,
            expected: const EnvironmentBlocked(debugger),
          ),
          (
            signals: {debugger},
            isProd: false,
            debugBuild: true,
            expected: const EnvironmentClear(),
          ),
          (
            signals: {emulator},
            isProd: false,
            debugBuild: false,
            expected: const EnvironmentClear(),
          ),
          (
            signals: {emulator},
            isProd: true,
            debugBuild: false,
            expected: const EnvironmentBlocked(emulator),
          ),
          (
            signals: {root, emulator},
            isProd: true,
            debugBuild: false,
            expected: const EnvironmentBlocked(emulator),
          ),
          (
            signals: {root, hooking, debugger, emulator},
            isProd: true,
            debugBuild: false,
            expected: const EnvironmentBlocked(hooking),
          ),
          (
            signals: {debugger, emulator},
            isProd: true,
            debugBuild: false,
            expected: const EnvironmentBlocked(debugger),
          ),
          (
            signals: {root, debugger},
            isProd: false,
            debugBuild: true,
            expected: const EnvironmentRootWarning(),
          ),
        ];

    for (final c in cases) {
      test(
        '${c.signals} prod=${c.isProd} debug=${c.debugBuild} '
        '-> ${c.expected}',
        () {
          expect(
            verdictFor(
              c.signals,
              isProd: c.isProd,
              debugBuild: c.debugBuild,
            ),
            c.expected,
          );
        },
      );
    }
  });

  test('cada bloqueo lleva su codigo', () {
    expect(const EnvironmentBlocked(hooking).code, 'SEG-01');
    expect(const EnvironmentBlocked(debugger).code, 'SEG-02');
    expect(const EnvironmentBlocked(emulator).code, 'SEG-03');
  });

  group('escalate', () {
    test('un bloqueo no baja', () {
      expect(
        escalate(const EnvironmentBlocked(hooking), const EnvironmentClear()),
        const EnvironmentBlocked(hooking),
      );
    });

    test('el primer bloqueo se conserva', () {
      expect(
        escalate(
          const EnvironmentBlocked(emulator),
          const EnvironmentBlocked(hooking),
        ),
        const EnvironmentBlocked(emulator),
      );
    });

    test('un aviso sube a bloqueo', () {
      expect(
        escalate(
          const EnvironmentRootWarning(),
          const EnvironmentBlocked(debugger),
        ),
        const EnvironmentBlocked(debugger),
      );
    });

    test('limpio sube a aviso', () {
      expect(
        escalate(const EnvironmentClear(), const EnvironmentRootWarning()),
        const EnvironmentRootWarning(),
      );
    });
  });

  group('parseEnvironmentSignals', () {
    test('mapea los nombres conocidos', () {
      expect(parseEnvironmentSignals(['root', 'hooking']), {root, hooking});
    });

    test('ignora textos desconocidos y tipos raros', () {
      expect(parseEnvironmentSignals(['root', 'magisk', 7]), {root});
    });

    test('lo que no es lista es vacio', () {
      expect(parseEnvironmentSignals(null), isEmpty);
      expect(parseEnvironmentSignals('root'), isEmpty);
      expect(parseEnvironmentSignals({'a': 1}), isEmpty);
    });
  });
}
