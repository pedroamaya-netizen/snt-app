import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/pending_biometric_password.dart';

void main() {
  test('take devuelve la clave una sola vez', () {
    final held = PendingBiometricPassword()..hold('Clave1*');

    expect(held.take(), 'Clave1*');
    expect(held.take(), isNull);
  });

  test('clear la descarta', () {
    final held = PendingBiometricPassword()
      ..hold('Clave1*')
      ..clear();

    expect(held.take(), isNull);
  });

  test('hold reemplaza la clave anterior', () {
    final held = PendingBiometricPassword()
      ..hold('vieja')
      ..hold('nueva');

    expect(held.take(), 'nueva');
  });

  test('vencida no se entrega', () {
    var now = DateTime(2026, 11, 24, 10);
    final held = PendingBiometricPassword(now: () => now)..hold('Clave1*');

    now = now.add(const Duration(minutes: 10, seconds: 1));

    expect(held.take(), isNull);
  });

  test('antes de vencer se entrega', () {
    var now = DateTime(2026, 11, 24, 10);
    final held = PendingBiometricPassword(now: () => now)..hold('Clave1*');

    now = now.add(const Duration(minutes: 9, seconds: 59));

    expect(held.take(), 'Clave1*');
  });

  testWidgets('no deja temporizadores vivos', (tester) async {
    // Un Timer de 10 minutos quedaria pendiente en cualquier prueba (o
    // flujo) que termine antes del paso de biometria: testWidgets falla si
    // queda alguno.
    PendingBiometricPassword().hold('Clave1*');
  });

  test('la vida por defecto es de 10 minutos', () {
    expect(
      PendingBiometricPassword.defaultLifetime,
      const Duration(minutes: 10),
    );
  });
}
