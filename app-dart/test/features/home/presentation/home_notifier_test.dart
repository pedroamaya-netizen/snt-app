import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';
import 'package:seniat/features/home/domain/home_carousel_repository.dart';
import 'package:seniat/features/home/domain/home_repository.dart';
import 'package:seniat/features/home/presentation/home_dashboard.dart';
import 'package:seniat/features/home/presentation/home_notifier.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';

import '../../../support/in_memory_secure_storage.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

class MockHomeCarouselRepository extends Mock
    implements HomeCarouselRepository {}

const _company = LinkedCompany(
  rif: 'J-1',
  legalName: 'Empresa Uno, C.A.',
  status: 'Activa',
  personRole: 'Accionista',
);

const _personal = PersonalDashboard(
  firstName: 'Mariana',
  fullName: 'Mariana Salas',
  taxId: 'V-00.000.001',
  email: 'mariana@ejemplo.test',
  phone: '0412-000-0001',
  companies: [_company],
);

const _companyDashboard = CompanyDashboard(
  legalName: 'Empresa Uno, C.A.',
  rif: 'J-1',
  personName: 'Mariana',
  personRole: 'Accionista',
);

const _legalIdentity = TaxpayerIdentity(
  rif: 'J000000010',
  displayName: 'Empresa Uno, C.A.',
  personhood: Personhood.legal,
);

/// Espera el `build()` sin propagar el error cuando termina en `AsyncError`.
///
/// Con el retry automatico desactivado, `.future` completa con el error en vez
/// de quedar pendiente para siempre esperando un reintento.
Future<void> _settle(ProviderContainer container) async {
  try {
    await container.read(homeProvider.future);
  } on Object {
    // El caso de error es lo que el test verifica despues.
  }
}

void main() {
  late MockHomeRepository repository;

  setUp(() {
    repository = MockHomeRepository();
    when(repository.personalDashboard)
        .thenAnswer((_) async => const Success(_personal));
    when(() => repository.companyDashboard(any()))
        .thenAnswer((_) async => const Success(_companyDashboard));
    when(repository.linkedCompanies).thenReturn(const [_company]);
  });

  ProviderContainer makeContainer({
    TaxpayerIdentity? identity,
    SessionLinks links = SessionLinks.none,
  }) {
    final container = ProviderContainer(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repository),
        sessionTaxpayerProvider.overrideWithValue(identity),
        sessionLinksProvider.overrideWithValue(links),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('ActiveProfileNotifier', () {
    test('arranca en el perfil personal', () {
      final container = makeContainer();

      expect(container.read(activeProfileProvider), const PersonalProfile());
    });
  });

  group('HomeNotifier', () {
    test('con perfil personal trae el panel personal', () async {
      final container = makeContainer();

      final state = await container.read(homeProvider.future);

      expect(state, isA<PersonalHomeData>());
      expect((state as PersonalHomeData).data.firstName, 'Mariana');
      verify(repository.personalDashboard).called(1);
      verifyNever(() => repository.companyDashboard(any()));
    });

    test('al elegir una empresa trae su panel y las empresas', () async {
      final container = makeContainer();
      await container.read(homeProvider.future);

      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection('J-1');
      final state = await container.read(homeProvider.future);

      expect(state, isA<CompanyHomeData>());
      final data = state as CompanyHomeData;
      expect(data.data.legalName, 'Empresa Uno, C.A.');
      expect(
        data.companies,
        hasLength(1),
        reason: 'la hoja de perfiles necesita la lista sin volver a pedirla',
      );
      verify(() => repository.companyDashboard('J-1')).called(1);
    });

    test(
      'una cuenta juridica trae su empresa y sus empresas vinculadas',
      () async {
        // Una cuenta juridica tambien puede cambiarse a sus empresas, y no
        // tiene panel personal que pedir.
        final container = makeContainer(identity: _legalIdentity);

        final state = await container.read(homeProvider.future);

        expect(state, isA<CompanyHomeData>());
        final data = state as CompanyHomeData;
        expect(data.companies, const [_company]);
        expect(data.personName, isNull);
        verify(() => repository.companyDashboard('J000000010')).called(1);
        verifyNever(repository.personalDashboard);
      },
    );

    test('tras un switch, quien opera es el origen', () async {
      final container = makeContainer(
        identity: _legalIdentity,
        links: const SessionLinks(
          origin: SessionOrigin(
            username: 'pnatural',
            displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
          ),
        ),
      );

      final state = await container.read(homeProvider.future);

      final data = state as CompanyHomeData;
      expect(data.personFullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(data.personName, 'José');
      verifyNever(repository.personalDashboard);
    });

    test('con origen empresa no hay nombre de persona', () async {
      final container = makeContainer(
        identity: _legalIdentity,
        links: const SessionLinks(
          origin: SessionOrigin(
            username: 'exicol',
            displayName: 'EXICOL C.A',
            isLegalEntity: true,
          ),
        ),
      );

      final data = await container.read(homeProvider.future) as CompanyHomeData;

      expect(data.personName, isNull);
      expect(data.personFullName, 'EXICOL C.A');
    });

    test('volver al perfil personal recarga el panel personal', () async {
      final container = makeContainer();
      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection('J-1');
      await container.read(homeProvider.future);

      container.read(activeProfileProvider.notifier).debugProfile =
          const PersonalProfile();
      final state = await container.read(homeProvider.future);

      expect(state, isA<PersonalHomeData>());
    });

    test('un fallo del panel personal deja el provider en error', () async {
      when(repository.personalDashboard)
          .thenAnswer((_) async => const Error(NetworkFailure()));
      final container = makeContainer()..listen(homeProvider, (_, _) {});

      await _settle(container);

      expect(container.read(homeProvider).hasError, isTrue);
      expect(
        failureOf(container.read(homeProvider).error!),
        isA<NetworkFailure>(),
      );
    });

    test('un fallo del panel de empresa deja el provider en error', () async {
      when(() => repository.companyDashboard(any())).thenAnswer(
        (_) async => const Error(
          UnknownFailure(message: 'No encontramos esa empresa.'),
        ),
      );
      final container = makeContainer();
      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection('J-9');
      container.listen(homeProvider, (_, _) {});

      await _settle(container);

      expect(container.read(homeProvider).hasError, isTrue);
      expect(
        failureOf(container.read(homeProvider).error!).message,
        'No encontramos esa empresa.',
      );
    });
  });

  group('HomeCarouselNotifier', () {
    const card = HomeCard(
      status: HomeCardStatus.achievement,
      title: 'Está al día',
      description: 'No tiene pendientes registrados, está actualmente al día.',
    );

    late MockHomeCarouselRepository carousel;
    late SessionController session;

    setUp(() {
      carousel = MockHomeCarouselRepository();
      session = SessionController(TokenStore(InMemorySecureStorage()));
      when(carousel.cards).thenAnswer((_) async => const Success([card]));
    });

    ProviderContainer carouselContainer({TaxpayerIdentity? identity}) {
      final container = ProviderContainer(
        overrides: [
          homeCarouselRepositoryProvider.overrideWithValue(carousel),
          sessionControllerProvider.overrideWithValue(session),
          sessionTaxpayerProvider.overrideWithValue(identity),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('sin sesión no pide nada y queda vacío', () async {
      final container = carouselContainer();

      expect(await container.read(homeCarouselProvider.future), isEmpty);
      verifyNever(carousel.cards);
    });

    test('con sesión trae las tarjetas del backend', () async {
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt'));
      final container = carouselContainer();

      expect(await container.read(homeCarouselProvider.future), [card]);
      verify(carousel.cards).called(1);
    });

    test('un fallo queda en AsyncError, sin reintento automático', () async {
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt'));
      when(carousel.cards).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 503)),
      );
      final container = carouselContainer();

      await expectLater(
        container.read(homeCarouselProvider.future),
        throwsA(isA<FailureException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 500));
      verify(carousel.cards).called(1);
    });

    test('invalidarlo lo vuelve a pedir', () async {
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt'));
      final container = carouselContainer()
        ..listen(homeCarouselProvider, (_, _) {});
      await container.read(homeCarouselProvider.future);

      container.invalidate(homeCarouselProvider);
      await container.read(homeCarouselProvider.future);

      verify(carousel.cards).called(2);
    });
  });
}
