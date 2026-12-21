// Fe de vida SIMULADA de Apacuana (temporal). Todo `liveness_simulated/` se
// borra cuando llegue el SDK de Apacuana: ver docs/features/invoicing.md.

/// Lo que vio el detector de rostros en un cuadro de la camara.
class FaceObservation {
  /// Crea la observacion.
  const FaceObservation({
    required this.faces,
    this.leftEyeOpen,
    this.rightEyeOpen,
    this.yaw,
    this.widthRatio,
  });

  /// Rostros en el cuadro.
  final int faces;

  /// Probabilidad (0 a 1) de que el ojo izquierdo este abierto.
  final double? leftEyeOpen;

  /// Probabilidad (0 a 1) de que el ojo derecho este abierto.
  final double? rightEyeOpen;

  /// Giro de la cabeza a los lados, en grados (0 = de frente).
  final double? yaw;

  /// Ancho del rostro sobre el ancho del cuadro: que tan cerca esta.
  final double? widthRatio;
}

/// Los retos de la fe de vida, con el codigo que recibe Apacuana.
enum LivenessChallenge {
  /// Mirar de frente, quieto.
  front('FRENTE'),

  /// Parpadear.
  blink('PARPADEO'),

  /// Girar la cabeza hacia un lado.
  turn('GIRO');

  const LivenessChallenge(this.code);

  /// Codigo del reto en el envio a Apacuana.
  final String code;
}

/// Resultado de un reto, tal como se envia.
class ChallengeResult {
  /// Crea el resultado.
  const ChallengeResult({
    required this.challenge,
    required this.passed,
    required this.elapsed,
  });

  /// El reto.
  final LivenessChallenge challenge;

  /// `true` si se supero.
  final bool passed;

  /// Lo que tardo.
  final Duration elapsed;

  /// Forma del envio: `{reto, superado, ms}`.
  Map<String, Object> toJson() => {
    'reto': challenge.code,
    'superado': passed,
    'ms': elapsed.inMilliseconds,
  };
}

/// Que decirle a la persona ahora.
enum LivenessHint {
  /// No se ve ningun rostro.
  noFace,

  /// Hay mas de una persona.
  manyFaces,

  /// El rostro esta lejos.
  tooFar,

  /// Mirar de frente.
  lookAhead,

  /// Quedarse quieto mirando de frente.
  holdStill,

  /// Parpadear.
  blink,

  /// Girar la cabeza.
  turn,

  /// Listo.
  done,
}

/// Resultado de observar un cuadro.
class TrackerStep {
  /// Crea el paso.
  const TrackerStep(this.hint, {this.completed});

  /// Indicacion a mostrar.
  final LivenessHint hint;

  /// El reto que se acaba de superar con este cuadro, si alguno: ese cuadro
  /// es una de las fotos que se envian.
  final LivenessChallenge? completed;
}

/// Sigue los retos en orden a partir de lo que ve el detector.
///
/// Dart puro y con el reloj inyectado: se prueba sin camara.
class ChallengeTracker {
  /// Crea el seguidor.
  ChallengeTracker({
    this.holdFront = const Duration(milliseconds: 600),
    this.minFaceRatio = 0.28,
  });

  /// Cuanto hay que sostener la mirada de frente.
  final Duration holdFront;

  /// Ancho minimo del rostro sobre el del cuadro.
  final double minFaceRatio;

  static const double _frontYaw = 12;
  static const double _turnYaw = 25;
  static const double _closed = 0.25;
  static const double _open = 0.6;

  final List<ChallengeResult> _results = [];
  int _index = 0;
  DateTime? _challengeStart;
  DateTime? _holdingSince;
  bool _sawClosedEyes = false;

  /// El reto en curso, o `null` si ya terminaron.
  LivenessChallenge? get current => _index < LivenessChallenge.values.length
      ? LivenessChallenge.values[_index]
      : null;

  /// `true` cuando no quedan retos.
  bool get finished => current == null;

  /// Resultados hasta ahora, en orden.
  List<ChallengeResult> get results => List.unmodifiable(_results);

  /// Procesa un cuadro observado en [now].
  TrackerStep observe(FaceObservation o, DateTime now) {
    final challenge = current;
    if (challenge == null) return const TrackerStep(LivenessHint.done);
    _challengeStart ??= now;

    if (o.faces == 0) return _lost(LivenessHint.noFace);
    if (o.faces > 1) return _lost(LivenessHint.manyFaces);
    if ((o.widthRatio ?? 1) < minFaceRatio) return _lost(LivenessHint.tooFar);

    final yaw = (o.yaw ?? 0).abs();
    final left = o.leftEyeOpen;
    final right = o.rightEyeOpen;
    final eyesOpen = (left ?? 1) > _open && (right ?? 1) > _open;

    switch (challenge) {
      case LivenessChallenge.front:
        if (yaw > _frontYaw || !eyesOpen) {
          _holdingSince = null;
          return const TrackerStep(LivenessHint.lookAhead);
        }
        _holdingSince ??= now;
        if (now.difference(_holdingSince!) < holdFront) {
          return const TrackerStep(LivenessHint.holdStill);
        }
        return _pass(challenge, now);
      case LivenessChallenge.blink:
        final closed =
            left != null && right != null && left < _closed && right < _closed;
        if (closed) _sawClosedEyes = true;
        // El cuadro que se envia es el de los ojos ya abiertos otra vez.
        if (_sawClosedEyes && eyesOpen) return _pass(challenge, now);
        return const TrackerStep(LivenessHint.blink);
      case LivenessChallenge.turn:
        if (yaw >= _turnYaw) return _pass(challenge, now);
        return const TrackerStep(LivenessHint.turn);
    }
  }

  /// Se acabo el tiempo: el reto en curso y los que faltan quedan sin
  /// superar. Apacuana rechaza una fe de vida asi.
  void expire(DateTime now) {
    while (current != null) {
      _results.add(
        ChallengeResult(
          challenge: current!,
          passed: false,
          elapsed: now.difference(_challengeStart ?? now),
        ),
      );
      _index++;
      _challengeStart = now;
    }
  }

  TrackerStep _lost(LivenessHint hint) {
    _holdingSince = null;
    return TrackerStep(hint);
  }

  TrackerStep _pass(LivenessChallenge challenge, DateTime now) {
    _results.add(
      ChallengeResult(
        challenge: challenge,
        passed: true,
        elapsed: now.difference(_challengeStart ?? now),
      ),
    );
    _index++;
    _challengeStart = now;
    _holdingSince = null;
    _sawClosedEyes = false;
    return TrackerStep(
      finished ? LivenessHint.done : _hintFor(current!),
      completed: challenge,
    );
  }

  static LivenessHint _hintFor(LivenessChallenge c) => switch (c) {
    LivenessChallenge.front => LivenessHint.lookAhead,
    LivenessChallenge.blink => LivenessHint.blink,
    LivenessChallenge.turn => LivenessHint.turn,
  };
}
