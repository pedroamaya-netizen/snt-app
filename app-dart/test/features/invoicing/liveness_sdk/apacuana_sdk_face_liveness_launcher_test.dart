import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/liveness_sdk/apacuana_sdk_face_liveness_launcher.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

void main() {
  group('livenessResultFromSdk', () {
    test('success del SDK es biometría verificada', () {
      final r = livenessResultFromSdk({
        'success': true,
        'data': <String, dynamic>{},
      });

      expect(r.outcome, LivenessOutcome.verified);
    });

    test('cerrar la captura es cancelada', () {
      expect(livenessResultFromSdk(null).outcome, LivenessOutcome.canceled);
      expect(
        livenessResultFromSdk({
          'success': false,
          'code': 'LIVENESS_CANCELLED',
          'message': 'Liveness cancelled by user',
        }).outcome,
        LivenessOutcome.canceled,
      );
    });

    test('un timeout de la sesion es vencida y se puede repetir', () {
      final r = livenessResultFromSdk({
        'success': false,
        'code': 'LIVENESS_TIMEOUT',
        'message': 'Tiempo agotado',
      });

      expect(r.outcome, LivenessOutcome.expired);
      expect(r.message, 'Tiempo agotado');
    });

    test('cualquier otro error es rechazada con un mensaje', () {
      expect(
        livenessResultFromSdk({'success': false, 'code': 'LIVENESS_ERROR'}),
        isA<LivenessResult>()
            .having((r) => r.outcome, 'outcome', LivenessOutcome.rejected)
            .having((r) => r.message, 'message', isNotEmpty),
      );
    });
  });

  test('la biometría del SDK va despues del alta y esta disponible', () {
    final launcher = ApacuanaSdkFaceLivenessLauncher(
      secretKey: () async => 'secreto-de-prueba',
    );

    expect(launcher.capturesBeforeSubmit, isFalse);
    expect(launcher.isAvailable, isTrue);
  });
}
