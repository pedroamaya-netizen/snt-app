import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/company_invitations.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';

import '../../support/in_memory_secure_storage.dart';

class _MockSource extends Mock implements RelationshipsSource {}

const _person = TaxpayerIdentity(
  rif: 'V133333331',
  displayName: 'Ana',
  personhood: Personhood.natural,
);

RelationshipRequestDto _dto(
  int id, {
  String origin = RelationshipOrigin.company,
  String status = RelationshipStatus.pending,
  String rif = 'J000000022',
}) => RelationshipRequestDto(
  requestId: id,
  solicitant: const RelationshipPartyDto(rif: 'V133333331'),
  company: RelationshipPartyDto(rif: rif, name: 'ORINOCO CA'),
  role: const RelationshipRoleDto(code: '02', description: 'SOCIO'),
  status: status,
  origin: origin,
  requestedAt: '2026-11-18T10:15:02',
);

void main() {
  late ProviderContainer container;
  late SessionController session;
  late _MockSource source;
  late int reloads;

  void build({
    TaxpayerIdentity? identity = _person,
    SessionLinks links = SessionLinks.none,
    Result<List<RelationshipRequestDto>>? loaded,
  }) {
    when(() => source.myRequests(any())).thenAnswer(
      (_) async =>
          loaded ??
          Success([_dto(12), _dto(7, origin: RelationshipOrigin.person)]),
    );
    container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWithValue(session),
        sessionTaxpayerProvider.overrideWithValue(identity),
        sessionLinksProvider.overrideWithValue(links),
        relationshipsSourceProvider.overrideWithValue(source),
        sessionLinksReloadProvider.overrideWithValue(() async {
          reloads++;
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
  }

  Future<List<CompanyInvitation>> loaded() async {
    container.listen(companyInvitationsProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    return container.read(companyInvitationsProvider);
  }

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    session = SessionController(TokenStore(InMemorySecureStorage()));
    source = _MockSource();
    reloads = 0;
  });

  test('carga solo las invitaciones de las empresas', () async {
    build();

    expect(await loaded(), const [
      CompanyInvitation(
        legalName: 'ORINOCO CA',
        rif: 'J000000022',
        // SOCIO con el nombre del diseño (`companyRoleLabel`).
        role: 'Accionista',
        roleCode: '02',
        date: '18/11/2026',
        requestId: 12,
      ),
    ]);
    verify(() => source.myRequests([RelationshipStatus.pending])).called(1);
  });

  test('no consulta con la sesion cambiada a una empresa', () async {
    build(
      links: const SessionLinks(
        origin: SessionOrigin(username: 'ana', rif: 'V133333331'),
      ),
    );

    expect(await loaded(), isEmpty);
    verifyNever(() => source.myRequests(any()));
  });

  test('no consulta con una identidad de persona juridica', () async {
    build(
      identity: const TaxpayerIdentity(
        rif: 'J000000011',
        displayName: 'Empresa',
        personhood: Personhood.legal,
      ),
    );

    expect(await loaded(), isEmpty);
    verifyNever(() => source.myRequests(any()));
  });

  test('un Error deja la lista como estaba', () async {
    build(loaded: const Error(NetworkFailure()));

    expect(await loaded(), isEmpty);
  });

  group('accept', () {
    test('la marca aceptada y renueva la sesion', () async {
      build();
      final invitation = (await loaded()).single;
      when(
        () => source.acceptInvitation(12),
      ).thenAnswer((_) async => Success(InvitationAnswered(_dto(12))));

      final result = await container
          .read(companyInvitationsProvider.notifier)
          .accept(invitation);

      expect(result, isA<Success<AnswerInvitationOutcome>>());
      expect(
        container.read(companyInvitationsProvider).single.status,
        CompanyInvitationStatus.accepted,
      );
      expect(reloads, 1);
    });

    test('la aceptada sobrevive a una carga, que ya no la trae', () async {
      build();
      final invitation = (await loaded()).single;
      when(
        () => source.acceptInvitation(12),
      ).thenAnswer((_) async => Success(InvitationAnswered(_dto(12))));
      await container
          .read(companyInvitationsProvider.notifier)
          .accept(invitation);
      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Success([]));

      await container.read(companyInvitationsProvider.notifier).refresh();

      expect(
        container.read(companyInvitationsProvider).single.status,
        CompanyInvitationStatus.accepted,
      );
    });

    test('cancelada por la empresa vuelve a pedir la lista', () async {
      build();
      final invitation = (await loaded()).single;
      when(
        () => source.acceptInvitation(12),
      ).thenAnswer((_) async => const Success(InvitationNoLongerPending()));
      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Success([]));

      await container
          .read(companyInvitationsProvider.notifier)
          .accept(invitation);

      expect(container.read(companyInvitationsProvider), isEmpty);
      expect(reloads, 0);
    });

    test('un fallo no cambia nada ni renueva', () async {
      build();
      final invitation = (await loaded()).single;
      when(
        () => source.acceptInvitation(12),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      final result = await container
          .read(companyInvitationsProvider.notifier)
          .accept(invitation);

      expect(result, isA<Error<AnswerInvitationOutcome>>());
      expect(container.read(companyInvitationsProvider).single.isPending, true);
      expect(reloads, 0);
    });

    test('sin requestId no llama al backend', () async {
      build();
      const invitation = CompanyInvitation(
        legalName: 'X',
        rif: 'J000000022',
        role: 'Socio',
        date: '',
      );

      final result = await container
          .read(companyInvitationsProvider.notifier)
          .accept(invitation);

      expect(result, isA<Error<AnswerInvitationOutcome>>());
      verifyNever(() => source.acceptInvitation(any()));
    });
  });

  test('reject la rechaza sin motivo y la saca de la lista', () async {
    build();
    final invitation = (await loaded()).single;
    when(
      () => source.rejectInvitation(12),
    ).thenAnswer((_) async => Success(InvitationAnswered(_dto(12))));

    await container
        .read(companyInvitationsProvider.notifier)
        .reject(invitation);

    expect(container.read(companyInvitationsProvider), isEmpty);
    expect(reloads, 0);
  });

  test('cerrar la sesion las borra', () async {
    build();
    expect(await loaded(), hasLength(1));

    await session.logout();

    expect(container.read(companyInvitationsProvider), isEmpty);
  });
}
