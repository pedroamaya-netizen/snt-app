import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/data/demo_company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';

void main() {
  const repo = DemoCompanyAccessRepository(delay: Duration.zero);

  test('cada cedula de prueba tiene su estado', () {
    expect(repo.standingFor('11111111'), CompanyAccessStanding.linked);
    expect(
      repo.standingFor('22222222'),
      CompanyAccessStanding.linkedWithoutPassword,
    );
    expect(repo.standingFor('33333333'), CompanyAccessStanding.unlinked);
    expect(repo.standingFor('44444444'), CompanyAccessStanding.unlinkedPending);
    expect(repo.standingFor('55555555'), CompanyAccessStanding.requestPending);
    expect(repo.standingFor('66666666'), CompanyAccessStanding.requestRejected);
  });

  test('una cedula cualquiera no tiene estado simulado', () {
    expect(repo.standingFor('12345678'), isNull);
    expect(repo.standingFor(''), isNull);
  });

  test('los ceros de relleno no cambian la cedula', () {
    expect(repo.standingFor('011111111'), CompanyAccessStanding.linked);
  });

  test('standingIn da unlinked para cualquier empresa', () async {
    final result = await repo.standingIn('J-00000001-1');

    expect(
      (result as Success<CompanyStanding>).value.standing,
      CompanyAccessStanding.unlinked,
    );
  });

  test('solicitar acceso siempre sale bien, con el cargo elegido', () async {
    const role = CatalogOption(code: '03', label: 'Directivo');
    final result = await repo.requestAccess(
      companyRif: 'J-50073378-0',
      role: role,
    );

    final value = (result as Success<AccessRequestResult>).value;
    expect((value as AccessRequestSent).role, 'Directivo');
  });

  test(
    'requestableRoles trae solo el 06, como backend desde T1 MR 2',
    () async {
      final result = await repo.requestableRoles();

      final roles = (result as Success<List<CatalogOption>>).value;
      expect(roles.map((r) => r.code), ['06']);
      expect(roles.single.label, 'Autorizado uso internet');
    },
  );
}
