import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/features/company/data/company_link_repository_impl.dart';
import 'package:seniat/features/company/domain/company_link_repository.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

class _MockSource extends Mock implements RelationshipsSource {}

const _role = RoleOption(code: '02', label: 'Socio');

const _created = RelationshipRequestDto(
  requestId: 31,
  solicitant: RelationshipPartyDto(rif: 'V123456789'),
  company: RelationshipPartyDto(rif: 'J409876542'),
  role: RelationshipRoleDto(code: '02', description: 'SOCIO'),
  status: RelationshipStatus.pending,
);

void main() {
  late _MockSource source;
  late ApiCompanyLinkRepository repo;

  setUp(() {
    source = _MockSource();
    repo = ApiCompanyLinkRepository(source);
  });

  void answers(Result<CreateRequestOutcome> result) => when(
    () => source.createRequest(
      companyRif: any(named: 'companyRif'),
      relationCode: any(named: 'relationCode'),
    ),
  ).thenAnswer((_) async => result);

  Future<Result<LinkRequestResult>> send() =>
      repo.request(rif: 'J-40987654-2', role: _role);

  test('manda el RIF sin guiones y el codigo; trae el id', () async {
    answers(const Success(RequestCreated(_created)));

    final result = await send();

    final sent = (result as Success<LinkRequestResult>).value;
    expect((sent as LinkRequestSent).requestId, 31);
    expect(sent.role, 'Socio');
    verify(
      () => source.createRequest(companyRif: 'J409876542', relationCode: '02'),
    ).called(1);
  });

  for (final (outcome, expected) in <(CreateRequestOutcome, Matcher)>[
    (const RequestAlreadyPending(), isA<LinkRequestAlreadyPending>()),
    (const RoleAlreadyAuthorized(), isA<LinkRequestAlreadyAuthorized>()),
  ]) {
    test('${outcome.runtimeType} se traduce', () async {
      answers(Success(outcome));

      expect((await send() as Success<LinkRequestResult>).value, expected);
    });
  }

  test('el 409 de empresa no activada es LinkCompanyNotActivated', () async {
    answers(
      const Error(
        ServerFailure(
          statusCode: 409,
          message: 'La empresa no esta activada',
          code: 'RELATIONSHIP_COMPANY_NOT_ACTIVATED',
        ),
      ),
    );

    expect(
      (await send() as Success<LinkRequestResult>).value,
      isA<LinkCompanyNotActivated>(),
    );
  });

  test('otro fallo se devuelve', () async {
    answers(const Error(NetworkFailure()));

    expect((await send()).failureOrNull, isA<NetworkFailure>());
  });

  group('lookup', () {
    const party = RelationshipPartyDto(rif: 'J409876542', name: 'COMERCIAL MG');
    const role = RelationshipRoleDto(code: '06', description: 'AUTORIZADO');

    RelationshipDto relation({required bool authorized}) => RelationshipDto(
      relationId: 1,
      counterpart: party,
      role: role,
      authorized: authorized,
    );

    RelationshipRequestDto pending(String origin) => RelationshipRequestDto(
      requestId: 2,
      solicitant: const RelationshipPartyDto(rif: 'V123456789'),
      company: party,
      role: role,
      status: 'PENDING',
      origin: origin,
    );

    Future<CompanyLookup> lookupWith({
      List<RelationshipDto> relationships = const [],
      List<RelationshipRequestDto> pendingRequests = const [],
    }) async {
      when(() => source.companyForRequest('J-40987654-2')).thenAnswer(
        (_) async => Success(
          CompanyFound(
            CompanyForRequestDto(
              rif: 'J409876542',
              name: 'COMERCIAL MG',
              relationships: relationships,
              pendingRequests: pendingRequests,
            ),
          ),
        ),
      );
      return (await repo.lookup(
        'J-40987654-2',
      ) as Success<CompanyLookup>).value;
    }

    LinkRelation relationOf(CompanyLookup lookup) =>
        (lookup as CompanyLookupFound).relation;

    test('trae la razon social y sin nada puede pedir', () async {
      final found = await lookupWith() as CompanyLookupFound;
      expect(found.name, 'COMERCIAL MG');
      expect(found.relation, LinkRelation.none);
    });

    test('un cargo autorizado es acceso; uno sin autorizar no', () async {
      expect(
        relationOf(
          await lookupWith(relationships: [relation(authorized: true)]),
        ),
        LinkRelation.member,
      );
      expect(
        relationOf(
          await lookupWith(relationships: [relation(authorized: false)]),
        ),
        LinkRelation.none,
      );
    });

    test('lo pendiente: la solicitud de la persona antes que la '
        'invitacion', () async {
      expect(
        relationOf(await lookupWith(pendingRequests: [pending('COMPANY')])),
        LinkRelation.invited,
      );
      expect(
        relationOf(await lookupWith(pendingRequests: [pending('PERSON')])),
        LinkRelation.requested,
      );
      expect(
        relationOf(
          await lookupWith(
            pendingRequests: [pending('COMPANY'), pending('PERSON')],
          ),
        ),
        LinkRelation.requested,
      );
    });

    test('sin activar y que no es empresa llegan tal cual', () async {
      when(
        () => source.companyForRequest(any()),
      ).thenAnswer((_) async => const Success(CompanyNotActivated()));
      expect(
        (await repo.lookup('J-40987654-2') as Success<CompanyLookup>).value,
        isA<CompanyLookupNotActivated>(),
      );

      when(
        () => source.companyForRequest(any()),
      ).thenAnswer((_) async => const Success(CompanyNotFound()));
      expect(
        (await repo.lookup('J-40987654-2') as Success<CompanyLookup>).value,
        isA<CompanyLookupNotFound>(),
      );
    });
  });

  test('roles pide purpose=REQUEST y devuelve lo que manda backend', () async {
    when(() => source.roles(purpose: RolePurpose.request)).thenAnswer(
      (_) async => const Success([
        RelationshipRoleDto(
          code: '06',
          description: 'AUTORIZADO USO INTERNET',
          preselected: true,
          summary: 'Consulta la empresa y descarga sus documentos.',
        ),
      ]),
    );

    expect((await repo.roles() as Success<List<RoleOption>>).value, const [
      RoleOption(
        code: '06',
        label: 'Autorizado',
        summary: 'Consulta la empresa y descarga sus documentos.',
        preselected: true,
      ),
    ]);
  });
}
