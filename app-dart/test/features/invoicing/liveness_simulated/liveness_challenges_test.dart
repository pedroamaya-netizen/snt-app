import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/liveness_simulated/domain/liveness_challenges.dart';

const _front = FaceObservation(
  faces: 1,
  leftEyeOpen: 0.95,
  rightEyeOpen: 0.93,
  yaw: 2,
  widthRatio: 0.45,
);
const _closed = FaceObservation(
  faces: 1,
  leftEyeOpen: 0.05,
  rightEyeOpen: 0.1,
  yaw: 3,
  widthRatio: 0.45,
);
const _turned = FaceObservation(
  faces: 1,
  leftEyeOpen: 0.9,
  rightEyeOpen: 0.9,
  yaw: -31,
  widthRatio: 0.42,
);

void main() {
  final t0 = DateTime(2026, 11, 13, 12);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  test('los tres retos en orden, cada uno con su cuadro', () {
    final t = ChallengeTracker();
    expect(t.current, LivenessChallenge.front);

    expect(t.observe(_front, at(0)).hint, LivenessHint.holdStill);
    final front = t.observe(_front, at(700));
    expect(front.completed, LivenessChallenge.front);
    expect(front.hint, LivenessHint.blink);

    expect(t.observe(_front, at(800)).completed, isNull, reason: 'sin cerrar');
    expect(t.observe(_closed, at(900)).hint, LivenessHint.blink);
    expect(t.observe(_front, at(1000)).completed, LivenessChallenge.blink);

    expect(t.observe(_front, at(1100)).hint, LivenessHint.turn);
    final turn = t.observe(_turned, at(1500));
    expect(turn.completed, LivenessChallenge.turn);
    expect(turn.hint, LivenessHint.done);

    expect(t.finished, isTrue);
    expect(t.results.map((r) => r.passed), [true, true, true]);
    expect(t.results.map((r) => r.toJson()['reto']), [
      'FRENTE',
      'PARPADEO',
      'GIRO',
    ]);
  });

  test('perder el rostro reinicia la mirada de frente', () {
    final t = ChallengeTracker()..observe(_front, at(0));
    expect(
      t.observe(const FaceObservation(faces: 0), at(400)).hint,
      LivenessHint.noFace,
    );
    expect(t.observe(_front, at(700)).completed, isNull);
    expect(t.observe(_front, at(1400)).completed, LivenessChallenge.front);
  });

  test('dos personas o un rostro lejano no cuentan', () {
    final t = ChallengeTracker();
    expect(
      t.observe(const FaceObservation(faces: 2), at(0)).hint,
      LivenessHint.manyFaces,
    );
    expect(
      t
          .observe(
            const FaceObservation(faces: 1, yaw: 0, widthRatio: 0.1),
            at(10),
          )
          .hint,
      LivenessHint.tooFar,
    );
    expect(t.observe(_turned, at(20)).hint, LivenessHint.lookAhead);
  });

  test('al vencer el tiempo, lo que falta queda sin superar', () {
    final t = ChallengeTracker()
      ..observe(_front, at(0))
      ..observe(_front, at(700))
      ..expire(at(40000));
    expect(t.finished, isTrue);
    expect(t.results.map((r) => r.passed), [true, false, false]);
  });
}
