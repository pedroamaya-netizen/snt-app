import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/domain/company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/company_operator_check.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';
import 'package:seniat/features/onboarding/domain/legal_onboarding_repository.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/domain/registry_repository.dart';
import 'package:seniat/features/onboarding/presentation/company_access_providers.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/inscription_providers.dart';
import 'package:seniat/features/onboarding/presentation/legal_onboarding_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';

class _MockSessions extends Mock implements OnboardingSessionRepository {}

class _MockLegal extends Mock implements LegalOnboardingRepository {}

class _MockRegistry extends Mock implements RegistryRepository {}

class _MockAccess extends Mock implements CompanyAccessRepository {}

const _expired = ValidationFailure(
  message:
      'La identificación de la empresa no es válida o ya venció. '
      'Comience de nuevo.',
);

const _company = LegalIdentification(
  token: 'legal-1',
  rif: 'J313371661',
  legalName: 'EXICOL',
);

OnboardingSession _session(OnboardingNextStep step) => OnboardingSession(
  token: 'onb-1',
  expiresAt: null,
  email: const SessionContact(confirmed: false),
  phone: const SessionContact(confirmed: false),
  nextStep: step,
);

PersonLink _link(OnboardingNextStep step) => PersonLink(
  session: _session(step),
  companyRif: 'J313371661',
  relationType: '06',
);

const _person = AuthorizedPerson(
  id: 'p-1',
  fullName: 'PEDRO PEREZ',
  role: 'Accionista',
  source: AuthorizedPersonSource.seniat,
  idNumber: '12345678',
);

void main() {
  late _MockSessions sessions;
  late _MockLegal legal;
  late _MockRegistry registry;
  late _MockAccess access;
  late ProviderContainer container;
  late SessionLinks links;

  setUpAll(() {
    registerFallbackValue(
      IdentityDocument.fromParts(nationality: 'V', number: '1'),
    );
  });

  setUp(() {
    sessions = _MockSessions();
    legal = _MockLegal();
    registry = _MockRegistry();
    access = _MockAccess();
    links = SessionLinks.none;
    container = ProviderContainer(
      overrides: [
        companyAccessRepositoryProvider.overrideWithValue(access),
        registryRepositoryProvider.overrideWithValue(registry),
        onboardingSessionRepositoryProvider.overrideWithValue(sessions),
        legalOnboardingRepositoryProvider.overrideWithValue(legal),
        sessionLinksProvider.overrideWith((_) => links),
      ],
    );
    addTearDown(container.dispose);
  });

  CompanyOnboarding notifier() =>
      container.read(companyOnboardingProvider.notifier);
  CompanyOnboardingData data() => container.read(companyOnboardingProvider);

  void stubIdentify(Result<IdentityLookup> result) => when(
    () => sessions.identify(document: any(named: 'document')),
  ).thenAnswer((_) async => result);

  group('el padron de quien escribio su cedula en el panel', () {
    test('pregunta por la cedula de la persona elegida', () async {
      stubIdentify(
        const Success(IdentityLookup(registered: false, verified: true)),
      );
      notifier().selectPerson(_person);

      await notifier().checkPersonRegistration();

      final document =
          verify(
                () => sessions.identify(
                  document: captureAny(named: 'document'),
                ),
              ).captured.single
              as IdentityDocument;
      expect(document.serial, 'V-12345678');
      // `registered: false`: no esta en el padron.
      expect(data().personRegistered, isFalse);
    });

    test('en el padron sin verificarse cuenta como registrada', () async {
      stubIdentify(
        const Success(IdentityLookup(registered: true, verified: false)),
      );
      notifier().selectPerson(_person);

      await notifier().checkPersonRegistration();

      expect(data().personRegistered, isTrue);
    });

    test('200 sin registro y 404 son "no esta en el padron"', () async {
      for (final response in <Result<IdentityLookup>>[
        const Success(IdentityLookup(registered: false, verified: false)),
        const Error(NotFoundFailure()),
      ]) {
        stubIdentify(response);
        notifier().selectPerson(_person);

        await notifier().checkPersonRegistration();

        expect(data().personRegistered, isFalse, reason: '$response');
      }
    });

    test('un fallo deja "no se sabe", nunca "no esta"', () async {
      for (final response in <Result<IdentityLookup>>[
        const Error(RateLimitedFailure()),
        const Error(ServerFailure(statusCode: 500, message: 'caido')),
        const Error(NetworkFailure()),
      ]) {
        stubIdentify(response);
        notifier().selectPerson(_person);

        await notifier().checkPersonRegistration();

        expect(data().personRegistered, isNull, reason: '$response');
      }
    });

    test('sin persona elegida no pregunta', () async {
      await notifier().checkPersonRegistration();

      verifyNever(() => sessions.identify(document: any(named: 'document')));
    });

    test('la respuesta de una cedula anterior no se guarda', () async {
      final pending = Completer<Result<IdentityLookup>>();
      when(
        () => sessions.identify(document: any(named: 'document')),
      ).thenAnswer((_) => pending.future);
      notifier().selectPerson(_person);

      final check = notifier().checkPersonRegistration();
      notifier().selectPerson(_person.copyWith(idNumber: '87654321'));
      pending.complete(
        const Success(IdentityLookup(registered: false, verified: true)),
      );
      await check;

      expect(data().personRegistered, isNull);
    });

    test('elegir otra persona olvida lo que se sabia', () async {
      stubIdentify(
        const Success(IdentityLookup(registered: false, verified: true)),
      );
      notifier().selectPerson(_person);
      await notifier().checkPersonRegistration();

      notifier().selectPerson(_person.copyWith(idNumber: '87654321'));

      expect(data().personRegistered, isNull);
    });
  });

  test('cargar la empresa de SAREN la deja abierta en el panel', () {
    notifier().loadCompanyFromSaren(CompanyDemoSource.sarenRecord);

    expect(data().company, CompanyDemoSource.sarenCompany);
  });

  test('las personas de SAREN quedan guardadas para el match', () {
    notifier().loadCompanyFromSaren(CompanyDemoSource.sarenRecord);

    expect(data().sarenCompany, CompanyDemoSource.sarenRecord);
    expect(data().sarenCompany?.people, isNotEmpty);
  });

  test('reset limpia la empresa, la persona y su verificacion', () async {
    stubIdentify(
      const Success(IdentityLookup(registered: false, verified: true)),
    );
    notifier()
      ..loadCompanyFromSaren(CompanyDemoSource.sarenRecord)
      ..selectPerson(_person);
    await notifier().checkPersonRegistration();

    notifier().reset();

    expect(data(), const CompanyOnboardingData());
  });

  group('los estados de acceso simulados', () {
    test('una cedula de prueba no consulta la verificacion', () async {
      notifier().selectTestPerson(_person, CompanyAccessStanding.linked);

      await notifier().checkPersonRegistration();

      verifyNever(() => sessions.identify(document: any(named: 'document')));
      expect(data().isTestPerson, isTrue);
      expect(data().accessStanding, CompanyAccessStanding.linked);
      expect(data().person, _person);
    });

    test('elegir otra persona olvida el estado anterior', () {
      notifier()
        ..selectTestPerson(_person, CompanyAccessStanding.unlinked)
        ..selectPerson(_person);

      expect(data().accessStanding, isNull);
      expect(data().isTestPerson, isFalse);
    });

    test('quien no figura en el SAREN pide acceso, sin ser de prueba', () {
      notifier()
        ..selectPerson(_person)
        ..markUnlisted();

      expect(data().accessStanding, CompanyAccessStanding.unlinked);
      expect(data().isTestPerson, isFalse);
      expect(data().opensRequest, isTrue);
    });

    test('solo sin vinculo abre la solicitud', () {
      for (final (standing, opens) in [
        (CompanyAccessStanding.linked, false),
        (CompanyAccessStanding.linkedWithoutPassword, false),
        (CompanyAccessStanding.unlinked, true),
        (CompanyAccessStanding.unlinkedPending, true),
        (CompanyAccessStanding.requestPending, false),
        (CompanyAccessStanding.requestRejected, false),
      ]) {
        notifier().selectTestPerson(_person, standing);
        expect(data().opensRequest, opens, reason: '$standing');
      }
    });

    test('sin estado no abre la solicitud', () {
      expect(data().opensRequest, isFalse);
    });

    test('quien no esta en el padron queda marcado', () async {
      stubIdentify(const Error(NotFoundFailure()));
      notifier().selectPerson(_person);

      await notifier().checkPersonRegistration();

      expect(data().personRegistered, isFalse);
    });

    test('quien esta en el padron queda marcado', () async {
      stubIdentify(
        const Success(
          IdentityLookup(
            registered: true,
            verified: true,
            taxpayer: IdentifiedTaxpayer(
              givenName: 'PEDRO',
              surname: 'PEREZ',
              rif: 'V123456784',
            ),
          ),
        ),
      );
      notifier().selectPerson(_person);

      await notifier().checkPersonRegistration();

      expect(data().personRegistered, isTrue);
    });

    test('un fallo de la consulta deja el padron sin saber', () async {
      stubIdentify(const Error(NetworkFailure()));
      notifier().selectPerson(_person);

      await notifier().checkPersonRegistration();

      expect(data().personRegistered, isNull);
    });
  });

  group('CompanyOnboarding.operatorRejectionMessage', () {
    String? message(CompanyOperatorCheck check) =>
        CompanyOnboarding.operatorRejectionMessage(
          check,
          companyName: 'COOPERATIVA TECNO 2021 RI',
          document: 'V-12345678',
        );

    test('la cuenta aceptada no tiene mensaje', () {
      expect(message(CompanyOperatorCheck.accepted), isNull);
    });

    test('con la cuenta de una empresa pide el usuario personal', () {
      expect(
        message(CompanyOperatorCheck.legalEntityAccount),
        contains('usuario personal'),
      );
    });

    test('con la cuenta de otra persona nombra la cedula escrita', () {
      expect(
        message(CompanyOperatorCheck.otherPerson),
        contains('V-12345678'),
      );
    });

    test('sin asociacion nombra la empresa', () {
      expect(
        message(CompanyOperatorCheck.notAssociated),
        contains('COOPERATIVA TECNO 2021 RI'),
      );
    });
  });

  group('la activacion por onboarding/legal', () {
    void stubIdentifyCompany(Result<LegalIdentification> result) => when(
      () => legal.identifyCompany(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => result);

    void stubLink(List<Result<PersonLink>> results) {
      final queue = [...results];
      when(
        () => legal.linkPerson(
          token: any(named: 'token'),
          document: any(named: 'document'),
        ),
      ).thenAnswer((_) async => queue.removeAt(0));
    }

    void stubActivate(Result<CompanyActivation> result) => when(
      () => legal.activateCompany(any()),
    ).thenAnswer((_) async => result);

    void stubStanding(Result<CompanyStanding> result) =>
        when(() => access.standingIn(any())).thenAnswer((_) async => result);

    /// Empresa identificada y persona elegida en el A, todavia sin saber si
    /// esta vinculada.
    Future<void> identifiedUnresolved() async {
      stubIdentifyCompany(const Success(_company));
      notifier().selectSituation(CompanySituation.existingUser);
      await notifier().identifyCompany(
        username: 'exicol',
        password: 'User123*',
      );
      notifier().selectPerson(_person);
    }

    /// Consulta el vinculo con la sesion de la persona del panel.
    Future<Result<CompanyStanding>> resolveAsPerson() =>
        notifier().resolveAccessStanding(
          accountIdNumber: _person.idNumber,
          accountRif: null,
          accountIsLegalEntity: false,
        );

    /// Como [identifiedUnresolved], con la relacion ya aprobada.
    Future<void> identified() async {
      await identifiedUnresolved();
      stubStanding(
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      );
      await resolveAsPerson();
    }

    test('resolveAccessStanding guarda linked', () async {
      await identifiedUnresolved();
      stubStanding(
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      );

      final result = await resolveAsPerson();

      expect(
        (result as Success<CompanyStanding>).value.standing,
        CompanyAccessStanding.linked,
      );
      expect(data().accessStanding, CompanyAccessStanding.linked);
      // Pregunta por la empresa identificada.
      verify(() => access.standingIn('J313371661')).called(1);
    });

    test('resolveAccessStanding with a session of another cedula stores '
        'nothing and fails', () async {
      await identifiedUnresolved();
      stubStanding(
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      );

      for (final (idNumber, rif, legalEntity) in [
        // Otra persona.
        ('26777888', null, false),
        // Sin documento, con el RIF de otra persona.
        (null, 'V267778881', false),
        // La cuenta de una empresa.
        (null, 'J313371661', true),
        // No se sabe quien inicio sesion.
        (null, null, false),
      ]) {
        final result = await notifier().resolveAccessStanding(
          accountIdNumber: idNumber,
          accountRif: rif,
          accountIsLegalEntity: legalEntity,
        );

        expect(
          (result as Error<CompanyStanding>).failure,
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            CompanyOnboarding.accountMismatchMessage,
          ),
          reason: '$idNumber $rif',
        );
        expect(data().accessStanding, isNull);
      }
      // Ni siquiera pregunta: la respuesta seria de otra persona.
      verifyNever(() => access.standingIn(any()));
      expect(
        CompanyOnboarding.accountMismatchMessage,
        'La cuenta con la que iniciaste sesión no corresponde a la cédula que '
        'escribiste en el panel.',
      );
    });

    test(
      'resolveAccessStanding acepta la cedula del RIF de la sesion',
      () async {
        await identifiedUnresolved();
        stubStanding(
          const Success(CompanyStanding(CompanyAccessStanding.linked)),
        );

        final result = await notifier().resolveAccessStanding(
          accountIdNumber: null,
          accountRif: 'V123456784',
          accountIsLegalEntity: false,
        );

        expect(result, isA<Success<CompanyStanding>>());
        expect(data().accessStanding, CompanyAccessStanding.linked);
      },
    );

    test('resolveAccessStanding no guarda un fallo', () async {
      await identifiedUnresolved();
      stubStanding(const Error(NetworkFailure(message: 'Sin red.')));

      final result = await resolveAsPerson();

      expect(result, isA<Error<CompanyStanding>>());
      expect(data().accessStanding, isNull);
    });

    void expectNothingWritten() {
      verifyNever(
        () => legal.linkPerson(
          token: any(named: 'token'),
          document: any(named: 'document'),
        ),
      );
      verifyNever(() => legal.activateCompany(any()));
    }

    test('resolveAccessStanding no escribe si cambio la persona', () async {
      await identifiedUnresolved();
      final pending = Completer<Result<CompanyStanding>>();
      when(() => access.standingIn(any())).thenAnswer((_) => pending.future);

      final resolving = resolveAsPerson();
      notifier().selectPerson(_person.copyWith(idNumber: '87654321'));
      pending.complete(
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      );
      final result = await resolving;

      // La respuesta era de la persona anterior: ni se guarda ni se usa.
      expect(result, isA<Error<CompanyStanding>>());
      expect(data().accessStanding, isNull);
    });

    test('resolveAccessStanding no escribe si cambio la empresa', () async {
      await identifiedUnresolved();
      final pending = Completer<Result<CompanyStanding>>();
      when(() => access.standingIn(any())).thenAnswer((_) => pending.future);

      final resolving = resolveAsPerson();
      notifier().openExistingCompany();
      pending.complete(
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      );
      final result = await resolving;

      expect(result, isA<Error<CompanyStanding>>());
      expect(data().accessStanding, isNull);
    });

    test(
      'un linked resuelto para la empresa X no vincula la empresa Y',
      () async {
        await identified();
        stubIdentifyCompany(
          const Success(
            LegalIdentification(
              token: 'legal-y',
              rif: 'J000000022',
              legalName: 'OTRA',
            ),
          ),
        );
        await notifier().identifyCompany(username: 'otra', password: 'x');

        final outcome = await notifier().linkAndActivate();

        expect(
          (outcome as ActivationFailed).failure.message,
          CompanyOnboarding.notApprovedMessage,
        );
        expect(data().accessStanding, isNull);
        expectNothingWritten();
      },
    );

    test('un linked resuelto para otra empresa que la identificada no '
        'vincula', () async {
      await identifiedUnresolved();
      // La empresa del panel ya no es la identificada por onboarding/legal.
      notifier().openExistingCompany();
      stubStanding(
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      );
      await resolveAsPerson();
      expect(data().accessStanding, CompanyAccessStanding.linked);

      final outcome = await notifier().linkAndActivate();

      expect(
        (outcome as ActivationFailed).failure.message,
        CompanyOnboarding.notApprovedMessage,
      );
      expectNothingWritten();
    });

    test(
      'reidentificar la misma empresa conserva el linked y vincula',
      () async {
        await identified();
        stubIdentifyCompany(
          const Success(
            LegalIdentification(
              token: 'legal-2',
              rif: 'J313371661',
              legalName: 'EXICOL',
            ),
          ),
        );
        await notifier().reidentifyCompany('otra');
        stubLink([Success(_link(OnboardingNextStep.readyToRegister))]);
        stubActivate(
          const Success(
            CompanyActivation(companyRif: 'J313371661', linkedPersons: 1),
          ),
        );

        final outcome = await notifier().linkAndActivate();

        expect(data().accessStanding, CompanyAccessStanding.linked);
        expect(outcome, isA<ActivationDone>());
      },
    );

    test('selectPerson borra el accessStanding resuelto', () async {
      await identified();
      expect(data().accessStanding, CompanyAccessStanding.linked);

      notifier().selectPerson(_person.copyWith(idNumber: '87654321'));

      expect(data().accessStanding, isNull);
    });

    test('linkAndActivate sin linked en el A no llama a joinPerson ni a '
        'activateCompany', () async {
      for (final standing in [
        null,
        CompanyAccessStanding.unlinked,
        CompanyAccessStanding.requestPending,
        CompanyAccessStanding.requestRejected,
        CompanyAccessStanding.linkedWithoutPassword,
        CompanyAccessStanding.unlinkedPending,
      ]) {
        await identifiedUnresolved();
        if (standing != null) {
          stubStanding(Success(CompanyStanding(standing)));
          await resolveAsPerson();
        }

        final outcome = await notifier().linkAndActivate();

        expect(
          (outcome as ActivationFailed).failure,
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'Tu acceso a la empresa todavía no fue aprobado.',
          ),
          reason: '$standing',
        );
      }
      expectNothingWritten();
    });

    group('desde la sesion, con la relacion del padron', () {
      const ownLinks = SessionLinks(
        companies: [
          SessionCompany(
            rif: 'J313371661',
            legalName: 'EXICOL',
            relations: ['Socio'],
          ),
        ],
      );

      void stubRegistration(Result<CompanyRegistration> result) => when(
        () => legal.companyRegistration(any()),
      ).thenAnswer((_) async => result);

      /// Empresa identificada desde la sesion personal, con el vinculo sin
      /// aprobar que deja el padron.
      Future<void> identifiedFromSession({
        CompanyAccessStanding standing = CompanyAccessStanding.unlinked,
      }) async {
        links = ownLinks;
        stubIdentifyCompany(const Success(_company));
        stubStanding(Success(CompanyStanding(standing)));
        notifier().startFromPersonalSession(
          CompanySituation.existingUser,
          expectedRif: 'J-31337166-1',
        );
        await notifier().identifyCompany(username: 'exicol', password: 'x');
        notifier().selectPerson(_person);
      }

      for (final registration in [
        CompanyRegistration.registered,
        CompanyRegistration.notRegistered,
      ]) {
        test('$registration: la vincula y la activa', () async {
          await identifiedFromSession();
          stubRegistration(Success(registration));
          stubLink([Success(_link(OnboardingNextStep.readyToRegister))]);
          stubActivate(
            const Success(
              CompanyActivation(companyRif: 'J313371661', linkedPersons: 1),
            ),
          );

          final result = await resolveAsPerson();
          final outcome = await notifier().linkAndActivate();

          expect(
            (result as Success<CompanyStanding>).value.standing,
            CompanyAccessStanding.linked,
          );
          expect(outcome, isA<ActivationDone>());
          // Una al resolver y otra antes de vincular.
          verify(() => legal.companyRegistration('J313371661')).called(2);
        });
      }

      test('activada: sigue sin acceso', () async {
        await identifiedFromSession();
        stubRegistration(const Success(CompanyRegistration.activated));

        await resolveAsPerson();

        expect(data().accessStanding, CompanyAccessStanding.unlinked);
        await notifier().linkAndActivate();
        expectNothingWritten();
      });

      test('la consulta caida no se toma como sin activar', () async {
        await identifiedFromSession();
        stubRegistration(const Error(NetworkFailure()));

        expect(await resolveAsPerson(), isA<Error<CompanyStanding>>());
        expect(data().accessStanding, isNull);
        await notifier().linkAndActivate();
        expectNothingWritten();
      });

      test('una empresa que no es de la sesion sigue sin acceso', () async {
        await identifiedFromSession();
        links = SessionLinks.none;
        container.invalidate(sessionLinksProvider);

        await resolveAsPerson();

        expect(data().accessStanding, CompanyAccessStanding.unlinked);
        verifyNever(() => legal.companyRegistration(any()));
      });

      test('desde la bienvenida no aplica', () async {
        links = ownLinks;
        await identifiedUnresolved();
        stubStanding(
          const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
        );

        await resolveAsPerson();

        expect(data().accessStanding, CompanyAccessStanding.unlinked);
        verifyNever(() => legal.companyRegistration(any()));
      });

      test('una solicitud rechazada no se salta', () async {
        await identifiedFromSession(
          standing: CompanyAccessStanding.requestRejected,
        );

        await resolveAsPerson();

        expect(data().accessStanding, CompanyAccessStanding.requestRejected);
        verifyNever(() => legal.companyRegistration(any()));
      });

      for (final (name, later, message) in [
        (
          'otro la activo',
          const Success(CompanyRegistration.activated)
              as Result<CompanyRegistration>,
          CompanyOnboarding.activatedMeanwhileMessage,
        ),
        (
          'la consulta falla',
          const Error<CompanyRegistration>(NetworkFailure(message: 'Sin red.')),
          'Sin red.',
        ),
      ]) {
        test('si antes de vincular $name, no vincula', () async {
          await identifiedFromSession();
          stubRegistration(const Success(CompanyRegistration.registered));
          await resolveAsPerson();
          stubRegistration(later);

          final outcome = await notifier().linkAndActivate();

          expect((outcome as ActivationFailed).failure.message, message);
          expectNothingWritten();
        });
      }

      test('con el vinculo aprobado no pregunta por la activacion', () async {
        await identifiedFromSession(standing: CompanyAccessStanding.linked);

        await resolveAsPerson();

        expect(data().accessStanding, CompanyAccessStanding.linked);
        expect(data().linkedByRegistry, isFalse);
        verifyNever(() => legal.companyRegistration(any()));
      });

      test('cambiar de persona olvida el vinculo del padron', () async {
        await identifiedFromSession();
        stubRegistration(const Success(CompanyRegistration.registered));
        await resolveAsPerson();
        expect(data().linkedByRegistry, isTrue);

        notifier().selectPerson(_person.copyWith(idNumber: '87654321'));

        expect(data().linkedByRegistry, isFalse);
        expect(data().accessStanding, isNull);
      });

      test('la clave de otra empresa se rechaza y no guarda nada', () async {
        links = ownLinks;
        stubIdentifyCompany(
          const Success(
            LegalIdentification(
              token: 'legal-y',
              rif: 'J000000022',
              legalName: 'OTRA',
            ),
          ),
        );
        notifier().startFromPersonalSession(
          CompanySituation.existingUser,
          expectedRif: 'J313371661',
        );

        final result = await notifier().identifyCompany(
          username: 'otra',
          password: 'x',
        );

        expect(
          (result as Error<LegalIdentification>).failure.message,
          CompanyOnboarding.otherCompanyMessage,
        );
        expect(data().legalIdentification, isNull);
        expect(data().company, isNull);
        expect(data().companyUsername, isNull);
      });
    });

    test('linkAndActivate sin camino elegido no vincula', () async {
      stubIdentifyCompany(const Success(_company));
      await notifier().identifyCompany(
        username: 'exicol',
        password: 'User123*',
      );
      notifier().selectPerson(_person);

      final outcome = await notifier().linkAndActivate();

      expect(
        (outcome as ActivationFailed).failure.message,
        CompanyOnboarding.notApprovedMessage,
      );
      expectNothingWritten();
    });

    test('linkAndActivate con una cedula de prueba no vincula', () async {
      await identifiedUnresolved();
      notifier().selectTestPerson(_person, CompanyAccessStanding.linked);

      final outcome = await notifier().linkAndActivate();

      expect(outcome, isA<ActivationFailed>());
      expectNothingWritten();
    });

    test('linkAndActivate en el B sigue vinculando sin consultar '
        'relaciones', () async {
      stubIdentifyCompany(const Success(_company));
      notifier().selectSituation(CompanySituation.newRif);
      await notifier().identifyCompany(
        username: 'exicol',
        password: 'User123*',
      );
      notifier().selectPerson(_person);
      stubLink([Success(_link(OnboardingNextStep.readyToRegister))]);
      stubActivate(
        const Success(
          CompanyActivation(companyRif: 'J313371661', linkedPersons: 1),
        ),
      );

      final outcome = await notifier().linkAndActivate();

      expect(outcome, isA<ActivationDone>());
      verify(
        () => legal.linkPerson(
          token: any(named: 'token'),
          document: any(named: 'document'),
        ),
      ).called(1);
      verifyNever(() => access.standingIn(any()));
    });

    test('identificar guarda la empresa y el usuario, no la clave', () async {
      await identified();

      expect(data().legalIdentification, _company);
      expect(data().companyUsername, 'exicol');
      expect(notifier().isActivation, isTrue);
      expect(data().toString(), isNot(contains('User123*')));
    });

    test('con la persona lista vincula una vez y activa', () async {
      await identified();
      stubLink([Success(_link(OnboardingNextStep.readyToRegister))]);
      stubActivate(
        const Success(
          CompanyActivation(companyRif: 'J313371661', linkedPersons: 1),
        ),
      );

      final outcome = await notifier().linkAndActivate();

      expect(outcome, isA<ActivationDone>());
      final document =
          verify(
                () => legal.linkPerson(
                  token: 'legal-1',
                  document: captureAny(named: 'document'),
                ),
              ).captured.single
              as IdentityDocument;
      expect(document.serial, 'V-12345678');
      expect(data().linkedWithToken, 'legal-1');
    });

    test('repetir con el mismo token no vuelve a vincular', () async {
      await identified();
      stubLink([Success(_link(OnboardingNextStep.readyToRegister))]);
      stubActivate(const Error(ServerFailure(statusCode: 503, message: 'x')));
      await notifier().linkAndActivate();
      stubActivate(
        const Success(
          CompanyActivation(companyRif: 'J313371661', linkedPersons: 1),
        ),
      );

      final outcome = await notifier().linkAndActivate();

      expect(outcome, isA<ActivationDone>());
      verify(
        () => legal.linkPerson(
          token: any(named: 'token'),
          document: any(named: 'document'),
        ),
      ).called(1);
    });

    test('si falta el correo pide los contactos y no activa', () async {
      await identified();
      stubLink([Success(_link(OnboardingNextStep.confirmEmail))]);

      final outcome = await notifier().linkAndActivate();

      expect(
        (outcome as ActivationNeedsContacts).session.nextStep,
        OnboardingNextStep.confirmEmail,
      );
      verifyNever(() => legal.activateCompany(any()));
    });

    test('el token vencido al vincular se reconoce', () async {
      await identified();
      stubLink([const Error(_expired)]);

      expect(await notifier().linkAndActivate(), isA<ActivationTokenExpired>());
    });

    test('el token vencido al activar se reconoce', () async {
      await identified();
      stubLink([Success(_link(OnboardingNextStep.readyToRegister))]);
      stubActivate(const Error(_expired));

      expect(await notifier().linkAndActivate(), isA<ActivationTokenExpired>());
    });

    test('un 503 es un fallo que se puede reintentar', () async {
      await identified();
      stubLink([
        const Error(ServerFailure(statusCode: 503, message: 'Caido.')),
      ]);

      final outcome = await notifier().linkAndActivate();

      expect((outcome as ActivationFailed).failure.message, 'Caido.');
    });

    test('contactos sin confirmar al activar vuelve a vincular una vez y '
        'pide los que faltan', () async {
      await identified();
      stubLink([
        Success(_link(OnboardingNextStep.readyToRegister)),
        Success(_link(OnboardingNextStep.confirmPhone)),
      ]);
      stubActivate(
        const Error(
          ValidationFailure(
            message:
                'Hay personas vinculadas que no han confirmado su correo y su '
                'celular.',
          ),
        ),
      );

      final outcome = await notifier().linkAndActivate();

      expect(
        (outcome as ActivationNeedsContacts).session.nextStep,
        OnboardingNextStep.confirmPhone,
      );
      verify(
        () => legal.linkPerson(
          token: any(named: 'token'),
          document: any(named: 'document'),
        ),
      ).called(2);
    });

    test('reidentificar usa el usuario guardado y cambia el token', () async {
      await identified();
      stubLink([Success(_link(OnboardingNextStep.readyToRegister))]);
      stubActivate(const Error(_expired));
      await notifier().linkAndActivate();
      stubIdentifyCompany(
        const Success(
          LegalIdentification(
            token: 'legal-2',
            rif: 'J313371661',
            legalName: 'EXICOL',
          ),
        ),
      );

      final result = await notifier().reidentifyCompany('otra');

      expect(result, isA<Success<void>>());
      verify(
        () => legal.identifyCompany(username: 'exicol', password: 'otra'),
      ).called(1);
      expect(data().legalIdentification?.token, 'legal-2');
      expect(data().linkedWithToken, isNull);
    });

    void stubNextStep(Result<CompanyPersonNextStep> result) => when(
      () => legal.personNextStep(
        token: any(named: 'token'),
        document: any(named: 'document'),
      ),
    ).thenAnswer((_) async => result);

    test('personNextStep pregunta por la persona del panel con el token de '
        'la empresa', () async {
      await identifiedUnresolved();
      stubNextStep(const Success(CompanyPersonNextStep.openProcess));

      expect(
        await notifier().personNextStep(),
        CompanyPersonNextStep.openProcess,
      );
      final captured = verify(
        () => legal.personNextStep(
          token: captureAny(named: 'token'),
          document: captureAny(named: 'document'),
        ),
      ).captured;
      expect(captured.first, _company.token);
      expect((captured.last as IdentityDocument).serial, 'V-12345678');
    });

    test('personNextStep no pregunta sin empresa identificada ni con una '
        'cedula de prueba, y un fallo no se sabe', () async {
      notifier().selectPerson(_person);
      expect(await notifier().personNextStep(), isNull);

      await identifiedUnresolved();
      stubNextStep(
        const Error(ServerFailure(statusCode: 500, message: 'Caido.')),
      );
      expect(await notifier().personNextStep(), isNull);

      notifier().selectTestPerson(_person, CompanyAccessStanding.unlinked);
      clearInteractions(legal);
      expect(await notifier().personNextStep(), isNull);
      verifyNever(
        () => legal.personNextStep(
          token: any(named: 'token'),
          document: any(named: 'document'),
        ),
      );
    });

    test('el login con el usuario de la empresa pregunta su activacion por '
        'el RIF de la sesion', () async {
      notifier().openSessionCompany(
        company: CompanyDemoSource.existingCompany,
        username: 'cooperativa',
      );
      when(
        () => legal.companyRegistration(any()),
      ).thenAnswer((_) async => const Success(CompanyRegistration.registered));

      expect(data().fromCompanySession, isTrue);
      expect(data().companyUsername, 'cooperativa');
      expect(
        await notifier().companyRegistration(),
        CompanyRegistration.registered,
      );
      verify(
        () => legal.companyRegistration(
          rawRif(CompanyDemoSource.existingCompany.rif),
        ),
      ).called(1);
    });
  });

  group('el camino B antes de mostrar la empresa', () {
    final saren = SarenCompany(
      profile: CompanyDemoSource.sarenCompany,
      registry: SarenRegistry(
        number: '11',
        volume: '2',
        date: DateTime.utc(2021, 1, 15, 12, 18, 31),
      ),
    );

    test('cargar la empresa de SAREN precarga la solicitud', () {
      notifier().loadCompanyFromSaren(saren);

      final application = data().application!;
      expect(application.rif, 'J500733780');
      expect(application.legalName, CompanyDemoSource.sarenCompany.legalName);
      expect(application.registryNumber, '11');
      expect(application.registryVolume, '2');
      expect(application.incorporationDate, DateTime(2021, 1, 15));
      expect(application.registryOffice, isNull);
      expect(application.email, isEmpty);
    });

    test('editar la solicitud cambia solo lo pedido', () {
      notifier()
        ..loadCompanyFromSaren(saren)
        ..updateApplication((a) => a.copyWith(email: 'empresa@correo.test'));

      expect(data().application?.email, 'empresa@correo.test');
      expect(data().application?.registryNumber, '11');
    });

    void stubRegistration(Result<CompanyRegistration> result) => when(
      () => legal.companyRegistration(any()),
    ).thenAnswer((_) async => result);

    test('pregunta por el RIF de la empresa en company-activation, no en el '
        'padron', () async {
      notifier().loadCompanyFromSaren(saren);
      stubRegistration(const Success(CompanyRegistration.activated));

      expect(
        await notifier().companyRegistration(),
        CompanyRegistration.activated,
      );
      verify(() => legal.companyRegistration('J500733780')).called(1);
      verifyNever(() => registry.searchByRif(any()));
    });

    test('registrada sin activar y no registrada llegan tal cual', () async {
      notifier().loadCompanyFromSaren(saren);

      stubRegistration(const Success(CompanyRegistration.registered));
      expect(
        await notifier().companyRegistration(),
        CompanyRegistration.registered,
      );

      stubRegistration(const Success(CompanyRegistration.notRegistered));
      expect(
        await notifier().companyRegistration(),
        CompanyRegistration.notRegistered,
      );
    });

    test('si la consulta falla no se sabe, y no bloquea', () async {
      notifier().loadCompanyFromSaren(saren);
      stubRegistration(
        const Error(ServerFailure(statusCode: 500, message: 'Caido.')),
      );

      expect(await notifier().companyRegistration(), isNull);
    });
  });

  group('la inscripcion de la empresa nueva', () {
    const application = NewCompanyApplication(
      rif: 'J456789004',
      legalName: 'PRUEBA CAMBIO DE NOMBRE',
    );

    setUpAll(() => registerFallbackValue(application));

    setUp(() {
      notifier()
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(
          const SarenCompany(profile: CompanyDemoSource.sarenCompany),
        )
        ..updateApplication((_) => application);
    });

    void stubSubmit(Result<String> result) => when(
      () => legal.submitNewCompany(any()),
    ).thenAnswer((_) async => result);

    void stubStatuses(List<Result<InscriptionStatus>> results) {
      final queue = [...results];
      when(
        () => legal.inscriptionStatus(any()),
      ).thenAnswer(
        (_) async => queue.length > 1 ? queue.removeAt(0) : queue.first,
      );
    }

    Future<InscriptionOutcome> inscribe({
      Duration timeout = const Duration(minutes: 3),
    }) => notifier().inscribeCompany(interval: Duration.zero, timeout: timeout);

    test('espera mientras esta en proceso y carga la empresa', () async {
      stubSubmit(const Success('legal-b'));
      stubStatuses([
        const Success(InscriptionInProgress()),
        const Success(InscriptionInProgress()),
        const Success(
          InscriptionCompleted(
            LegalIdentification(
              token: 'legal-b',
              rif: 'J456789004',
              legalName: 'PRUEBA CAMBIO DE NOMBRE',
            ),
          ),
        ),
      ]);

      final outcome = await inscribe();

      expect(outcome, isA<InscriptionDone>());
      expect(data().legalIdentification?.rif, 'J456789004');
      expect(data().linkedWithToken, isNull);
      verify(() => legal.inscriptionStatus('legal-b')).called(3);
    });

    test('rechazada vuelve al resumen con el motivo', () async {
      stubSubmit(const Success('legal-b'));
      stubStatuses([
        const Success(
          InscriptionRejected(
            'Ha ocurrido un problema al intentar registrar la empresa en '
            'SENIAT.',
          ),
        ),
      ]);

      final outcome = await inscribe();

      expect(
        (outcome as InscriptionBackToSummary).message,
        'Ha ocurrido un problema al intentar registrar la empresa en SENIAT.',
      );
      expect(data().application, application);
    });

    test('un estado vencido pide enviarla de nuevo', () async {
      stubSubmit(const Success('legal-b'));
      stubStatuses([
        const Error(
          NotFoundFailure(
            message:
                'La identificación de la empresa no es válida o ya venció. '
                'Comience de nuevo.',
          ),
        ),
      ]);

      final outcome = await inscribe();

      expect(
        (outcome as InscriptionBackToSummary).message,
        'La inscripción venció. Envíala de nuevo.',
      );
    });

    test('una empresa que ya existe va al camino A', () async {
      stubSubmit(
        const Error(
          ValidationFailure(
            message:
                'La empresa existe, para vincular personas diríjase al flujo '
                'de personas jurídicas existentes.',
          ),
        ),
      );

      expect(await inscribe(), isA<InscriptionCompanyExists>());
      verifyNever(() => legal.inscriptionStatus(any()));
    });

    test('una inscripcion en curso para el RIF pide esperar', () async {
      stubSubmit(
        const Error(
          UnknownFailure(
            message:
                'La empresa ya tiene una identificación en curso. Espere a '
                'que termine.',
          ),
        ),
      );

      final outcome = await inscribe();

      expect(
        (outcome as InscriptionBackToSummary).message,
        'Ya hay una inscripción en curso para este RIF. Espera unos minutos.',
      );
    });

    test('si tarda mas de la cuenta deja de esperar', () async {
      stubSubmit(const Success('legal-b'));
      stubStatuses([const Success(InscriptionInProgress())]);

      final outcome = await inscribe(timeout: Duration.zero);

      expect(
        (outcome as InscriptionBackToSummary).message,
        'La inscripción está tardando más de lo normal. Intenta de nuevo en '
        'unos minutos.',
      );
      expect(data().application, application);
    });
  });
}
