import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/company_invitations.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/features/company/data/demo_company_people_repository.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/profile/data/profile_repository_impl.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

import '../../../support/in_memory_secure_storage.dart';

/// Lo simulado vive en memoria y el siguiente usuario no puede verlo.
const _role = RoleOption(code: '05', label: 'Autorizado');

void main() {
  late ProviderContainer c;
  late SessionController session;

  setUp(() {
    session = SessionController(TokenStore(InMemorySecureStorage()));
    c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        sessionControllerProvider.overrideWithValue(session),
        // Con `overrideWith` el repositorio se recrea al invalidarlo.
        companyPeopleRepositoryProvider.overrideWith(
          (ref) => DemoCompanyPeopleRepository(),
        ),
        profileRepositoryProvider.overrideWithValue(
          const DemoProfileRepository(latency: Duration.zero),
        ),
      ],
    );
    addTearDown(c.dispose);
  });

  test('cerrar sesion limpia las invitaciones', () async {
    c.read(companyInvitationsProvider.notifier).debugInvitations = const [
      CompanyInvitation(
        legalName: 'Inversiones Orinoco Digital, C.A.',
        rif: 'J-00000002-2',
        role: 'Autorizado',
        date: '16/10/2026',
        status: CompanyInvitationStatus.accepted,
      ),
    ];

    await session.logout();

    expect(c.read(companyInvitationsProvider), isEmpty);
  });

  test('los accesos no cruzan de una empresa a otra', () async {
    final first = await c.read(companyAccessProvider('J-1').future);
    await c
        .read(companyAccessProvider('J-1').notifier)
        .invite(document: 'V-33333333', role: _role);
    final other = await c.read(companyAccessProvider('J-2').future);

    expect(
      c.read(companyAccessProvider('J-1')).value!.invitations,
      hasLength(1),
    );
    expect(other.invitations, isEmpty);
    expect(first.invitations, isEmpty);
  });

  test('cerrar sesion limpia los accesos', () async {
    await c.read(companyAccessProvider('J-1').future);
    final notifier = c.read(companyAccessProvider('J-1').notifier);
    final request = c
        .read(companyAccessProvider('J-1'))
        .requireValue
        .requests
        .single;
    await notifier.reject(request, reason: 'x');
    await notifier.invite(document: 'V-33333333', role: _role);
    expect(c.read(companyAccessProvider('J-1')).requireValue.requests, isEmpty);

    await session.logout();
    final access = await c.read(companyAccessProvider('J-1').future);

    expect(access.requests, hasLength(1));
    expect(access.invitations, isEmpty);
  });
}
