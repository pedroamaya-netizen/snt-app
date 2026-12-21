import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/onboarding/data/account_identity_mapper.dart';

void main() {
  group('toIdentitySummary', () {
    test('arma la identidad con los datos del padron', () {
      const dto = TaxpayerProfileDto(
        rif: 'V268486930',
        nationalId: '26848693',
        firstName: 'EZEQUIEL',
        lastName: 'FRIAS',
      );

      final identity = dto.toIdentitySummary(username: 'efrias26848693')!;

      expect(identity.fullName, 'EZEQUIEL FRIAS');
      expect(identity.username, 'efrias26848693');
      expect(identity.nationality, 'Venezolana');
      expect(identity.fullIdNumber, 'V-26.848.693');
      expect(identity.maskedIdNumber, 'V-26.•••.693');
      expect(identity.source, 'SENIAT');
      expect(identity.accountStatus, 'Activa');
    });

    test('la letra de la cedula sale del RIF', () {
      const dto = TaxpayerProfileDto(rif: 'E812345670', nationalId: '81234567');

      final identity = dto.toIdentitySummary(username: 'u')!;

      expect(identity.nationality, 'Extranjera');
      expect(identity.fullIdNumber, 'E-81.234.567');
    });

    test('una cedula de siete digitos se enmascara igual', () {
      const dto = TaxpayerProfileDto(rif: 'V078555500', nationalId: '7855550');

      expect(
        dto.toIdentitySummary(username: 'u')!.maskedIdNumber,
        'V-7.•••.550',
      );
    });

    test('sin cedula no hay identidad', () {
      // Una persona juridica: razon social en `lastName` y sin `nationalId`.
      const dto = TaxpayerProfileDto(rif: 'J000000019', lastName: 'EXICOL C.A');

      expect(dto.toIdentitySummary(username: 'u'), isNull);
    });
  });
}
