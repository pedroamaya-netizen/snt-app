import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/features/company/data/api_company_people_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

class _MockSource extends Mock implements RelationshipsSource {}

RelationshipDto _rel(
  int id,
  String rif,
  String code,
  String description, {
  String? startedOn = '2010-05-18',
  bool authorized = true,
  bool accessAdmin = false,
}) => RelationshipDto(
  relationId: id,
  counterpart: RelationshipPartyDto(taxpayerId: id, rif: rif, name: 'NOMBRE'),
  role: RelationshipRoleDto(code: code, description: description),
  startedOn: startedOn,
  authorized: authorized,
  accessAdmin: accessAdmin,
);

RelationshipRequestDto _req(
  int id,
  String status, {
  int? relationId,
  String rif = 'V555555559',
  String? origin,
}) => RelationshipRequestDto(
  requestId: id,
  solicitant: RelationshipPartyDto(taxpayerId: 9, rif: rif, name: 'ELENA'),
  company: const RelationshipPartyDto(rif: 'J313371661'),
  role: const RelationshipRoleDto(
    code: '06',
    description: 'AUTORIZADO USO INTERNET',
  ),
  status: status,
  origin: origin,
  requestedAt: '2026-11-06T18:16:59',
  relationId: relationId,
);

const _socioSummary =
    'Consulta la empresa, descarga sus documentos y aprueba o rechaza las '
    'solicitudes de acceso.';

void main() {
  late _MockSource source;
  late List<RelationshipDto> relations;
  late List<RelationshipRequestDto> approved;
  late List<RelationshipRequestDto> pending;

  setUp(() {
    source = _MockSource();
    relations = [];
    approved = [];
    pending = [];
    when(() => source.companyRelationships()).thenAnswer(
      (_) async => Success(relations),
    );
    when(
      () => source.companyRequests([RelationshipStatus.approved]),
    ).thenAnswer((_) async => Success(approved));
    when(
      () => source.companyRequests([RelationshipStatus.pending]),
    ).thenAnswer((_) async => Success(pending));
  });

  ApiCompanyPeopleRepository repo({String? originRif}) =>
      ApiCompanyPeopleRepository(
        source,
        links: SessionLinks(
          origin: SessionOrigin(username: 'u', rif: originRif),
        ),
      );

  Future<CompanyAccess> load({String? originRif}) async {
    final result = await repo(originRif: originRif).load('J313371661');
    return (result as Success<CompanyAccess>).value;
  }

  test('agrupa los cargos de una persona en una fila', () async {
    relations = [
      _rel(1, 'V138546221', '06', 'AUTORIZADO USO INTERNET'),
      _rel(2, 'V138546221', '02', 'SOCIO', startedOn: '2005-01-02'),
    ];
    final access = await load();
    expect(access.members, hasLength(1));
    final m = access.members.single;
    expect(m.role, 'Autorizado, Accionista');
    expect(m.document, 'V-13***622');
    expect(m.since, '02/01/2005');
    expect(m.canChangeCargo, isFalse);
    expect(m.rif, 'V138546221');
  });

  test('lista tambien las relaciones no autorizadas', () async {
    relations = [_rel(1, 'V138546221', '02', 'SOCIO', authorized: false)];
    expect((await load()).members, hasLength(1));
  });

  test('omite las relaciones sin RIF', () async {
    relations = [
      const RelationshipDto(
        relationId: 1,
        counterpart: RelationshipPartyDto(name: 'X'),
        role: RelationshipRoleDto(code: '02', description: 'SOCIO'),
        authorized: true,
      ),
    ];
    expect((await load()).members, isEmpty);
  });

  test('la solicitud lleva el codigo del cargo', () async {
    pending = [_req(90, 'PENDIENTE')];

    expect((await load()).requests.single.roleCode, '06');
  });

  test('marca como propia la solicitud de quien mira, sin guiones', () async {
    pending = [_req(90, 'PENDIENTE'), _req(91, 'PENDIENTE', rif: 'V138546221')];

    final access = await load(originRif: 'V-55555555-9');

    final byId = {for (final r in access.requests) r.requestId: r};
    expect(byId[90]?.isOwn, isTrue);
    expect(byId[91]?.isOwn, isFalse);
  });

  test('sin RIF de origen ninguna solicitud es propia', () async {
    pending = [_req(90, 'PENDIENTE')];

    final access = await load();

    expect(access.requests.single.isOwn, isFalse);
  });

  test('isSelf compara con el RIF de origen sin guiones', () async {
    relations = [_rel(1, 'V138546221', '02', 'SOCIO')];
    final access = await load(originRif: 'V-13854622-1');
    expect(access.members.single.isSelf, isTrue);
    expect(
      (await load(originRif: 'V-99999999-1')).members.single.isSelf,
      isFalse,
    );
  });

  test('administers con el cargo 01 o la marca de administrador', () async {
    relations = [
      _rel(1, 'V138546221', '01', 'REPRESENTANTE LEGAL'),
      _rel(2, 'V555555559', '02', 'SOCIO'),
      _rel(3, 'V200000001', '06', 'AUTORIZADO USO INTERNET'),
      _rel(4, 'V200000001', '07', 'PAGADOR', accessAdmin: true),
    ];
    final members = {for (final m in (await load()).members) m.rif: m};

    expect(members['V138546221']!.isLegalRepresentative, isTrue);
    expect(members['V138546221']!.administers, isTrue);
    expect(members['V555555559']!.administers, isFalse);
    // La marca cuenta si esta en cualquiera de sus relaciones.
    expect(members['V200000001']!.accessAdmin, isTrue);
    expect(members['V200000001']!.administers, isTrue);
    expect(members['V200000001']!.isLegalRepresentative, isFalse);
  });

  group('canChangeCargo', () {
    test(
      'con una sola relacion de la app, aunque haya otra del padron',
      () async {
        relations = [
          _rel(1, 'V138546221', '06', 'AUTORIZADO USO INTERNET'),
          _rel(2, 'V138546221', '02', 'SOCIO'),
        ];
        approved = [
          _req(
            70,
            RelationshipStatus.approved,
            relationId: 1,
            rif: 'V138546221',
          ),
        ];

        final member = (await load()).members.single;
        expect(member.canChangeCargo, isTrue);
        // El cargo de la relacion de la app, no el del padron.
        expect(member.changeableRoleCode, '06');
      },
    );

    test('con dos relaciones de la app no', () async {
      relations = [
        _rel(1, 'V138546221', '06', 'AUTORIZADO USO INTERNET'),
        _rel(2, 'V138546221', '07', 'PAGADOR'),
      ];
      approved = [
        _req(70, RelationshipStatus.approved, relationId: 1, rif: 'V138546221'),
        _req(71, RelationshipStatus.approved, relationId: 2, rif: 'V138546221'),
      ];

      expect((await load()).members.single.canChangeCargo, isFalse);
    });

    test('solo del padron no', () async {
      relations = [_rel(1, 'V138546221', '02', 'SOCIO')];

      expect((await load()).members.single.canChangeCargo, isFalse);
    });
  });

  group('changeMember', () {
    const member = CompanyMember(
      id: 'rel-V138546221',
      rif: 'V138546221',
      name: 'Fabiola',
      document: 'V-13***622',
      role: 'Autorizado uso internet',
      since: '',
    );

    test('manda el RIF y solo lo pedido', () async {
      when(
        () => source.changeMember(
          any(),
          relationCode: any(named: 'relationCode'),
          accessAdmin: any(named: 'accessAdmin'),
        ),
      ).thenAnswer((_) async => const Success([]));

      final result = await repo().changeMember(
        member,
        role: const RoleOption(code: '07', label: 'Pagador autorizado'),
        accessAdmin: true,
      );

      expect(result, isA<Success<void>>());
      verify(
        () => source.changeMember(
          'V138546221',
          relationCode: '07',
          accessAdmin: true,
        ),
      ).called(1);
    });

    test('un 409 se devuelve como Error', () async {
      when(
        () => source.changeMember(
          any(),
          relationCode: any(named: 'relationCode'),
          accessAdmin: any(named: 'accessAdmin'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          UnknownFailure(
            message: 'El cargo no se puede cambiar.',
            code: 'RELATIONSHIP_MEMBER_ROLE_NOT_CHANGEABLE',
          ),
        ),
      );

      final result = await repo().changeMember(member, accessAdmin: false);

      expect(
        result.failureOrNull?.code,
        'RELATIONSHIP_MEMBER_ROLE_NOT_CHANGEABLE',
      );
    });

    test('sin RIF no llama y es un Error', () async {
      final result = await repo().changeMember(
        const CompanyMember(
          id: 'x',
          name: 'X',
          document: '',
          role: '',
          since: '',
        ),
        accessAdmin: true,
      );

      expect(result, isA<Error<void>>());
      verifyNever(
        () => source.changeMember(
          any(),
          relationCode: any(named: 'relationCode'),
          accessAdmin: any(named: 'accessAdmin'),
        ),
      );
    });
  });

  test('approvedRequestIds sale del relationId', () async {
    relations = [
      _rel(1, 'V138546221', '06', 'AUTORIZADO USO INTERNET'),
      _rel(2, 'V555555559', '02', 'SOCIO'),
    ];
    approved = [_req(70, RelationshipStatus.approved, relationId: 1)];
    final members = (await load()).members;
    expect(members[0].approvedRequestIds, [70]);
    expect(members[0].canRevoke, isTrue);
    expect(members[1].approvedRequestIds, isEmpty);
    expect(members[1].canRevoke, isFalse);
  });

  test('hasRegistryRoles con un cargo del padron', () async {
    relations = [
      _rel(1, 'V138546221', '06', 'AUTORIZADO USO INTERNET'),
      _rel(2, 'V138546221', '02', 'SOCIO'),
      _rel(3, 'V555555559', '06', 'AUTORIZADO USO INTERNET'),
    ];
    approved = [
      _req(70, RelationshipStatus.approved, relationId: 1),
      _req(71, RelationshipStatus.approved, relationId: 3),
    ];
    final members = (await load()).members;
    expect(members[0].hasRegistryRoles, isTrue);
    expect(members[1].hasRegistryRoles, isFalse);
  });

  test('requests trae las pendientes con requestId', () async {
    pending = [_req(5, RelationshipStatus.pending)];
    final entry = (await load()).requests.single;
    expect(entry.id, '5');
    expect(entry.requestId, 5);
    expect(entry.name, 'ELENA');
    expect(entry.document, 'V-55***555');
    expect(entry.role, 'Autorizado');
    expect(entry.date, '06/11/2026');
    verify(
      () => source.companyRequests([RelationshipStatus.pending]),
    ).called(1);
  });

  test('revoke revoca cada solicitud aprobada, sin motivo', () async {
    relations = [
      _rel(1, 'V138546221', '06', 'AUTORIZADO USO INTERNET'),
      _rel(2, 'V138546221', '03', 'CONTADOR'),
    ];
    approved = [
      _req(70, RelationshipStatus.approved, relationId: 1),
      _req(71, RelationshipStatus.approved, relationId: 2),
    ];
    when(
      () => source.revoke(any()),
    ).thenAnswer((_) async => const Success(null));
    final member = (await load()).members.single;
    final result = await repo().revoke(member);
    expect(result.isSuccess, isTrue);
    verify(() => source.revoke(70)).called(1);
    verify(() => source.revoke(71)).called(1);
  });

  test('revoke corta en el primer Error', () async {
    approved = [
      _req(70, RelationshipStatus.approved, relationId: 1),
      _req(71, RelationshipStatus.approved, relationId: 2),
    ];
    relations = [
      _rel(1, 'V138546221', '06', 'A'),
      _rel(2, 'V138546221', '03', 'B'),
    ];
    when(
      () => source.revoke(any()),
    ).thenAnswer((_) async => const Error(NetworkFailure()));
    final member = (await load()).members.single;
    final result = await repo().revoke(member);
    expect(result.isSuccess, isFalse);
    verify(() => source.revoke(70)).called(1);
    verifyNever(() => source.revoke(71));
  });

  test('un Error de la carga se devuelve', () async {
    when(() => source.companyRelationships()).thenAnswer(
      (_) async => const Error(NetworkFailure()),
    );
    final result = await repo().load('J313371661');
    expect(result, isA<Error<CompanyAccess>>());
  });

  test('approve y reject sin requestId devuelven un Error', () async {
    const entry = AccessEntry(
      id: 'sol-x',
      person: 'V-33333333',
      name: 'X',
      document: 'V-33***333',
      role: 'Autorizado',
      date: '01/01/2026',
    );
    final approve = await repo().approve(entry);
    final reject = await repo().reject(entry, reason: 'x');

    expect(approve, isA<Error<void>>());
    expect(reject, isA<Error<void>>());
    expect((approve as Error<void>).failure, isA<ValidationFailure>());
    verifyNever(() => source.approve(any()));
    verifyNever(() => source.reject(any(), reason: any(named: 'reason')));
  });

  test('separa las invitaciones de la empresa de las solicitudes', () async {
    pending = [
      _req(7, RelationshipStatus.pending, origin: RelationshipOrigin.person),
      _req(12, RelationshipStatus.pending, origin: RelationshipOrigin.company),
      // Un ambiente sin `origin`: es una solicitud.
      _req(8, RelationshipStatus.pending),
    ];

    final access = await load();

    expect([for (final r in access.requests) r.requestId], [7, 8]);
    expect(access.invitations.single.requestId, 12);
    expect(access.invitations.single.person, 'V-55555555');
  });

  group('invite', () {
    const role = RoleOption(code: '02', label: 'Socio');

    test('manda el RIF con digito y el codigo del cargo', () async {
      when(
        () => source.invite(
          personRif: any(named: 'personRif'),
          relationCode: any(named: 'relationCode'),
        ),
      ).thenAnswer(
        (_) async => Success(
          InvitationSent(
            _req(
              12,
              RelationshipStatus.pending,
              rif: 'V138546221',
              origin: RelationshipOrigin.company,
            ),
          ),
        ),
      );

      final result = await repo().invite(document: 'V-13854622', role: role);

      final sent = (result as Success<InviteResult>).value as InviteSent;
      expect(sent.invitation.requestId, 12);
      expect(sent.invitation.name, 'ELENA');
      expect(sent.invitation.document, 'V-13***622');
      verify(
        () => source.invite(personRif: 'V-13854622-1', relationCode: '02'),
      ).called(1);
    });

    for (final (outcome, check) in <(InviteOutcome, InviteCheck)>[
      (const InvitationAlreadyPending(), InviteCheck.invited),
      (const InvitationAlreadyAuthorized(), InviteCheck.hasAccess),
      (const InvitedPersonNotFound(), InviteCheck.noAccount),
    ]) {
      test('${outcome.runtimeType} es InviteRefused($check)', () async {
        when(
          () => source.invite(
            personRif: any(named: 'personRif'),
            relationCode: any(named: 'relationCode'),
          ),
        ).thenAnswer((_) async => Success(outcome));

        final result = await repo().invite(document: 'V-13854622', role: role);

        final refused = (result as Success<InviteResult>).value;
        expect((refused as InviteRefused).reason, check);
      });
    }

    test('una cedula que no es V o E no llega al backend', () async {
      final result = await repo().invite(document: 'J-31337166', role: role);

      expect(result.failureOrNull, isA<ValidationFailure>());
      verifyNever(
        () => source.invite(
          personRif: any(named: 'personRif'),
          relationCode: any(named: 'relationCode'),
        ),
      );
    });
  });

  group('cancelInvitation', () {
    const invitation = AccessEntry(
      id: '12',
      requestId: 12,
      person: 'V-13854622',
      name: 'FABIOLA',
      document: 'V-13***622',
      role: 'Socio',
      date: '18/11/2026',
    );

    for (final (outcome, expected)
        in <(CancelRequestOutcome, CancelInvitationResult)>[
          (const RequestCancelled(), CancelInvitationResult.cancelled),
          (
            const RequestNoLongerPending(),
            CancelInvitationResult.noLongerPending,
          ),
        ]) {
      test('${outcome.runtimeType} es $expected', () async {
        when(
          () => source.cancelInvitation(12),
        ).thenAnswer((_) async => Success(outcome));

        final result = await repo().cancelInvitation(invitation);

        expect((result as Success<CancelInvitationResult>).value, expected);
      });
    }
  });

  test(
    'invitableRoles pide purpose=INVITE, con resumen y el propuesto',
    () async {
      when(() => source.roles(purpose: RolePurpose.invite)).thenAnswer(
        (_) async => const Success([
          RelationshipRoleDto(
            code: '02',
            description: 'SOCIO',
            summary: _socioSummary,
          ),
          RelationshipRoleDto(
            code: '06',
            description: 'AUTORIZADO USO INTERNET',
            preselected: true,
            summary: 'Consulta la empresa y descarga sus documentos.',
          ),
        ]),
      );

      final result = await repo().invitableRoles();

      expect((result as Success<List<RoleOption>>).value, const [
        RoleOption(
          code: '02',
          label: 'Accionista',
          summary: _socioSummary,
        ),
        RoleOption(
          code: '06',
          label: 'Autorizado',
          summary: 'Consulta la empresa y descarga sus documentos.',
          preselected: true,
        ),
      ]);
    },
  );

  group('CompanyAccess.checkInvite', () {
    const access = CompanyAccess(
      members: [
        CompanyMember(
          id: 'rel-V012345670',
          rif: 'V012345670',
          name: 'MIEMBRO',
          document: 'V-01***567',
          role: 'Socio',
          since: '',
        ),
      ],
      requests: [
        AccessEntry(
          id: '7',
          person: 'V-55555555',
          name: 'ELENA',
          document: 'V-55***555',
          role: 'Socio',
          date: '',
        ),
      ],
      invitations: [
        AccessEntry(
          id: '12',
          person: 'V-13854622',
          name: 'FABIOLA',
          document: 'V-13***622',
          role: 'Socio',
          date: '',
        ),
      ],
    );

    test('reconoce al miembro por su RIF, con o sin ceros', () {
      expect(access.checkInvite('V-1234567'), InviteCheck.hasAccess);
      expect(access.checkInvite('V-01234567'), InviteCheck.hasAccess);
    });

    test('la invitacion y la solicitud pendientes', () {
      expect(access.checkInvite('V-13854622'), InviteCheck.invited);
      expect(access.checkInvite('V-55555555'), InviteCheck.hasRequest);
    });

    test('cualquier otra cedula se puede invitar', () {
      expect(access.checkInvite('V-33333333'), InviteCheck.canInvite);
      expect(access.checkInvite('E-1234567'), InviteCheck.canInvite);
    });
  });
}
