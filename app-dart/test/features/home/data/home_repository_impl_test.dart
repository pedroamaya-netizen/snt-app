import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/home/data/contributor_types_source.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/data/home_repository_impl.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';

import '../../../support/taxpayer_fixtures.dart';

class _MockSource extends Mock implements TaxpayerProfileSource {}

class _MockTypes extends Mock implements ContributorTypesSource {}

const _natural = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
  regimeCode: '00',
);

const _ordinary = TaxpayerIdentity(
  rif: 'J000000027',
  displayName: 'EMPRESA ORDINARIA DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '00',
);

const _special = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
  withholdingAgent: true,
);

void main() {
  const repository = DemoHomeRepository(latency: Duration.zero);

  group('DemoHomeRepository', () {
    test('el panel personal trae los valores del comp', () async {
      final result = await repository.personalDashboard();

      expect(result, isA<Success<PersonalDashboard>>());
      final data = (result as Success<PersonalDashboard>).value;
      expect(data.firstName, 'Mariana');
      expect(data.taxId, 'V000000010');
      expect(data.companies, hasLength(1));
      expect(
        data.companies.map((company) => company.rif),
        contains(HomeDemoSource.companyRif),
      );
      expect(data.companies.single.pendingTasks, 3);
    });

    test('el panel de la empresa trae los valores del comp', () async {
      final result = await repository.companyDashboard(
        HomeDemoSource.companyRif,
      );

      expect(result, isA<Success<CompanyDashboard>>());
      final data = (result as Success<CompanyDashboard>).value;
      expect(data.legalName, 'Inversiones Orinoco Digital, C.A.');
      expect(data.rif, 'J000000022');
      expect(data.personRole, 'Accionista');
    });

    test('reconoce la empresa que inició con usuario SENIAT', () async {
      final result = await repository.companyDashboard(
        HomeDemoSource.existingCompanyRif,
      );

      expect(result, isA<Success<CompanyDashboard>>());
      final data = (result as Success<CompanyDashboard>).value;
      expect(data.legalName, 'Comercializadora Horizonte, C.A.');
      expect(data.rif, HomeDemoSource.existingCompanyRif);
    });

    test('un RIF ajeno devuelve Error y no lanza', () async {
      // El camino "esa empresa no es tuya" tiene que ser alcanzable: es el que
      // la pantalla debe saber pintar cuando el backend real lo devuelva.
      final result = await repository.companyDashboard('J999999999');

      expect(result, isA<Error<CompanyDashboard>>());
      expect(
        (result as Error<CompanyDashboard>).failure.message,
        contains('No encontramos esa empresa'),
      );
    });
  });

  group('HomeRepositoryImpl', () {
    late _MockSource source;
    late _MockTypes types;

    setUp(() {
      source = _MockSource();
      types = _MockTypes();
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );
      when(() => types.descriptionFor(any()))
          .thenAnswer((_) async => 'CONTRIBUYENTE ESPECIAL');
    });

    HomeRepositoryImpl repo(
      TaxpayerIdentity? identity, {
      SessionLinks links = SessionLinks.none,
    }) => HomeRepositoryImpl(
      identity: identity,
      taxpayer: source,
      contributorTypes: types,
      links: links,
    );

    group('agente de retención', () {
      test('empresa propia: lo dice la identidad, no el perfil', () async {
        // El perfil se lee por el estado del RIF; este dato no sale de ahi.
        when(source.me).thenAnswer(
          (_) async => const Error(NetworkFailure()),
        );

        final data = (await repo(
          _special,
        ).companyDashboard('J000000035') as Success<CompanyDashboard>).value;

        expect(data.isWithholdingAgent, isTrue);
      });

      test('empresa ordinaria: no es agente de retención', () async {
        final data = (await repo(
          _ordinary,
        ).companyDashboard('J000000027') as Success<CompanyDashboard>).value;

        expect(data.isWithholdingAgent, isFalse);
      });

      test('empresa ajena: no consulta el perfil', () async {
        // Con el token de la persona, `profile/me` devolveria el perfil de la
        // persona rotulado como de la empresa.
        await repo(_natural).companyDashboard(HomeDemoSource.companyRif);

        verifyNever(source.me);
      });
    });

    group('RIF no activo', () {
      void profileWith(Map<String, dynamic> extra) =>
          when(source.me).thenAnswer(
            (_) async => Success(
              TaxpayerProfileDto.fromJson({...naturalProfileJson, ...extra}),
            ),
          );

      Future<PersonalDashboard> personal() async =>
          (await repo(_natural).personalDashboard()
                  as Success<PersonalDashboard>)
              .value;

      test('rifActive false: lo marca, sin llevarse la situacion', () async {
        // La situacion es un control interno (QA, 2026-12-07): el panel solo
        // sabe que el RIF no esta activo, no por que.
        profileWith({
          'situation': {'code': '03', 'description': 'CONTRIBUYENTE INACTIVO'},
          'rifActive': false,
        });

        expect((await personal()).isRifInactive, isTrue);
      });

      test('rifActive false sin situacion: lo marca igual', () async {
        profileWith({'situation': null, 'rifActive': false});

        expect((await personal()).isRifInactive, isTrue);
      });

      test('rifActive true no marca nada, diga lo que diga la glosa', () async {
        profileWith({
          'situation': {'code': '18', 'description': 'ACTIVO POR INGRESOS'},
          'rifActive': true,
        });

        expect((await personal()).isRifInactive, isFalse);
      });

      test('sin rifActive (backend anterior) no marca nada', () async {
        profileWith({
          'situation': {'code': '03', 'description': 'CONTRIBUYENTE INACTIVO'},
        });

        expect((await personal()).isRifInactive, isFalse);
      });

      test('sin perfil no marca nada y el panel sale igual', () async {
        when(source.me).thenAnswer(
          (_) async => const Error(NetworkFailure()),
        );

        expect((await personal()).isRifInactive, isFalse);
      });

      test('empresa propia: sale de su perfil', () async {
        profileWith({
          'situation': {'code': '03', 'description': 'CONTRIBUYENTE INACTIVO'},
          'rifActive': false,
        });

        final data = (await repo(
          _ordinary,
        ).companyDashboard('J000000027') as Success<CompanyDashboard>).value;

        expect(data.isRifInactive, isTrue);
      });

      test('empresa: sin perfil el panel sale igual', () async {
        when(source.me).thenAnswer(
          (_) async => const Error(NetworkFailure()),
        );

        final result = await repo(_ordinary).companyDashboard('J000000027');

        expect(
          (result as Success<CompanyDashboard>).value.isRifInactive,
          isFalse,
        );
      });
    });

    test('natural: su identidad, sin datos de ejemplo', () async {
      final data =
          (await repo(_natural).personalDashboard()
                  as Success<PersonalDashboard>)
              .value;

      expect(data.firstName, 'José');
      expect(data.fullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(data.taxId, 'V000000019');
      expect(data.email, 'PERSONA.NATURAL@EJEMPLO.TEST');
      expect(data.phone, '0212-0000001');
    });

    test('natural real no hereda empresas de demostracion', () async {
      final data =
          (await repo(_natural).personalDashboard()
                  as Success<PersonalDashboard>)
              .value;

      expect(data.companies, isEmpty);
    });

    test(
      'las empresas vinculadas salen de la sesion, sin la cuenta propia',
      () async {
        final data =
            (await repo(
                      _natural,
                      links: SessionLinks(
                        companies: SessionCompany.fromRelations(const [
                          (
                            rif: 'J401084400',
                            legalName: 'MEDICAL',
                            relation: 'DIRECTIVO',
                          ),
                          (
                            rif: 'J401084400',
                            legalName: 'MEDICAL',
                            relation: 'SOCIO',
                          ),
                          (
                            rif: 'J000000019',
                            legalName: 'OTRA',
                            relation: 'SOCIO',
                          ),
                        ]),
                      ),
                    ).personalDashboard()
                    as Success<PersonalDashboard>)
                .value;

        expect(data.companies.map((c) => c.rif), [
          'J401084400',
          'J000000019',
        ]);
        // Un solo rol, el del cargo de menor codigo (Socio, 02).
        expect(data.companies.first.personRole, 'Accionista');
        expect(data.companies.first.legalName, 'MEDICAL');
      },
    );

    test('tras un switch, la cuenta de origen no se ofrece', () async {
      final repository = repo(
        const TaxpayerIdentity(
          rif: 'J401084400',
          displayName: 'MEDICAL',
          personhood: Personhood.legal,
        ),
        links: SessionLinks(
          companies: SessionCompany.fromRelations(const [
            (rif: 'J401084400', legalName: 'MEDICAL', relation: 'SOCIO'),
            (rif: 'J313371661', legalName: 'EXICOL', relation: 'SOCIO'),
          ]),
          origin: const SessionOrigin(
            username: 'exicol',
            rif: 'J313371661',
            isLegalEntity: true,
          ),
        ),
      );

      expect(repository.linkedCompanies().map((c) => c.rif), [
        'J401084400',
      ]);
    });

    test('natural sin tax-payer: igual se muestra con la sesion', () async {
      when(source.me).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 500)),
      );

      final data =
          (await repo(_natural).personalDashboard()
                  as Success<PersonalDashboard>)
              .value;

      expect(data.fullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(data.firstName, 'José');
      expect(data.email, 'No registrado');
    });

    test('ordinaria: su empresa, sin persona ni pastilla', () async {
      final data = (await repo(
        _ordinary,
      ).companyDashboard('J000000027') as Success<CompanyDashboard>).value;

      expect(data.legalName, 'EMPRESA ORDINARIA DE PRUEBA C.A');
      expect(data.rif, 'J000000027');
      expect(data.personName, isNull);
      expect(data.isSpecial, isFalse);
      expect(data.regimeLabel, isNull);
      expect(data.isWithholdingAgent, isFalse);
    });

    test('especial: pastilla del catalogo y agente de retencion', () async {
      final data = (await repo(
        _special,
      ).companyDashboard('J000000035') as Success<CompanyDashboard>).value;

      expect(data.isSpecial, isTrue);
      expect(data.regimeLabel, 'Contribuyente especial');
      expect(data.isWithholdingAgent, isTrue);
    });

    test('especial con el catalogo caido: rotulo fijo', () async {
      when(() => types.descriptionFor(any())).thenAnswer((_) async => null);

      final data = (await repo(
        _special,
      ).companyDashboard('J000000035') as Success<CompanyDashboard>).value;

      expect(data.regimeLabel, 'Contribuyente especial');
    });

    test('una empresa ajena es un error, no la demo', () async {
      final result = await repo(_natural).companyDashboard(
        HomeDemoSource.companyRif,
      );

      expect(result.failureOrNull, isNotNull);
    });

    test('sin identidad es un error, no la demo', () async {
      final result = await repo(null).personalDashboard();

      expect(result.failureOrNull, isNotNull);
      verifyNever(source.me);
    });
  });
}
