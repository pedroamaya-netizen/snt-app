import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/portfolio/data/portfolio_demo_source.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/portfolio_repository.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_providers.dart';

import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements PortfolioRepository {}

const _personalBillboard = TaxBillboard(
  due: PortfolioDemoSource.personalObligations,
  paid: [],
);

const _companyBillboard = TaxBillboard(
  due: PortfolioDemoSource.companyObligations,
  paid: [],
);

const _companyRif = 'J000000022';

/// Identidad cambiable desde el test: arranca como la empresa demo.
class _IdentityHolder extends Notifier<TaxpayerIdentity?> {
  @override
  TaxpayerIdentity? build() => const TaxpayerIdentity(
    rif: 'J000000022',
    displayName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    personhood: Personhood.legal,
  );

  // Accesores propios y no `notifier.state = ...`: `state` es protegido.
  TaxpayerIdentity? get identity => state;
  set identity(TaxpayerIdentity? value) => state = value;
}

final _identityHolder = NotifierProvider<_IdentityHolder, TaxpayerIdentity?>(
  _IdentityHolder.new,
);

void main() {
  // ActiveProfile es sealed, asi que no admite un Fake: el fallback es un
  // valor real, que ademas es mas fiel a lo que recibe el repositorio.
  setUpAll(() => registerFallbackValue(const PersonalProfile()));

  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
    when(
      () => repository.billboard(any()),
    ).thenAnswer((_) async => const Success(_personalBillboard));
    when(() => repository.portfolio(any())).thenAnswer(
      (_) async => const Success(PortfolioDemoSource.personalPortfolio),
    );
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        portfolioRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('BillboardNotifier', () {
    test('carga la cartelera del perfil personal', () async {
      final c = container();

      final billboard = await c.read(billboardProvider.future);

      expect(billboard, same(_personalBillboard));
      verify(() => repository.billboard(const PersonalProfile())).called(1);
    });

    test('cambiar de perfil vuelve a pedir con el perfil nuevo', () async {
      // Es lo que impide que se vean por un frame las obligaciones del perfil
      // anterior, que es de los errores mas confusos posibles.
      final c = container();
      await c.read(billboardProvider.future);

      when(
        () => repository.billboard(any()),
      ).thenAnswer((_) async => const Success(_companyBillboard));
      c.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection(_companyRif);

      final billboard = await c.read(billboardProvider.future);

      expect(billboard, same(_companyBillboard));
      verify(
        () => repository.billboard(const CompanyProfileSelection(_companyRif)),
      ).called(1);
    });

    test('un Error del repositorio llega como FailureException', () async {
      when(
        () => repository.billboard(any()),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      final c = container();

      await expectLater(
        c.read(billboardProvider.future),
        throwsA(
          isA<FailureException>().having(
            (e) => e.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        ),
      );
    });

    test('cerrar sesion devuelve la lista al perfil personal', () async {
      // El reset del perfil activo tiene que arrastrar a la Cartelera: si no,
      // el proximo login empieza mostrando la empresa anterior. El perfil
      // sale de la identidad, y al cerrar sesion la identidad pasa a null.
      final c = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          portfolioRepositoryProvider.overrideWithValue(repository),
          sessionTaxpayerProvider.overrideWith(
            (ref) => ref.watch(_identityHolder),
          ),
        ],
      );
      addTearDown(c.dispose);
      c.listen(billboardProvider, (_, _) {});
      await c.read(billboardProvider.future);

      c.read(_identityHolder.notifier).identity = null;
      await c.read(billboardProvider.future);

      verify(
        () => repository.billboard(const PersonalProfile()),
      ).called(greaterThanOrEqualTo(1));
    });
  });

  group('TaxPortfolioNotifier', () {
    test('carga la cartelera del perfil activo', () async {
      final c = container();

      final portfolio = await c.read(taxPortfolioProvider.future);

      expect(portfolio, PortfolioDemoSource.personalPortfolio);
    });

    test('un Error del repositorio llega como FailureException', () async {
      when(() => repository.portfolio(any())).thenAnswer(
        (_) async => const Error(
          UnknownFailure(message: 'No encontramos esa empresa'),
        ),
      );
      final c = container();

      await expectLater(
        c.read(taxPortfolioProvider.future),
        throwsA(isA<FailureException>()),
      );
    });

    test('los dos providers son independientes', () async {
      // Abrir la Cartelera no debe cargar los requerimientos: son dos
      // pantallas y quien mira la lista no siempre entra a la otra.
      final c = container();

      await c.read(billboardProvider.future);

      verifyNever(() => repository.portfolio(any()));
    });
  });

  group('separacion de espacios', () {
    test('los dos conjuntos de demo no comparten ninguna obligacion', () {
      final personal = PortfolioDemoSource.personalObligations
          .map((o) => o.id)
          .toSet();
      final company = PortfolioDemoSource.companyObligations
          .map((o) => o.id)
          .toSet();

      expect(personal.intersection(company), isEmpty);
    });

    test('la cartelera personal y la empresarial tienen distinto titular', () {
      const personal = PortfolioDemoSource.personalPortfolio;
      const company = PortfolioDemoSource.companyPortfolio;

      expect(personal.ownerTaxId, isNot(company.ownerTaxId));
      expect(personal.ownerTaxId, startsWith('V'));
      expect(company.ownerTaxId, startsWith('J'));
    });
  });

  test('con sesion y sin identidad, Mi cartelera no muestra a la titular de '
      'ejemplo', () async {
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        sessionTaxpayerStatusProvider.overrideWithValue(
          SessionTaxpayerStatus.failed,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = await container
        .read(portfolioRepositoryProvider)
        .portfolio(const PersonalProfile());

    expect(result, isA<Error<Object?>>());
  });
}
