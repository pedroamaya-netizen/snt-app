import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/config/flavor.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_signal.dart';

part 'environment_check.g.dart';

/// Mensaje de la operacion frenada por el entorno, para donde el llamador ya
/// tiene un hueco de error.
const environmentStoppedMessage = 'La operación no se completó.';

/// Veredicto del entorno mas lo que la persona ya acepto en esta ejecucion.
@immutable
final class EnvironmentStatus {
  /// Crea el estado.
  const EnvironmentStatus({
    required this.verdict,
    this.rootWarningAccepted = false,
  });

  /// Veredicto vigente. Un bloqueo no baja durante la ejecucion.
  final EnvironmentVerdict verdict;

  /// `true` si la persona ya acepto el aviso de root en esta ejecucion.
  final bool rootWarningAccepted;

  /// `true` si el entorno bloquea las operaciones sensibles.
  bool get blocks => verdict is EnvironmentBlocked;

  /// Lanzar la biometria sola: sin bloqueo y sin un aviso de root pendiente.
  bool get allowsAutoPrompt => switch (verdict) {
    EnvironmentClear() => true,
    EnvironmentRootWarning() => rootWarningAccepted,
    EnvironmentBlocked() => false,
  };

  /// Copia con los cambios indicados.
  EnvironmentStatus copyWith({
    EnvironmentVerdict? verdict,
    bool? rootWarningAccepted,
  }) => EnvironmentStatus(
    verdict: verdict ?? this.verdict,
    rootWarningAccepted: rootWarningAccepted ?? this.rootWarningAccepted,
  );

  @override
  bool operator ==(Object other) =>
      other is EnvironmentStatus &&
      other.verdict == verdict &&
      other.rootWarningAccepted == rootWarningAccepted;

  @override
  int get hashCode => Object.hash(verdict, rootWarningAccepted);
}

/// Muestra las hojas del entorno. Lo cablea `bootstrap`.
abstract interface class EnvironmentPrompter {
  /// Avisa que el entorno bloquea la operacion.
  Future<void> showBlocked(EnvironmentBlocked verdict);

  /// Pide confirmar el aviso de root. `true` es «Entendido, continuar».
  Future<bool> confirmRoot();
}

/// Quien muestra las hojas. Sin override lanza: solo se lee cuando hace falta
/// una hoja.
@Riverpod(keepAlive: true)
EnvironmentPrompter environmentPrompter(Ref ref) =>
    throw StateError('environmentPrompterProvider sin override');

/// `true` en el flavor prod, donde el emulador bloquea.
@Riverpod(keepAlive: true)
bool isProdBuild(Ref ref) => AppConfig.flavor == Flavor.prod;

/// Veredicto del entorno de ejecucion, pegajoso: un bloqueo no baja.
///
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.
@Riverpod(keepAlive: true)
class EnvironmentCheck extends _$EnvironmentCheck {
  @override
  EnvironmentStatus build() =>
      const EnvironmentStatus(verdict: EnvironmentClear());

  /// Registra las [signals] del arranque, sin mostrar hojas.
  void resolve(Set<EnvironmentSignal> signals) {
    final next = verdictFor(
      signals,
      isProd: ref.read(isProdBuildProvider),
    );
    state = state.copyWith(verdict: escalate(state.verdict, next));
  }

  /// Consulta el entorno antes de una operacion sensible.
  ///
  /// `true` si puede seguir. Con bloqueo muestra la hoja y devuelve `false`;
  /// con aviso de root sin aceptar pide confirmarlo.
  Future<bool> checkBeforeSensitive() {
    // Un doble toque comparte la misma consulta: no apila dos hojas.
    final running = _inFlight;
    if (running != null) return running;
    final check = _check();
    _inFlight = check;
    return check.whenComplete(() => _inFlight = null);
  }

  Future<bool>? _inFlight;

  Future<bool> _check() async {
    Set<EnvironmentSignal> signals;
    try {
      signals = await ref
          .read(runtimeEnvironmentServiceProvider)
          .environmentSignals();
    } on Object {
      // Un fallo nunca bloquea.
      signals = const {};
    }
    resolve(signals);

    final verdict = state.verdict;
    if (verdict is EnvironmentBlocked) {
      await ref.read(environmentPrompterProvider).showBlocked(verdict);
      return false;
    }
    if (verdict is EnvironmentRootWarning && !state.rootWarningAccepted) {
      final accepted = await ref
          .read(environmentPrompterProvider)
          .confirmRoot();
      if (!accepted) return false;
      state = state.copyWith(rootWarningAccepted: true);
    }
    return true;
  }
}
