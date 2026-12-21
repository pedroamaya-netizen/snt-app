import 'dart:async';

import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';

/// Servicio de entorno en memoria. [signals] se puede cambiar entre
/// consultas: asi se simula una herramienta que aparece tarde.
class FakeRuntimeEnvironment implements RuntimeEnvironmentService {
  /// Crea el servicio con las [signals] de la primera consulta.
  FakeRuntimeEnvironment([this.signals = const {}]);

  /// Lo que responde la proxima consulta.
  Set<EnvironmentSignal> signals;

  /// Cuantas veces se consulto el entorno.
  int calls = 0;

  /// Si no es nulo, cada consulta espera a que se complete: simula la vuelta
  /// al lado nativo.
  Completer<void>? gate;

  @override
  Future<bool> isEmulator() async => false;

  @override
  Future<AppSignatureStatus> signatureStatus() async =>
      AppSignatureStatus.official;

  @override
  Future<Set<EnvironmentSignal>> environmentSignals() async {
    calls++;
    await gate?.future;
    return signals;
  }
}

/// Prompter que anota las hojas pedidas sin mostrar nada.
class FakeEnvironmentPrompter implements EnvironmentPrompter {
  /// Respuesta al aviso de root. `false` es «Cancelar».
  bool rootAnswer = false;

  /// Bloqueos que se pidieron mostrar.
  final blocked = <EnvironmentBlocked>[];

  /// Cuantas veces se pidio confirmar el aviso de root.
  int rootCalls = 0;

  @override
  Future<void> showBlocked(EnvironmentBlocked verdict) async {
    blocked.add(verdict);
  }

  @override
  Future<bool> confirmRoot() async {
    rootCalls++;
    return rootAnswer;
  }
}
