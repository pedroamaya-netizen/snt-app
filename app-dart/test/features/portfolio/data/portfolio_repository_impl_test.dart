import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/tax_account/billboard_dtos.dart';
import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/features/portfolio/data/portfolio_demo_source.dart';
import 'package:seniat/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/obligation_schedule.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';

const _repository = DemoPortfolioRepository(latency: Duration.zero);
const _taxAccount = FakeTaxAccountSource(latency: Duration.zero);

class _MockTaxAccount extends Mock implements TaxAccountSource {}

const _company = CompanyProfileSelection(
  DemoPortfolioRepository.knownCompanyRif,
);

const _special = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
);

const _natural = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
);

const _own = CompanyProfileSelection('J000000035');

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2000)));

  group('cartelera de la demo', () {
    test('el perfil personal no recibe obligaciones de la empresa', () async {
      // Es la regla que gobierna toda la separacion de espacios: nada de la
      // empresa puede aparecer en la Cartelera personal.
      //
      // OJO: la comprobacion por `kind` —que en lo personal no haya IVA ni
      // retenciones— quedo **suspendida** mientras los cinco items del comp de
      // maquetado ocupan la lista personal, porque el comp los incluye. Lo que
      // se sigue verificando es que ninguna obligacion de la empresa se cuele.
      // Cuando la lista personal vuelva a lo que de verdad le corresponde a un
      // RIF sin actividad economica, hay que reponer aquella comprobacion.
      final result = await _repository.billboard(const PersonalProfile());

      final personalIds = (result as Success<TaxBillboard>).value.due
          .map((o) => o.id)
          .toSet();
      final companyIds = PortfolioDemoSource.companyObligations
          .map((o) => o.id)
          .toSet();

      expect(personalIds.intersection(companyIds), isEmpty);
    });

    test('la empresa tiene las tres pendientes del Inicio', () async {
      // `HomeDemoSource.company` declara `obligationsPending: 3`. Si estas dos
      // cifras se despegan, el usuario ve dos cuentas distintas de lo mismo en
      // dos pantallas contiguas.
      final result = await _repository.billboard(_company);

      final billboard = (result as Success<TaxBillboard>).value;
      expect(billboard.due, hasLength(3));
      // No es la cartelera oficial: sin pagos ni fecha de cobertura.
      expect(billboard.paid, isEmpty);
      expect(billboard.coveredUntil, isNull);
    });

    test('un RIF ajeno devuelve Error y no datos de otro', () async {
      final result = await _repository.billboard(
        const CompanyProfileSelection('J999999999'),
      );

      expect(result, isA<Error<TaxBillboard>>());
    });
  });

  group('calendario', () {
    const demo = DemoPortfolioRepository(latency: Duration.zero);

    test(
      'la demo solo incluye obligaciones con fecha y no tiene cobertura',
      () async {
        final result = await demo.schedule(const PersonalProfile());
        final schedule = (result as Success<ObligationSchedule>).value;

        expect(schedule.coveredUntil, isNull);
        expect(schedule.obligations, isNotEmpty);
        expect(
          schedule.obligations.every((item) => item.dueDate != null),
          isTrue,
        );
      },
    );

    test('la persona de la sesion recibe el calendario real', () async {
      const repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: _taxAccount,
      );

      final result = await repo.schedule(const PersonalProfile());
      final schedule = (result as Success<ObligationSchedule>).value;

      expect(schedule.coveredUntil, const CalendarDay(2027, 1, 15));
      expect(schedule.obligations, hasLength(3));
      expect(schedule.obligations.first.title, 'IVA — Período octubre 2026');
    });

    test('la empresa de la sesion consulta su calendario real', () async {
      final source = _MockTaxAccount();
      when(
        () => source.obligationCalendar(from: any(named: 'from')),
      ).thenAnswer(
        (_) async => const Success(
          ObligationCalendarDto(
            coveredUntil: '2027-01-15',
            obligations: [],
          ),
        ),
      );
      final repo = PortfolioRepositoryImpl(
        identity: _special,
        taxAccount: source,
      );

      final result = await repo.schedule(_own);

      expect(
        (result as Success<ObligationSchedule>).value.obligations,
        isEmpty,
      );
      verify(
        () => source.obligationCalendar(from: any(named: 'from')),
      ).called(1);
    });

    test('pide desde el dia 1 del mes de hace 12 meses', () async {
      final source = _MockTaxAccount();
      when(
        () => source.obligationCalendar(from: any(named: 'from')),
      ).thenAnswer(
        (_) async => const Success(ObligationCalendarDto(obligations: [])),
      );
      final repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: source,
        clock: () => DateTime(2026, 11, 25, 23, 59),
      );

      final result = await repo.schedule(const PersonalProfile());

      verify(
        () => source.obligationCalendar(from: DateTime(2025, 11)),
      ).called(1);
      expect(
        (result as Success<ObligationSchedule>).value.coveredFrom,
        const CalendarDay(2025, 11, 1),
      );
    });

    test('en enero el desde cae en el año anterior', () async {
      final source = _MockTaxAccount();
      when(
        () => source.obligationCalendar(from: any(named: 'from')),
      ).thenAnswer(
        (_) async => const Success(ObligationCalendarDto(obligations: [])),
      );
      final repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: source,
        clock: () => DateTime(2027, 1, 31),
      );

      await repo.schedule(const PersonalProfile());

      verify(
        () => source.obligationCalendar(from: DateTime(2026)),
      ).called(1);
    });

    test(
      'la empresa vinculada es un error, sin plantilla ni cuenta',
      () async {
        final source = _MockTaxAccount();
        final repo = PortfolioRepositoryImpl(
          identity: _natural,
          taxAccount: source,
        );

        final result = await repo.schedule(_company);

        expect(result.failureOrNull, isNotNull);
        verifyNever(
          () => source.obligationCalendar(from: any(named: 'from')),
        );
      },
    );

    test('un error del calendario llega como Error', () async {
      final source = _MockTaxAccount();
      when(
        () => source.obligationCalendar(from: any(named: 'from')),
      ).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 503)),
      );
      final repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: source,
      );

      expect(
        (await repo.schedule(const PersonalProfile())).failureOrNull,
        isA<ServerFailure>(),
      );
    });
  });

  group('cartelera', () {
    test('la empresa tiene 8 de 10 soportes al día', () async {
      // El mismo numero que muestra el panel empresarial.
      final result = await _repository.portfolio(_company);

      final portfolio = (result as Success<TaxPortfolio>).value;
      expect(portfolio.documentsTotal, 10);
      expect(portfolio.documentsUpToDate, 8);
    });

    test('la persona natural tiene 4 de 5 soportes al día', () async {
      final result = await _repository.portfolio(const PersonalProfile());

      final portfolio = (result as Success<TaxPortfolio>).value;
      expect(portfolio.documentsTotal, 5);
      expect(portfolio.documentsUpToDate, 4);
    });

    test('el espacio personal no trae documentos societarios', () async {
      // La v10 lo prohibe explicitamente: nada de actas, licencias ni
      // accionistas en la Cartelera personal.
      final result = await _repository.portfolio(const PersonalProfile());

      final titles = (result as Success<TaxPortfolio>).value.requirements
          .map((r) => r.title.toLowerCase())
          .join(' ');
      expect(titles, isNot(contains('licencia')));
      expect(titles, isNot(contains('acta')));
    });

    test('un RIF ajeno devuelve Error', () async {
      final result = await _repository.portfolio(
        const CompanyProfileSelection('J999999999'),
      );

      expect(result, isA<Error<TaxPortfolio>>());
    });
  });

  group('campos derivados', () {
    test('el cumplimiento cuenta solo los requerimientos aplicables', () async {
      final result = await _repository.portfolio(_company);
      final portfolio = (result as Success<TaxPortfolio>).value;

      // Seis requerimientos, dos no aplican: el porcentaje se calcula sobre los
      // cuatro restantes, de los cuales dos estan vigentes.
      expect(portfolio.requirements, hasLength(6));
      expect(portfolio.notApplicable, 2);
      expect(portfolio.applicable, hasLength(4));
      expect(portfolio.fulfilled, 2);
      expect(portfolio.compliance, 50);
      expect(portfolio.isFullyCompliant, isFalse);
    });

    test('una cartelera sin requerimientos aplicables no divide por cero', () {
      const empty = TaxPortfolio(
        ownerName: 'Sin obligaciones',
        ownerTaxId: 'V-0',
        requirements: [
          PortfolioRequirement(
            id: 'x',
            group: 1,
            title: 'No aplica',
            subtitle: '—',
            status: RequirementStatus.notApplicable,
            available: false,
            current: false,
          ),
        ],
      );

      expect(empty.compliance, 100);
      expect(empty.isFullyCompliant, isTrue);
    });

    test('un documento que vence pronto sigue contando como al día', () {
      // Es lo que permite decir "8 de 10 al dia" y a la vez pintar el aviso
      // ambar en la licencia municipal.
      expect(RequirementStatus.expiringSoon.isUpToDate, isTrue);
      expect(RequirementStatus.valid.isUpToDate, isTrue);
      expect(RequirementStatus.pending.isUpToDate, isFalse);
    });

    test('el plazo se rotula distinto segun los dias que falten', () {
      const base = TaxObligation(
        id: 'x',
        kind: ObligationKind.filing,
        title: 'x',
        description: 'x',
        deadline: '01/01/2026',
        daysLeft: 5,
        priority: ObligationPriority.low,
        status: ObligationStatus.pending,
      );

      expect(base.deadlineLabel, 'en 5 días');
      expect(base.copyWith(daysLeft: 1).deadlineLabel, '¡Mañana!');
      expect(base.copyWith(daysLeft: 0).deadlineLabel, 'Hoy');
      expect(base.copyWith(daysLeft: -3).deadlineLabel, 'Hoy');
      expect(base.copyWith(daysLeft: 1).isImminent, isTrue);
      expect(base.isImminent, isFalse);
      expect(base.deadlineText, '01/01/2026 · en 5 días');
    });

    test('una vencida dice hace cuantos dias vencio', () {
      const base = TaxObligation(
        id: 'x',
        kind: ObligationKind.incomeTax,
        title: 'x',
        description: 'x',
        deadline: '15/10/2026',
        daysLeft: -19,
        priority: ObligationPriority.high,
        status: ObligationStatus.overdue,
      );

      expect(base.dueLine, 'Venció el 15/10/2026, hace 19 días');
      expect(base.copyWith(daysLeft: -1).dueLine, 'Venció el 15/10/2026, ayer');
      expect(base.copyWith(daysLeft: 0).dueLine, 'Vence el 15/10/2026, hoy');
    });

    test('sin fecha limite no hay plazo ni urgencia', () {
      const commitment = TaxObligation(
        id: 'x',
        kind: ObligationKind.vat,
        title: 'x',
        description: 'x',
        priority: ObligationPriority.high,
        status: ObligationStatus.pending,
      );

      expect(commitment.deadlineLabel, isNull);
      expect(commitment.deadlineText, isNull);
      expect(commitment.isImminent, isFalse);
    });
  });

  group('PortfolioRepositoryImpl', () {
    const demo = DemoPortfolioRepository(latency: Duration.zero);

    test('sin identidad Mi cartelera es un error, no la demo', () async {
      const repo = PortfolioRepositoryImpl(
        identity: null,
        taxAccount: _taxAccount,
      );

      final result = await repo.portfolio(const PersonalProfile());

      expect(result, isA<Error<TaxPortfolio>>());
    });

    test('el perfil personal recibe su cartelera real', () async {
      const repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: _taxAccount,
      );

      final billboard = (await repo.billboard(
        const PersonalProfile(),
      ) as Success<TaxBillboard>).value;

      // El ejemplo de la guia: dos por pagar y tres pagadas.
      expect(billboard.due, hasLength(2));
      expect(billboard.paid, hasLength(3));
      expect(billboard.coveredUntil, const CalendarDay(2027, 1, 15));
      final demoIds = PortfolioDemoSource.personalObligations.map((o) => o.id);
      expect(billboard.due.map((o) => o.id), isNot(containsAll(demoIds)));
    });

    test('un error de la cuenta tributaria llega como Error', () async {
      final taxAccount = _MockTaxAccount();
      when(taxAccount.billboard).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 500)),
      );
      final repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: taxAccount,
      );

      final result = await repo.billboard(const PersonalProfile());

      expect(result.failureOrNull, isA<ServerFailure>());
    });

    test('el 422 muestra el texto del servicio tal cual', () async {
      final taxAccount = _MockTaxAccount();
      when(taxAccount.billboard).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message:
                'No es posible armar su cartelera de obligaciones: en el '
                'padrón faltan los siguientes datos: región, dependencia '
                'asignada. Acuda a su oficina del SENIAT para completarlos.',
          ),
        ),
      );
      final repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: taxAccount,
      );

      final failure = (await repo.billboard(
        const PersonalProfile(),
      )).failureOrNull;

      expect(failure, isA<ValidationFailure>());
      expect(
        failure!.message,
        'No es posible armar su cartelera de obligaciones: en el padrón '
        'faltan los siguientes datos: región, dependencia asignada. Acuda a '
        'su oficina del SENIAT para completarlos.',
      );
    });

    test('la empresa vinculada es un error y no pide la cuenta', () async {
      // Con el token de una persona, la cartelera es la de la persona:
      // pedirla en el perfil de empresa la mostraria con otro rotulo. Y sin
      // datos de ejemplo: no hay cartelera que mostrar.
      final taxAccount = _MockTaxAccount();
      final repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: taxAccount,
      );

      final result = await repo.billboard(_company);

      expect(result.failureOrNull, isNotNull);
      verifyNever(taxAccount.billboard);
    });

    test('con la demo de USE_FAKE_AUTH la empresa vinculada la usa', () async {
      final taxAccount = _MockTaxAccount();
      final repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: taxAccount,
        demo: demo,
      );

      final result = await repo.billboard(_company);

      expect(
        (result as Success<TaxBillboard>).value.due,
        PortfolioDemoSource.companyObligations,
      );
    });

    test(
      'la empresa que inicio sesion recibe su cartelera real',
      () async {
        final taxAccount = _MockTaxAccount();
        when(taxAccount.billboard).thenAnswer(
          (_) async => const Success(
            TaxBillboardDto(
              porPagar: [
                BillboardDueDto(
                  impuesto: '30',
                  nombre: '30-IMPUESTO AL VALOR AGREGADO',
                  periodo: '202608',
                  fechaVencimiento: '2026-09-15',
                  diasRestantes: 12,
                  estado: 'PROXIMA',
                  prioridad: 'MEDIA',
                  montoEstimado: 42000,
                ),
              ],
              pagadas: [],
            ),
          ),
        );
        final repo = PortfolioRepositoryImpl(
          identity: _special,
          taxAccount: taxAccount,
        );

        final result = await repo.billboard(_own);

        final due = (result as Success<TaxBillboard>).value.due;
        expect(due, hasLength(1));
        expect(due.single.id, 'cartelera-30-202608-x-2026-09-15');
        expect(due.single.title, 'IVA — Período agosto 2026');
        expect(due.single.amount, 'Bs. 42.000,00');
        verify(taxAccount.billboard).called(1);
      },
    );

    test('un error de la cartelera de la empresa llega como Error', () async {
      final taxAccount = _MockTaxAccount();
      when(taxAccount.billboard).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 503)),
      );
      final repo = PortfolioRepositoryImpl(
        identity: _special,
        taxAccount: taxAccount,
      );

      final result = await repo.billboard(_own);

      expect(result.failureOrNull, isA<ServerFailure>());
      verify(taxAccount.billboard).called(1);
    });

    test('Mi cartelera propia va a su nombre y sin requerimientos', () async {
      const repo = PortfolioRepositoryImpl(
        identity: _special,
        taxAccount: _taxAccount,
      );

      final portfolio =
          (await repo.portfolio(_own) as Success<TaxPortfolio>).value;

      expect(portfolio.ownerName, 'EMPRESA ESPECIAL DE PRUEBA C.A');
      expect(portfolio.ownerTaxId, 'J000000035');
      // Sin backend de requerimientos: vacia, no la plantilla.
      expect(portfolio.requirements, isEmpty);
    });

    test('la empresa propia recibe su cartelera, sin error', () async {
      const repo = PortfolioRepositoryImpl(
        identity: _special,
        taxAccount: _taxAccount,
      );

      final result = await repo.billboard(_own);

      expect(result, isA<Success<TaxBillboard>>());
    });

    test('la persona natural ve su cartelera a su nombre', () async {
      const repo = PortfolioRepositoryImpl(
        identity: _natural,
        taxAccount: _taxAccount,
      );

      final portfolio = (await repo.portfolio(
        const PersonalProfile(),
      ) as Success<TaxPortfolio>).value;

      expect(portfolio.ownerName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(portfolio.ownerTaxId, 'V000000019');
    });

    test('sin identidad la empresa es un error', () async {
      const repo = PortfolioRepositoryImpl(
        identity: null,
        taxAccount: _taxAccount,
      );

      expect((await repo.portfolio(_own)).failureOrNull, isNotNull);
    });
  });
}
