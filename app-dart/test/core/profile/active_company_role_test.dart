import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/active_company_role.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_role.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  test('arranca como administrador', () {
    expect(
      container.read(activeCompanyRoleProvider),
      CompanyRole.administrator,
    );
  });

  test('vuelve a administrador cuando cambia el perfil activo', () {
    container
        .read(activeCompanyRoleProvider.notifier)
        .select(
          CompanyRole.accountant,
        );
    expect(container.read(activeCompanyRoleProvider), CompanyRole.accountant);

    container.read(activeProfileProvider.notifier).debugProfile =
        const CompanyProfileSelection('J-00000002-2');

    expect(
      container.read(activeCompanyRoleProvider),
      CompanyRole.administrator,
    );
  });

  test('administrador y representante gestionan personas', () {
    expect(CompanyRole.administrator.can(CompanyPermission.people), isTrue);
    expect(
      CompanyRole.legalRepresentative.can(CompanyPermission.people),
      isTrue,
    );
    expect(CompanyRole.accountant.can(CompanyPermission.people), isFalse);
    expect(CompanyRole.shareholder.can(CompanyPermission.people), isFalse);
  });

  test('los rotulos son los del diseño del 21/11, sin el %', () {
    expect(CompanyRole.administrator.label, 'Administrador de accesos');
    expect(CompanyRole.legalRepresentative.label, 'Representante legal');
    expect(CompanyRole.accountant.label, 'Autorizado');
    expect(CompanyRole.shareholder.label, 'Accionista');
  });
}
