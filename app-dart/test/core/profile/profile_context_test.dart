import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

void main() {
  test('sin identidad o natural: perfil personal', () {
    expect(ownProfileLabel(null), 'Perfil personal');
    expect(
      ownProfileLabel(
        const TaxpayerIdentity(
          rif: 'V000000019',
          displayName: 'X',
          personhood: Personhood.natural,
        ),
      ),
      'Perfil personal',
    );
  });

  test('juridica ordinaria y especial', () {
    const ordinary = TaxpayerIdentity(
      rif: 'J000000027',
      displayName: 'X',
      personhood: Personhood.legal,
      regimeCode: '00',
    );
    const special = TaxpayerIdentity(
      rif: 'J000000035',
      displayName: 'X',
      personhood: Personhood.legal,
      regimeCode: '10',
    );

    expect(ownProfileLabel(ordinary), 'Persona jurídica');
    expect(ownProfileLabel(special), 'Contribuyente especial');
  });

  group('isSessionAccount', () {
    const company = TaxpayerIdentity(
      rif: 'J000000027',
      displayName: 'X',
      personhood: Personhood.legal,
    );

    test('el perfil personal es la cuenta de la sesion', () {
      expect(isSessionAccount(const PersonalProfile(), company), isTrue);
      expect(isSessionAccount(const PersonalProfile(), null), isTrue);
    });

    test('la empresa con el RIF de la sesion es la cuenta de la sesion', () {
      expect(
        isSessionAccount(
          const CompanyProfileSelection('J000000027'),
          company,
        ),
        isTrue,
      );
    });

    test('otra empresa, o sin identidad, no lo es', () {
      expect(
        isSessionAccount(
          const CompanyProfileSelection('J000000035'),
          company,
        ),
        isFalse,
      );
      expect(
        isSessionAccount(const CompanyProfileSelection('J000000027'), null),
        isFalse,
      );
    });
  });
}
