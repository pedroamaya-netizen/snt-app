import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/profile/data/profile_repository_impl.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';

import '../../../support/taxpayer_fixtures.dart';

const _repository = DemoProfileRepository(latency: Duration.zero);

class _MockSource extends Mock implements TaxpayerProfileSource {}

class _MockRelationships extends Mock implements RelationshipsSource {}

const _identity = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
);

void main() {
  test('el perfil trae la identidad de la demo', () async {
    final result = await _repository.profile();

    final profile = (result as Success<UserProfile>).value;
    expect(profile.fullName, 'Mariana Salas');
    expect(profile.taxId, 'V000000010');
  });

  group('iniciales', () {
    test('toma el primer nombre y el primer apellido', () {
      expect(_profileNamed('Mariana Salas').initials, 'MS');
      expect(_profileNamed('Carlos Alberto Rivas Pérez').initials, 'CR');
    });

    test('con nombres y apellidos del padron no adivina', () {
      const profile = UserProfile(
        fullName: 'JUAN CARLOS RIVAS',
        givenNames: 'JUAN CARLOS',
        surnames: 'RIVAS',
        taxId: 'V-0',
        email: 'a@b.ve',
        phone: '0412',
        address: 'Caracas',
      );
      expect(profile.initials, 'JR');
    });

    test('un solo nombre da una sola inicial', () {
      expect(_profileNamed('Mariana').initials, 'M');
    });

    test('los espacios de mas no producen iniciales vacías', () {
      expect(_profileNamed('  Mariana   Salas  ').initials, 'MS');
    });
  });

  group('empresas vinculadas', () {
    test('trae la empresa del selector de perfiles', () async {
      final result = await _repository.companies();

      final companies = (result as Success<List<LinkedCompanyDetail>>).value;
      expect(companies, hasLength(1));
      expect(companies.single.rif, 'J000000022');
      expect(companies.single.role, 'Accionista');
    });

    test('con sesion, las empresas son las reales de la sesion', () async {
      final repo = ProfileRepositoryImpl(
        source: _MockSource(),
        identity: _identity,
        links: const SessionLinks(
          companies: [
            SessionCompany(
              rif: 'J000000035',
              legalName: 'EMPRESA REAL C.A',
              relations: ['Directivo'],
            ),
          ],
        ),
      );

      final result = await repo.companies();

      final company =
          (result as Success<List<LinkedCompanyDetail>>).value.single;
      expect(company.legalName, 'EMPRESA REAL C.A');
      expect(company.rif, 'J000000035');
      expect(company.role, 'Directivo');
    });

    test('con sesion y sin identidad no cae en la demo', () async {
      final repo = ProfileRepositoryImpl(
        source: _MockSource(),
        identity: null,
      );

      expect(await repo.companies(), isA<Error<List<LinkedCompanyDetail>>>());
    });
  });

  group('ProfileRepositoryImpl', () {
    late _MockSource source;

    setUp(() {
      source = _MockSource();
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );
    });

    ProfileRepositoryImpl repo({
      TaxpayerIdentity? identity = _identity,
    }) => ProfileRepositoryImpl(source: source, identity: identity);

    test('mapea la identidad real del padron', () async {
      final profile = (await repo().profile() as Success<UserProfile>).value;

      expect(profile.fullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(profile.taxId, 'V000000019');
      expect(profile.email, 'PERSONA.NATURAL@EJEMPLO.TEST');
      expect(profile.phone, '0212-0000001');
      expect(profile.address, 'CARACAS, MUNICIPIO LIBERTADOR');
      expect(profile.givenNames, 'JOSÉ ÁNGEL');
      expect(profile.surnames, 'PÉREZ GÓMEZ');
    });

    test(
      'una empresa lleva la razon social en nombres, sin apellidos',
      () async {
        when(source.me).thenAnswer(
          (_) async => const Success(
            TaxpayerProfileDto(rif: 'J000000027', lastName: 'EMPRESA C.A'),
          ),
        );

        final profile = (await repo().profile() as Success<UserProfile>).value;

        expect(profile.givenNames, 'EMPRESA C.A');
        expect(profile.surnames, isNull);
      },
    );

    test('lo que el backend no modela queda en null', () async {
      final profile = (await repo().profile() as Success<UserProfile>).value;

      expect(profile.linkedCompanies, isNull);
      expect(profile.certificate, isNull);
    });

    test('lo que no vino es "No registrado"', () async {
      when(source.me).thenAnswer(
        (_) async => const Success(TaxpayerProfileDto(rif: 'J000000027')),
      );

      final profile = (await repo().profile() as Success<UserProfile>).value;

      expect(profile.email, 'No registrado');
      expect(profile.phone, 'No registrado');
      expect(profile.address, 'NO REGISTRADO');
    });

    test('propaga el error de la fuente', () async {
      when(source.me).thenAnswer(
        (_) async => const Error(
          UnknownFailure(
            message:
                'El contribuyente solicitado no existe en nuestra '
                'Base de Datos.',
          ),
        ),
      );

      final result = await repo().profile();

      expect(
        (result as Error<UserProfile>).failure.message,
        contains('no existe en nuestra Base de Datos'),
      );
    });

    test('con sesion pero sin identidad, error y no la demo', () async {
      // Identidad resolviendo o fallida: caer en la demo mostraria a
      // "Mariana Salas" a un contribuyente real en staging y prod.
      final repo = ProfileRepositoryImpl(source: source, identity: null);

      final result = await repo.profile();

      expect(
        result.failureOrNull?.message,
        sessionTaxpayerUnavailableMessage,
      );
      verifyNever(source.me);
    });

    test('sin identidad de sesion es un error, no la demo', () async {
      final result = await repo(identity: null).profile();

      expect(result.failureOrNull, isNotNull);
      verifyNever(source.me);
    });

    test('con la demo de USE_FAKE_AUTH, sin identidad, la usa', () async {
      final profile =
          (await ProfileRepositoryImpl(
                    source: source,
                    identity: null,
                    demo: _repository,
                  ).profile()
                  as Success<UserProfile>)
              .value;

      expect(profile.fullName, 'Mariana Salas');
    });
  });

  group('Desde (relationships/me)', () {
    RelationshipDto relation(String? rif, String? startedOn, {int id = 1}) =>
        RelationshipDto(
          relationId: id,
          counterpart: RelationshipPartyDto(rif: rif, name: 'EMPRESA'),
          role: const RelationshipRoleDto(code: '02', description: 'SOCIO'),
          authorized: true,
          startedOn: startedOn,
        );

    test('la fecha mas antigua de cada empresa, por RIF sin guiones', () {
      final since = companiesSinceOf([
        relation('J-31337166-1', '2025-06-15'),
        relation('J313371661', '2021-02-01', id: 2),
        relation('J000000022', '2024-03-09', id: 3),
      ]);

      expect(since, {
        'J313371661': DateTime(2021, 2),
        'J000000022': DateTime(2024, 3, 9),
      });
    });

    test('sin RIF o sin fecha no cuenta', () {
      expect(
        companiesSinceOf([
          relation(null, '2025-06-15'),
          relation('J000000022', null, id: 2),
          relation('J000000033', 'no es fecha', id: 3),
        ]),
        isEmpty,
      );
    });

    test('con identidad lo pide a relationships/me', () async {
      final relationships = _MockRelationships();
      when(relationships.myRelationships).thenAnswer(
        (_) async => Success([relation('J000000022', '2024-03-09')]),
      );
      final repository = ProfileRepositoryImpl(
        source: _MockSource(),
        identity: _identity,
        relationships: relationships,
      );

      final since =
          (await repository.companiesSince() as Success<Map<String, DateTime>>)
              .value;
      expect(since, {'J000000022': DateTime(2024, 3, 9)});
    });

    test('un fallo de relationships/me llega como fallo', () async {
      final relationships = _MockRelationships();
      when(relationships.myRelationships).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 503)),
      );
      final repository = ProfileRepositoryImpl(
        source: _MockSource(),
        identity: _identity,
        relationships: relationships,
      );

      expect(
        await repository.companiesSince(),
        isA<Error<Map<String, DateTime>>>(),
      );
    });

    test('sin fuente (USE_FAKE_AUTH) responde la demo', () async {
      final repository = ProfileRepositoryImpl(
        source: _MockSource(),
        identity: _identity,
        demo: _repository,
      );

      final since =
          (await repository.companiesSince() as Success<Map<String, DateTime>>)
              .value;
      expect(since, {'J000000022': DateTime(2025, 6, 15)});
    });
  });

  group('salir de una empresa', () {
    test('con identidad lo pide a relationships con el RIF', () async {
      final relationships = _MockRelationships();
      when(
        () => relationships.leaveCompany('J-31337166-1'),
      ).thenAnswer((_) async => const Success(LeaveCompanyOutcome.left));
      final repository = ProfileRepositoryImpl(
        source: _MockSource(),
        identity: _identity,
        relationships: relationships,
      );

      final result = await repository.leaveCompany('J-31337166-1');

      expect(
        (result as Success<LeaveCompanyOutcome>).value,
        LeaveCompanyOutcome.left,
      );
    });

    test('sin identidad es un error y no llama al servidor', () async {
      final relationships = _MockRelationships();
      final repository = ProfileRepositoryImpl(
        source: _MockSource(),
        identity: null,
        relationships: relationships,
      );

      final result = await repository.leaveCompany('J313371661');

      expect(result, isA<Error<LeaveCompanyOutcome>>());
      verifyNever(() => relationships.leaveCompany(any()));
    });

    test('la demo no sale de ninguna empresa', () async {
      final result = await _repository.leaveCompany('J313371661');

      expect(result, isA<Error<LeaveCompanyOutcome>>());
    });
  });
}

UserProfile _profileNamed(String name) => UserProfile(
  fullName: name,
  taxId: 'V-0',
  email: 'a@b.ve',
  phone: '0412',
  address: 'Caracas',
  certificate: 'Vigente',
  linkedCompanies: 0,
);
