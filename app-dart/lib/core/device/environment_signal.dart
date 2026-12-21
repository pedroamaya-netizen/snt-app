import 'package:flutter/foundation.dart';

/// Senal de entorno inseguro que reporta la capa nativa.
enum EnvironmentSignal {
  /// Root o jailbreak.
  root,

  /// Herramienta de inyeccion o hooking en el proceso.
  hooking,

  /// Depurador adjunto al proceso.
  debugger,

  /// Emulador o simulador.
  emulator,
}

/// Convierte la respuesta cruda del canal en un conjunto de senales.
///
/// Si la respuesta no es una lista se ignora, y de una lista solo cuentan los
/// textos que coinciden con un nombre conocido: una respuesta rara nunca
/// produce una senal, asi que un fallo no bloquea.
Set<EnvironmentSignal> parseEnvironmentSignals(Object? raw) {
  if (raw is! List) return const {};
  return {
    for (final item in raw)
      for (final signal in EnvironmentSignal.values)
        if (item == signal.name) signal,
  };
}

/// Decision que se toma con las senales de un instante.
@immutable
sealed class EnvironmentVerdict {
  /// Crea un veredicto.
  const EnvironmentVerdict();
}

/// Sin senales que bloqueen ni avisen.
final class EnvironmentClear extends EnvironmentVerdict {
  /// Crea el veredicto limpio.
  const EnvironmentClear();

  @override
  bool operator ==(Object other) => other is EnvironmentClear;

  @override
  int get hashCode => (EnvironmentClear).hashCode;

  @override
  String toString() => 'EnvironmentClear()';
}

/// Telefono con root o jailbreak: se avisa, nunca se bloquea.
final class EnvironmentRootWarning extends EnvironmentVerdict {
  /// Crea el veredicto de aviso de root.
  const EnvironmentRootWarning();

  @override
  bool operator ==(Object other) => other is EnvironmentRootWarning;

  @override
  int get hashCode => (EnvironmentRootWarning).hashCode;

  @override
  String toString() => 'EnvironmentRootWarning()';
}

/// Entorno que bloquea la operacion por [signal].
final class EnvironmentBlocked extends EnvironmentVerdict {
  /// Crea un bloqueo por [signal].
  const EnvironmentBlocked(this.signal);

  /// Senal que motiva el bloqueo.
  final EnvironmentSignal signal;

  /// Codigo que se muestra al usuario para soporte.
  String get code => switch (signal) {
    EnvironmentSignal.hooking => 'SEG-01',
    EnvironmentSignal.debugger => 'SEG-02',
    EnvironmentSignal.emulator => 'SEG-03',
    // root nunca bloquea; no deberia llegar aqui.
    EnvironmentSignal.root => 'SEG-00',
  };

  @override
  bool operator ==(Object other) =>
      other is EnvironmentBlocked && other.signal == signal;

  @override
  int get hashCode => Object.hash(EnvironmentBlocked, signal);

  @override
  String toString() => 'EnvironmentBlocked($signal)';
}

/// Aplica la politica a las [signals] y devuelve el veredicto.
///
/// Orden de bloqueo: hooking, depurador, emulador. El depurador solo bloquea
/// fuera de debug ([debugBuild]) y el emulador solo en el flavor prod
/// ([isProd]). El root solo avisa.
EnvironmentVerdict verdictFor(
  Set<EnvironmentSignal> signals, {
  required bool isProd,
  bool debugBuild = kDebugMode,
}) {
  if (signals.contains(EnvironmentSignal.hooking)) {
    return const EnvironmentBlocked(EnvironmentSignal.hooking);
  }
  if (!debugBuild && signals.contains(EnvironmentSignal.debugger)) {
    return const EnvironmentBlocked(EnvironmentSignal.debugger);
  }
  if (isProd && signals.contains(EnvironmentSignal.emulator)) {
    return const EnvironmentBlocked(EnvironmentSignal.emulator);
  }
  if (signals.contains(EnvironmentSignal.root)) {
    return const EnvironmentRootWarning();
  }
  return const EnvironmentClear();
}

/// Un bloqueo registrado no baja durante la ejecucion.
///
/// Devuelve [previous] si ya bloquea; si no, [next].
EnvironmentVerdict escalate(
  EnvironmentVerdict previous,
  EnvironmentVerdict next,
) => previous is EnvironmentBlocked ? previous : next;
