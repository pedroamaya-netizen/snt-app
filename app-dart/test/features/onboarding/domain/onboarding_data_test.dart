import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';

void main() {
  group('OnboardingData.accountUsername', () {
    test('en "soy nuevo" es el usuario recien creado', () {
      // La identidad de "soy nuevo" no tiene usuario: lo crea `signup`. La
      // huella del paso 9 tiene que recordar ese, no un texto vacio.
      const data = OnboardingData(
        identity: IdentitySummary(
          fullName: 'PEDRO',
          username: '',
          nationality: 'Venezolana',
          maskedIdNumber: 'V-00.•••.678',
          fullIdNumber: 'V-12345678',
          source: 'SAIME',
          accountStatus: 'En registro',
        ),
        createdUsername: 'jperez',
      );

      expect(data.accountUsername, 'jperez');
    });

    test('con cuenta existente es el de la identidad', () {
      const data = OnboardingData(
        identity: IdentitySummary(
          fullName: 'PEDRO',
          username: 'v12345678',
          nationality: 'Venezolana',
          maskedIdNumber: 'V-00.•••.678',
          fullIdNumber: 'V-12345678',
          source: 'SENIAT / SAIME',
          accountStatus: 'Activa',
        ),
      );

      expect(data.accountUsername, 'v12345678');
    });

    test('sin usuario es null', () {
      expect(const OnboardingData().accountUsername, isNull);
    });
  });
}
