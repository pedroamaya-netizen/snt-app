import 'package:flutter/widgets.dart';

/// Resultado de la fe de vida, con los estados que devuelve el SDK de
/// Apacuana al validar la sesion (`validateFaceLiveness`).
enum LivenessOutcome {
  /// Apacuana verifico la fe de vida (200 `verified`). La solicitud pasa a la
  /// revision del operador del ente certificador.
  verified,

  /// La captura no supero la verificacion (403 `rejected`). Se puede repetir.
  rejected,

  /// La sesion vencio antes de capturar (408 `expired`). Se puede repetir.
  expired,

  /// La persona cerro la captura.
  canceled,

  /// No se pudo hablar con Apacuana o la camara fallo. Se puede repetir.
  failed,

  /// Esta version de la app no trae la fe de vida (sin SDK ni simulacion).
  unavailable,
}

/// Resultado de `FaceLivenessLauncher.start`, con el texto para la persona
/// cuando hace falta.
@immutable
class LivenessResult {
  /// Crea el resultado.
  const LivenessResult(this.outcome, {this.message});

  /// Que paso.
  final LivenessOutcome outcome;

  /// Detalle para mostrar, si lo hay.
  final String? message;
}

/// Abre la fe de vida de Apacuana para el registro .
///
/// Es la costura donde va el SDK de Apacuana (`startLivenessCheck`): hoy la
/// implementa la simulacion (`liveness_simulated/`), que se borra cuando
/// llegue el SDK. Recibe un `BuildContext` porque, igual que el SDK, presenta
/// su propia pantalla de captura.
abstract interface class FaceLivenessLauncher {
  /// `true` si la fe de vida se toma ANTES de enviar el alta (la local de la
  /// DEMO, cuya foto se descarta); `false` si va despues, con el
  /// `customerId` del alta (SDK de Apacuana y simulacion).
  bool get capturesBeforeSubmit;

  /// `false` si esta version no trae fe de vida: la solicitud no tiene ese
  /// paso (2 pasos en vez de 3).
  bool get isAvailable;

  /// Captura y valida la fe de vida.
  Future<LivenessResult> start(
    BuildContext context, {
    required String customerId,
  });
}

/// Sin fe de vida en esta version: ni SDK ni simulacion.
class UnavailableFaceLivenessLauncher implements FaceLivenessLauncher {
  /// Crea el lanzador.
  const UnavailableFaceLivenessLauncher();

  @override
  bool get capturesBeforeSubmit => false;

  @override
  bool get isAvailable => false;

  @override
  Future<LivenessResult> start(
    BuildContext context, {
    required String customerId,
  }) async => const LivenessResult(LivenessOutcome.unavailable);
}
