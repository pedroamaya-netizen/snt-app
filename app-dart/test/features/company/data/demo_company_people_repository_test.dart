import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/data/demo_company_people_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';

void main() {
  test(
    'aprobar sol-elena la suma a miembros y la saca de solicitudes',
    () async {
      final repo = DemoCompanyPeopleRepository();
      final first = (await repo.load('J1') as Success<CompanyAccess>).value;
      final request = first.requests.firstWhere((r) => r.id == 'sol-elena');
      await repo.approve(request);
      final next = (await repo.load('J1') as Success<CompanyAccess>).value;
      expect(next.requests.any((r) => r.id == 'sol-elena'), isFalse);
      expect(next.members.any((m) => m.person == 'V-55555555'), isTrue);
    },
  );

  test('revocar saca a la persona de los activos', () async {
    final repo = DemoCompanyPeopleRepository();
    final first = (await repo.load('J1') as Success<CompanyAccess>).value;
    final member = first.members.firstWhere((m) => m.id == 'mem-mariana');
    await repo.revoke(member);
    final next = (await repo.load('J1') as Success<CompanyAccess>).value;
    expect(next.activeMembers.any((m) => m.id == 'mem-mariana'), isFalse);
  });
}
