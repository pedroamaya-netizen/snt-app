import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/data/api_company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';

class _MockSource extends Mock implements RelationshipsSource {}

RelationshipDto _relation({
  required bool authorized,
  String rif = 'J313371661',
}) => RelationshipDto(
  relationId: 1,
  counterpart: RelationshipPartyDto(rif: rif, name: 'EXICOL'),
  role: const RelationshipRoleDto(code: '06', description: 'SOCIO'),
  authorized: authorized,
);

RelationshipRequestDto _request(
  String status, {
  String role = 'DIRECTIVO',
  String rif = 'J313371661',
  String? origin,
}) => RelationshipRequestDto(
  requestId: 5,
  solicitant: const RelationshipPartyDto(rif: 'V138546221'),
  company: RelationshipPartyDto(rif: rif),
  role: RelationshipRoleDto(code: '03', description: role),
  status: status,
  origin: origin,
);

void main() {
  late _MockSource source;
  late ApiCompanyAccessRepository repo;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    source = _MockSource();
    repo = ApiCompanyAccessRepository(source);
    when(
      () => source.myRelationships(),
    ).thenAnswer((_) async => const Success(<RelationshipDto>[]));
    when(
      () => source.myRequests(any()),
    ).thenAnswer((_) async => const Success(<RelationshipRequestDto>[]));
  });

  void relations(List<RelationshipDto> list) => when(
    () => source.myRelationships(),
  ).thenAnswer((_) async => Success(list));
  void requests(List<RelationshipRequestDto> list) => when(
    () => source.myRequests(any()),
  ).thenAnswer((_) async => Success(list));

  Future<CompanyStanding> standing([String rif = 'J313371661']) async {
    final result = await repo.standingIn(rif);
    return (result as Success<CompanyStanding>).value;
  }

  test('linked solo con authorized true', () async {
    relations([_relation(authorized: true)]);
    expect((await standing()).standing, CompanyAccessStanding.linked);

    relations([_relation(authorized: false)]);
    expect((await standing()).standing, CompanyAccessStanding.unlinked);
  });

  test('compara el RIF sin guiones', () async {
    relations([_relation(authorized: true)]);
    expect(
      (await standing('J-31337166-1')).standing,
      CompanyAccessStanding.linked,
    );
  });

  test('pendiente gana sobre rechazada', () async {
    requests([
      _request(RelationshipStatus.rejected, role: 'SOCIO'),
      _request(RelationshipStatus.pending),
    ]);
    final result = await standing();
    expect(result.standing, CompanyAccessStanding.requestPending);
    expect(result.role, 'Directivo');
  });

  test('rechazada sin pendiente es requestRejected con su cargo', () async {
    requests([_request(RelationshipStatus.rejected, role: 'SOCIO')]);
    final result = await standing();
    expect(result.standing, CompanyAccessStanding.requestRejected);
    expect(result.role, 'Accionista');
  });

  test('cancelada o revocada no cuenta', () async {
    requests([
      _request(RelationshipStatus.cancelled),
      _request(RelationshipStatus.revoked),
    ]);
    expect((await standing()).standing, CompanyAccessStanding.unlinked);
  });

  test(
    'una invitacion pendiente de la empresa trae su cargo y su id',
    () async {
      requests([
        _request(
          RelationshipStatus.pending,
          role: 'SOCIO',
          origin: RelationshipOrigin.company,
        ),
      ]);

      final result = await standing();

      expect(result.standing, CompanyAccessStanding.invitationPending);
      expect(result.role, 'Accionista');
      expect(result.requestId, 5);
    },
  );

  test('la invitacion gana sobre una solicitud propia', () async {
    requests([
      _request(RelationshipStatus.pending),
      _request(RelationshipStatus.pending, origin: RelationshipOrigin.company),
    ]);
    expect(
      (await standing()).standing,
      CompanyAccessStanding.invitationPending,
    );
  });

  test('la invitacion de otra empresa no cuenta', () async {
    requests([
      _request(
        RelationshipStatus.pending,
        rif: 'J000000019',
        origin: RelationshipOrigin.company,
      ),
    ]);
    expect((await standing()).standing, CompanyAccessStanding.unlinked);
  });

  test('vinculada gana sobre una invitacion pendiente', () async {
    relations([_relation(authorized: true)]);
    requests([
      _request(RelationshipStatus.pending, origin: RelationshipOrigin.company),
    ]);
    expect((await standing()).standing, CompanyAccessStanding.linked);
  });

  group('answerInvitation', () {
    final dto = _request(
      RelationshipStatus.approved,
      origin: RelationshipOrigin.company,
    );

    test('aceptar llama a accept y responde answered', () async {
      when(
        () => source.acceptInvitation(5),
      ).thenAnswer((_) async => Success(InvitationAnswered(dto)));

      final result = await repo.answerInvitation(5, accept: true);

      expect(
        (result as Success<InvitationAnswer>).value,
        InvitationAnswer.answered,
      );
      verifyNever(() => source.rejectInvitation(any()));
    });

    test('rechazar no manda motivo', () async {
      when(
        () => source.rejectInvitation(5),
      ).thenAnswer((_) async => Success(InvitationAnswered(dto)));

      await repo.answerInvitation(5, accept: false);

      verify(() => source.rejectInvitation(5)).called(1);
    });

    test('ya no pendiente es noLongerPending', () async {
      when(
        () => source.acceptInvitation(5),
      ).thenAnswer((_) async => const Success(InvitationNoLongerPending()));

      final result = await repo.answerInvitation(5, accept: true);

      expect(
        (result as Success<InvitationAnswer>).value,
        InvitationAnswer.noLongerPending,
      );
    });

    test('un fallo se devuelve', () async {
      when(
        () => source.acceptInvitation(5),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      final result = await repo.answerInvitation(5, accept: true);

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });

  test('una relacion autorizada de otra empresa no cuenta', () async {
    relations([_relation(authorized: true, rif: 'J000000019')]);
    requests([_request(RelationshipStatus.pending, rif: 'J000000019')]);
    expect((await standing()).standing, CompanyAccessStanding.unlinked);
  });

  test('un Error de myRelationships se devuelve y no consulta las '
      'solicitudes', () async {
    const failure = NetworkFailure(message: 'Sin conexión');
    when(
      () => source.myRelationships(),
    ).thenAnswer((_) async => const Error(failure));

    final result = await repo.standingIn('J-31337166-1');

    expect(result, isA<Error<CompanyStanding>>());
    verifyNever(() => source.myRequests(any()));
  });

  test('un Error de myRequests se devuelve: nunca es unlinked', () async {
    // Sin relacion aprobada se consultan las solicitudes; si eso falla, no
    // se sabe si hay una pendiente y no se manda a "Solicite acceso".
    const failure = NetworkFailure(message: 'Sin conexión');
    when(
      () => source.myRequests(any()),
    ).thenAnswer((_) async => const Error(failure));

    final result = await repo.standingIn('J-31337166-1');

    expect((result as Error<CompanyStanding>).failure, failure);
  });

  test("requestableRoles pide purpose=REQUEST y da '06' / 'Autorizado uso "
      "internet'", () async {
    when(() => source.roles(purpose: RolePurpose.request)).thenAnswer(
      (_) async => const Success([
        RelationshipRoleDto(code: '06', description: 'AUTORIZADO USO INTERNET'),
      ]),
    );

    final result = await repo.requestableRoles();

    expect(
      (result as Success<List<CatalogOption>>).value,
      const [CatalogOption(code: '06', label: 'Autorizado')],
    );
  });

  test('requestAccess traduce RequestCreated, RequestAlreadyPending y '
      'RoleAlreadyAuthorized', () async {
    const role = CatalogOption(code: '06', label: 'Autorizado uso internet');
    Future<AccessRequestResult> ask(CreateRequestOutcome outcome) async {
      when(
        () => source.createRequest(
          companyRif: any(named: 'companyRif'),
          relationCode: any(named: 'relationCode'),
        ),
      ).thenAnswer((_) async => Success(outcome));
      final result = await repo.requestAccess(
        companyRif: 'J-31337166-1',
        role: role,
      );
      return (result as Success<AccessRequestResult>).value;
    }

    final sent = await ask(RequestCreated(_request('PENDING')));
    expect(sent, isA<AccessRequestSent>());
    expect((sent as AccessRequestSent).role, 'Autorizado uso internet');
    expect(
      await ask(const RequestAlreadyPending()),
      isA<AccessRequestAlreadyPending>(),
    );
    expect(
      await ask(const RoleAlreadyAuthorized()),
      isA<AccessRequestAlreadyAuthorized>(),
    );
    verify(
      () => source.createRequest(
        companyRif: 'J313371661',
        relationCode: '06',
      ),
    ).called(3);
  });

  test('standingFor y testPersonFor dan null para 11111111', () {
    expect(repo.standingFor('11111111'), isNull);
    expect(repo.testPersonFor('11111111'), isNull);
  });
}
