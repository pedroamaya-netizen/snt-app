import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';

/// El contador de pasos es lo que estaba roto en el diseno original: unas
/// pantallas decian "de 10" y otras "de 9" porque cada maqueta escribia su
/// propio texto. Estos tests fijan la propiedad que lo arregla — el numero y el
/// total se **derivan**, no se escriben — para que un cambio futuro que los
/// vuelva a separar rompa aca y no en una captura de pantalla.
void main() {
  group('OnboardingStep', () {
    test('numera de 1 a la cantidad de pasos, sin huecos ni repetidos', () {
      final numbers = OnboardingStep.values.map((s) => s.number).toList();

      expect(
        numbers,
        List.generate(OnboardingStep.values.length, (i) => i + 1),
      );
    });

    test('el total coincide con la cantidad de variantes', () {
      expect(OnboardingStep.total, OnboardingStep.values.length);
      expect(OnboardingStep.total, 9);
    });

    test('ningun paso puede anunciar un total distinto al de los demas', () {
      final totales = OnboardingStep.values
          .map((s) => s.progressLabel.split(' de ')[1].split(' · ')[0])
          .toSet();

      // Un solo valor en el set = todas las pantallas dicen el mismo total.
      expect(totales, hasLength(1));
      expect(totales.single, '${OnboardingStep.total}');
    });

    test('el rotulo arma "Paso N de M · Tema"', () {
      expect(
        OnboardingStep.email.progressLabel,
        'Paso 3 de 9 · Verificar correo electrónico',
      );
      expect(
        OnboardingStep.biometrics.progressLabel,
        'Paso 9 de 9 · Acceso biométrico',
      );
    });

    test('next encadena los pasos y el ultimo devuelve null', () {
      expect(OnboardingStep.identity.next, OnboardingStep.liveness);
      expect(OnboardingStep.address.next, OnboardingStep.password);
      expect(OnboardingStep.biometrics.next, isNull);
    });

    test('la prueba de vida va antes del correo, y el telefono despues', () {
      // La sesion de inscripcion, sin la cual no hay codigos, solo se abre
      // sobre una cedula ya verificada por SAIME.
      expect(OnboardingStep.values.take(4), [
        OnboardingStep.identity,
        OnboardingStep.liveness,
        OnboardingStep.email,
        OnboardingStep.phone,
      ]);
      expect(
        OnboardingStep.liveness.progressLabel,
        'Paso 2 de 9 · Prueba de vida SAIME',
      );
    });
  });
}
